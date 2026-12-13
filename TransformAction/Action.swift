import SwiftUI
import TransformCore
import UniformTypeIdentifiers

final class ActionViewController: NSViewController {
    private let model = ActionModel()
    override func loadView() {
        view = NSHostingView(rootView: Panel(model: model))
        preferredContentSize = NSSize(width: 456, height: 460)
    }
    override func viewDidAppear() {
        super.viewDidAppear()
        if let context = extensionContext { model.start(context) }
    }
}

@MainActor
final class ActionModel: ObservableObject {
    @Published var name = ""
    @Published var preview: CGImage?
    @Published var size = ""
    @Published var width = 0
    @Published var height = 0
    @Published var formats = Set<Format>()
    @Published var progress = "Reading images…"
    @Published var problems: [String] = []
    @Published var finished = false
    private var context: NSExtensionContext?
    private var files: [URL] = []
    private var inputs: [NSItemProvider] = []
    private var outputs: [NSItemProvider] = []
    private var work: Task<Void, Never>?
    private var folder: URL?
    private var staging: URL? { folder?.appendingPathComponent("Inputs", isDirectory: true) }

    func start(_ context: NSExtensionContext) {
        guard self.context == nil else { return }
        self.context = context
        inputs = (context.inputItems.first as? NSExtensionItem)?.attachments ?? []
        work = Task {
            do {
                let dir = try FileManager.default.url(
                    for: .itemReplacementDirectory, in: .userDomainMask,
                    appropriateFor: FileManager.default.homeDirectoryForCurrentUser, create: true)
                folder = dir
                for (i, provider) in inputs.enumerated() {
                    if Task.isCancelled { return }
                    progress = "Reading \(i+1) of \(inputs.count)…"
                    do {
                        let file = try await Self.stage(
                            provider, in: dir.appendingPathComponent("Inputs").appendingPathComponent(String(i)))
                        let photo = try Photo(file)
                        if files.isEmpty {
                            name = inputs.count == 1 ? file.lastPathComponent : "\(inputs.count) images"
                            width = photo.width
                            height = photo.height
                            size =
                                "\(width) × \(height)  ·  "
                                + ByteCountFormatter.string(fromByteCount: Int64(photo.bytes), countStyle: .file)
                            if inputs.count > 1 { size = "First image  ·  " + size }
                            preview = await Task.detached { photo.preview() }.value
                        }
                        formats.insert(photo.format)
                        files.append(file)
                    } catch {
                        problems.append("\(provider.suggestedName ?? "Item \(i+1)") — \(error.localizedDescription)")
                    }
                }
            } catch { problems.append(error.localizedDescription) }
            if files.isEmpty { finished = true }
            progress = ""
        }
    }

    // Provider URLs may expire immediately when the completion handler returns.
    nonisolated private static func stage(_ provider: NSItemProvider, in dir: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            provider.loadInPlaceFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _, error in
                do {
                    guard let url else { throw error ?? Failure.invalid }
                    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    let copy = dir.appendingPathComponent(url.lastPathComponent)
                    try FileManager.default.copyItem(at: url, to: copy)
                    continuation.resume(returning: copy)
                } catch { continuation.resume(throwing: error) }
            }
        }
    }

    func run(_ options: Options) {
        guard progress.isEmpty, let folder, !finished else { return }
        progress = "Preparing…"
        work = Task {
            for (i, file) in files.enumerated() {
                if Task.isCancelled { return }
                progress = "Processing \(i+1) of \(files.count)…"
                do {
                    let (output, type) = try await Task.detached {
                        try autoreleasepool {
                            let photo = try Photo(file)
                            return (try photo.export(options, to: folder), (options.format ?? photo.format).uti)
                        }
                    }.value
                    if Task.isCancelled { return }
                    let provider = NSItemProvider()
                    provider.suggestedName = output.lastPathComponent
                    provider.registerFileRepresentation(
                        forTypeIdentifier: type, fileOptions: [.openInPlace], visibility: .all
                    ) { done in
                        done(output, false, nil)
                        return nil
                    }
                    outputs.append(provider)
                } catch { problems.append("\(file.lastPathComponent) — \(error.localizedDescription)") }
            }
            if Task.isCancelled { return }
            progress = ""
            finished = true
            if problems.isEmpty { complete() }
        }
    }

    var inputCount: Int { inputs.count }
    var outputCount: Int { outputs.count }

    func complete() {
        guard !outputs.isEmpty else {
            cancel()
            return
        }
        if let staging { try? FileManager.default.removeItem(at: staging) }
        let item = NSExtensionItem()
        // Finder interprets omitted inputs as deletions.
        item.attachments = inputs + outputs
        context?.completeRequest(returningItems: [item])
    }

    func cancel() {
        work?.cancel()
        if let folder { try? FileManager.default.removeItem(at: folder) }
        context?.cancelRequest(withError: CocoaError(.userCancelled))
    }
}

