import AppKit
import Security
import Sparkle

@MainActor
final class Updates: NSObject, SPUUpdaterDelegate {
    var busy = false {
        didSet {
            if !busy {
                let action = pending
                pending = nil
                action?()
            }
        }
    }
    private var pending: (() -> Void)?
    private var controller: SPUStandardUpdaterController?
    private let key: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "dev.mactoolbox.images.updates",
        kSecAttrAccount as String: "github",
    ]
    func start() {
        var query = key
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
            let data = result as? Data, let token = String(data: data, encoding: .utf8)
        else { return }
        let driver =
            controller
            ?? SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
        driver.updater.httpHeaders = ["Authorization": "Bearer " + token, "Accept": "application/vnd.github.raw+json"]
        if controller == nil {
            controller = driver
            driver.startUpdater()
        }
    }
    func configure() {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "Private updates"
        alert.informativeText =
            "Enter a fine-grained GitHub token with read-only Contents access to c3-oss/mactoolbox. It will be stored in your Mac’s Keychain. Saving enables daily checks. Disconnect to stop checks and remove the token."
        let field = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 330, height: 24))
        field.placeholderString = "GitHub access token"
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        alert.addButton(withTitle: "Save and Check")
        alert.addButton(withTitle: "Cancel")
        if controller != nil { alert.addButton(withTitle: "Disconnect") }
        let choice = alert.runModal()
        if choice == .alertThirdButtonReturn {
            SecItemDelete(key as CFDictionary)
            controller?.updater.automaticallyChecksForUpdates = false
            controller?.updater.httpHeaders = nil
            controller = nil
            return
        }
        let token = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard choice == .alertFirstButtonReturn, !token.isEmpty else { return }
        var attributes = key
        attributes[kSecValueData as String] = Data(token.utf8)
        var status = SecItemAdd(attributes as CFDictionary, nil)
        if status == errSecDuplicateItem {
            status = SecItemUpdate(key as CFDictionary, [kSecValueData as String: Data(token.utf8)] as CFDictionary)
        }
        guard status == errSecSuccess else {
            NSAlert(error: NSError(domain: NSOSStatusErrorDomain, code: Int(status))).runModal()
            return
        }
        start()
        controller?.updater.automaticallyChecksForUpdates = true
        controller?.checkForUpdates(nil)
    }
    func check() {
        guard let controller else {
            configure()
            return
        }
        controller.checkForUpdates(nil)
    }
    func updater(_ updater: SPUUpdater, willDownloadUpdate item: SUAppcastItem, with request: NSMutableURLRequest) {
        guard request.url?.host == "api.github.com", request.url?.scheme == "https",
            request.url?.path.hasPrefix("/repos/c3-oss/mactoolbox/releases/assets/") == true
        else {
            request.setValue(nil, forHTTPHeaderField: "Authorization")
            return
        }
        request.setValue("application/octet-stream", forHTTPHeaderField: "Accept")
    }
    func updater(
        _ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem,
        untilInvokingBlock installHandler: @escaping () -> Void
    ) -> Bool {
        guard busy else { return false }
        pending = installHandler
        return true
    }
}
