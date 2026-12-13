import AppKit
import UniformTypeIdentifiers

// Hand off URLs only. Finder can end its operation before the user chooses a preset.
final class ActionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let providers = context.inputItems.compactMap { $0 as? NSExtensionItem }.flatMap { $0.attachments ?? [] }
        Task { @MainActor in
            do {
                var urls: [URL] = []
                for provider in providers {
                    let type =
                        provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
                        ? UTType.fileURL.identifier
                        : provider.registeredTypeIdentifiers.first ?? UTType.image.identifier
                    let url: URL = try await withCheckedThrowingContinuation { continuation in
                        provider.loadItem(forTypeIdentifier: type, options: nil) { item, error in
                            if let url = item as? URL, url.isFileURL {
                                continuation.resume(returning: url)
                            } else {
                                continuation.resume(throwing: error ?? CocoaError(.fileReadUnsupportedScheme))
                            }
                        }
                    }
                    urls.append(url)
                }
                guard !urls.isEmpty else { throw CocoaError(.fileReadUnknown) }
                let host = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
                    .deletingLastPathComponent()
                let config = NSWorkspace.OpenConfiguration()
                config.addsToRecentItems = false
                config.activates = true
                _ = try await NSWorkspace.shared.open(urls, withApplicationAt: host, configuration: config)
                context.completeRequest(returningItems: context.inputItems.compactMap { $0 as? NSExtensionItem })
            } catch { context.cancelRequest(withError: error) }
        }
    }
}
