import AppKit
import ApplicationServices

struct DockHover: Equatable {
    let app: NSRunningApplication
    /// Marco del icono en coordenadas Cocoa.
    let iconFrame: CGRect

    static func == (a: DockHover, b: DockHover) -> Bool {
        a.app.processIdentifier == b.app.processIdentifier
    }
}

/// Observa el Dock vía Accessibility: el Dock emite
/// kAXSelectedChildrenChanged en su AXList cada vez que el cursor pasa sobre un icono.
@MainActor
final class DockWatcher {
    var onChange: ((DockHover?) -> Void)?

    private var observer: AXObserver?
    private var dockList: AXUIElement?
    private var dockPID: pid_t = 0
    private var retryTimer: Timer?

    func start() {
        attach()
        // Si el Dock se reinicia (killall Dock, cambio de ajustes), volver a engancharse.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard app?.bundleIdentifier == "com.apple.dock" else { return }
            MainActor.assumeIsolated {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self?.attach() }
            }
        }
        // Red de seguridad: comprobar periódicamente que seguimos enganchados.
        retryTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let current = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
                if self.observer == nil || current?.processIdentifier != self.dockPID { self.attach() }
            }
        }
    }

    private func attach() {
        detach()
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return }
        let pid = dock.processIdentifier
        let dockEl = AXUIElementCreateApplication(pid)
        guard let list = dockEl.elements(kAXChildrenAttribute).first(where: { $0.string(kAXRoleAttribute) == kAXListRole }) else {
            return
        }

        var obs: AXObserver?
        let callback: AXObserverCallback = { _, _, _, refcon in
            guard let refcon else { return }
            let me = Unmanaged<DockWatcher>.fromOpaque(refcon).takeUnretainedValue()
            MainActor.assumeIsolated { me.selectionChanged() }
        }
        guard AXObserverCreate(pid, callback, &obs) == .success, let obs else { return }
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        AXObserverAddNotification(obs, list, kAXSelectedChildrenChangedNotification as CFString, refcon)
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)

        observer = obs
        dockList = list
        dockPID = pid
    }

    private func detach() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        }
        observer = nil
        dockList = nil
        dockPID = 0
    }

    private func selectionChanged() {
        onChange?(currentHover())
    }

    func currentHover() -> DockHover? {
        guard let list = dockList,
              let item = list.elements(kAXSelectedChildrenAttribute).first,
              item.string(kAXSubroleAttribute) == "AXApplicationDockItem",
              let frame = item.frame
        else { return nil }

        guard let url = item.value(kAXURLAttribute) as? URL else { return nil }
        let target = url.standardizedFileURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let app = NSWorkspace.shared.runningApplications.first { app in
            guard let b = app.bundleURL else { return false }
            return b.standardizedFileURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")) == target
        }
        guard let app, app.processIdentifier != getpid() else { return nil }
        return DockHover(app: app, iconFrame: Coords.toCocoa(frame))
    }
}
