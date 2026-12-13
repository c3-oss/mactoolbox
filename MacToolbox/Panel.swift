import SwiftUI
import TransformCore

@MainActor
final class ActionModel: ObservableObject {
    @Published var name = ""
    @Published var preview: CGImage?
    @Published var size = ""
    @Published var width = 0
    @Published var height = 0
    @Published var formats = Set<Format>()
    @Published var progress = "Reading images…"
    @Published var showProgress = false
    @Published var fraction = 0.0
    @Published var problems: [String] = []
    @Published var finished = false
    private var files: [URL] = []
    private var work: Task<Void, Never>?
    private var indicator: Task<Void, Never>?
    weak var window: NSWindow?
    let inputCount: Int
    @Published var outputCount = 0
    @Published var reviewing = false
    private let scratch = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var pending: [(URL, URL)] = []
    private var access: [URL: URL] = [:]

    private func begin(_ text: String) {
        progress = text
        fraction = 0
        indicator = Task {
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { showProgress = true }
        }
    }

    private func end() {
        indicator?.cancel()
        showProgress = false
        progress = ""
    }

    init(_ urls: [URL]) {
        inputCount = urls.count
        name = urls.count == 1 ? urls[0].lastPathComponent : "\(urls.count) images"
        begin("Reading images…")
        work = Task {
            for (i, file) in urls.enumerated() {
                if Task.isCancelled { return }
                progress = "Reading \(i+1) of \(urls.count)…"
                do {
                    let first = files.isEmpty
                    let photo = try await Task.detached { try Photo(file) }.value
                    if first {
                        width = photo.width
                        height = photo.height
                        size =
                            (urls.count > 1 ? "First image  ·  " : "") + "\(width) × \(height)  ·  "
                            + ByteCountFormatter.string(fromByteCount: Int64(photo.bytes), countStyle: .file)
                        preview = await Task.detached { photo.preview() }.value
                    }
                    formats.insert(photo.format)
                    files.append(file)
                } catch { problems.append("\(file.lastPathComponent) — \(error.localizedDescription)") }
                fraction = Double(i + 1) / Double(urls.count)
            }
            finished = files.isEmpty
            end()
        }
    }

    private func writable(_ folder: URL) throws -> URL {
        let defaults = UserDefaults.standard
        let key = "folder." + folder.path
        var stale = false
        if let data = defaults.data(forKey: key),
            let url = try? URL(
                resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI], relativeTo: nil,
                bookmarkDataIsStale: &stale),
            url.standardizedFileURL.path == folder.standardizedFileURL.path, !stale,
            url.startAccessingSecurityScopedResource()
        {
            return url
        }
        let chooser = NSOpenPanel()
        chooser.canChooseDirectories = true
        chooser.canChooseFiles = false
        chooser.directoryURL = folder
        chooser.prompt = "Allow Access"
        chooser.message = "Select \(folder.lastPathComponent) to save copies next to your originals."
        guard chooser.runModal() == .OK, let url = chooser.url else { throw CancellationError() }
        guard url.resolvingSymlinksInPath().path == folder.resolvingSymlinksInPath().path else {
            throw CocoaError(.fileWriteNoPermission)
        }
        let data = try url.bookmarkData(
            options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        defaults.set(data, forKey: key)
        _ = url.startAccessingSecurityScopedResource()
        return url
    }

    func run(_ options: Options) {
        guard progress.isEmpty, !finished else { return }
        work = Task {

            do {
                for folder in Set(files.map { $0.deletingLastPathComponent() }) {
                    if access[folder] == nil && !FileManager.default.isWritableFile(atPath: folder.path) {
                        access[folder] = try writable(folder)
                    }
                }
            } catch is CancellationError { return } catch {
                problems.append(error.localizedDescription)
                finished = true
                return
            }
            begin("Preparing…")
            for (i, file) in files.enumerated() {
                if Task.isCancelled { return }
                progress = "Processing \(i+1) of \(files.count)…"
                do {
                    let parent = file.deletingLastPathComponent()
                    let target = access[parent] ?? parent
                    let stage = scratch.appendingPathComponent(String(i))
                    try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: true)
                    let result = try await Task.detached {
                        try autoreleasepool { try Photo(file).export(options, to: stage) }
                    }.value
                    if Task.isCancelled { return }
                    pending.append((result, target))
                } catch { problems.append("\(file.lastPathComponent) — \(error.localizedDescription)") }
                fraction = Double(i + 1) / Double(files.count)
            }
            end()
            if problems.isEmpty {
                save()
            } else {
                reviewing = !pending.isEmpty
                finished = true
            }
        }
    }
    func save() {
        reviewing = false
        for (source, folder) in pending {
            do {
                let data = try Data(contentsOf: source, options: .mappedIfSafe)
                var number = 1
                while true {
                    let base = source.deletingPathExtension().lastPathComponent
                    let name = number == 1 ? base : "\(base) \(number)"
                    let file = folder.appendingPathComponent(name).appendingPathExtension(source.pathExtension)
                    do {
                        try data.write(to: file, options: .withoutOverwriting)
                        outputCount += 1
                        break
                    } catch CocoaError.fileWriteFileExists { number += 1 }
                }
            } catch { problems.append("\(source.lastPathComponent) — \(error.localizedDescription)") }
        }
        pending.removeAll()
        finished = true
        if problems.isEmpty { complete() }
    }
    func complete() { window?.close() }
    func stop() {
        work?.cancel()
        for url in access.values { url.stopAccessingSecurityScopedResource() }
        access.removeAll()
        try? FileManager.default.removeItem(at: scratch)
        indicator?.cancel()
    }
    func cancel() {
        stop()
        complete()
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
                if model.showProgress {
                    ProgressView(value: model.fraction).frame(maxWidth: .infinity)
                    Text(model.progress)
                }
            } else if model.finished {
                Text(model.outputCount == 1 ? "1 copy saved" : "\(model.outputCount) copies saved").font(.headline)
                ScrollView {
                    ForEach(model.problems.indices, id: \.self) { i in
                        Text(model.problems[i]).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if model.reviewing {
                    Button("Save Successful Copies", action: model.save).keyboardShortcut(.defaultAction)
                } else {
                    Button("Close", action: model.complete).keyboardShortcut(.defaultAction)
                }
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