struct Panel: View {
    @ObservedObject var model: ActionModel
    @State private var custom = false
    @State private var format: Format?
    @State private var percent = 100
    @State private var quality = 90
    private var acceptQuality: Bool { format?.lossy ?? model.formats.contains(where: \.lossy) }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                if let image = model.preview {
                    Image(decorative: image, scale: 1).resizable().scaledToFill().frame(width: 58, height: 58)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.name.isEmpty ? "MacToolbox Transform" : model.name).font(.title3.bold()).lineLimit(1)
                        .truncationMode(.middle)
                    Text(model.size).font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel", action: model.cancel).keyboardShortcut(.cancelAction)
            }
            Divider()
            if !model.progress.isEmpty {
                Spacer()
                ProgressView(model.progress).frame(maxWidth: .infinity)
            } else if model.finished {
                Text(model.outputCount == 1 ? "1 copy ready" : "\(model.outputCount) copies ready").font(.headline)
                ScrollView {
                    ForEach(model.problems.indices, id: \.self) { i in
                        Text(model.problems[i]).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Button(model.outputCount == 0 ? "Close" : "Save Copies", action: model.complete).keyboardShortcut(
                    .defaultAction)
            } else {
                if !model.problems.isEmpty { Text("\(model.problems.count) skipped").foregroundStyle(.orange) }
                if custom { settings } else { shortcuts }
            }
            Spacer(minLength: 0)
            Label("Original files stay unchanged.", systemImage: "checkmark.shield").font(.callout).foregroundStyle(
                .secondary)
        }.padding(20).frame(width: 456, height: 460)
    }

    private var shortcuts: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Convert to").font(.headline)
            HStack {
                ForEach(Format.available, id: \.self) { f in
                    Button {
                        model.run(Options(format: f))
                    } label: {
                        Text(f.rawValue.uppercased()).frame(maxWidth: .infinity)
                    }
                    .disabled(model.formats == [f])
                }
            }
            Text("Compress").font(.headline)
            HStack {
                if acceptQuality {
                    preset("Light", 90)
                    preset("Medium", 75)
                    preset("Strong", 50)
                } else {
                    preset("Optimize Losslessly", 100)
                }
            }
            Text("Resize").font(.headline)
            HStack {
                ForEach([20, 25, 50, 75], id: \.self) { value in
                    Button {
                        model.run(Options(percent: value))
                    } label: {
                        Text("\(value)%").frame(maxWidth: .infinity)
                    }
                }
            }
            Button {
                custom = true
            } label: {
                Label("Customize…", systemImage: "slider.horizontal.3")
            }.buttonStyle(.link).foregroundStyle(.primary)
        }.controlSize(.large)
    }

    private func preset(_ title: String, _ quality: Int) -> some View {
        Button {
            model.run(Options(quality: quality))
        } label: {
            Text(title).frame(maxWidth: .infinity)
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Format", selection: $format) {
                Text("Keep Original").tag(nil as Format?)
                ForEach(Format.available, id: \.self) { f in Text(f.rawValue.uppercased()).tag(Optional(f)) }
            }
            control("Scale", $percent)
            Text("\(max(1,(model.width * percent + 50)/100)) × \(max(1,(model.height * percent + 50)/100)) pixels")
                .font(.callout).foregroundStyle(.secondary)
            if acceptQuality { control("Quality", $quality) }
            Text("PNG and TIFF use lossless compression. JPG replaces transparency with white.").font(.callout)
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Back") { custom = false }
                Spacer()
                Button(model.inputCount > 1 ? "Create Copies" : "Create Copy") {
                    model.run(Options(format: format, percent: percent, quality: quality))
                }
                .keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
            }
        }
    }

    private func control(_ title: String, _ value: Binding<Int>) -> some View {
        HStack {
            Text(title).frame(width: 80, alignment: .leading)
            Slider(
                value: Binding(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = Int($0) }), in: 1...100,
                step: 1
            ).accessibilityLabel(title)
            Stepper("\(value.wrappedValue)%", value: value, in: 1...100).monospacedDigit()
        }
    }
}
