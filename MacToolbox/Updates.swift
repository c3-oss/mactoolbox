import AppKit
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
    private lazy var controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)

    var automaticChecks: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    func start() {
        controller.startUpdater()
    }

    func check() {
        controller.checkForUpdates(nil)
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
