import AppKit
import ApplicationServices
import ServiceManagement

@main
struct DockPeekMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory) // sin icono en el Dock, solo barra de menú
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let watcher = DockWatcher()
    private var panel: PreviewPanelController!
    private var permissionTimer: Timer?
    private var started = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel = PreviewPanelController()
        setupStatusItem()

        // Permisos: Accesibilidad (obligatorio) y Grabación de pantalla (para miniaturas).
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if AXIsProcessTrustedWithOptions(opts) {
            startWatching()
        } else {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    if AXIsProcessTrusted() { self?.startWatching() }
                }
            }
        }
        if !CGPreflightScreenCaptureAccess() { CGRequestScreenCaptureAccess() }
    }

    private func startWatching() {
        guard !started else { return }
        started = true
        permissionTimer?.invalidate()
        watcher.onChange = { [weak self] hover in self?.panel.dockHoverChanged(hover) }
        watcher.start()
        Thumbnails.shared.startBackgroundRefresh()
    }

    // MARK: - Menú

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.on.rectangle", accessibilityDescription: "DockPeek")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        statusItem.isVisible = !Settings.hideMenuIcon
    }

    /// Volver a abrir DockPeek (Spotlight, Finder o `open`) mientras ya está en marcha
    /// vuelve a mostrar el icono de la barra de menú.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if Settings.hideMenuIcon {
            Settings.hideMenuIcon = false
            statusItem.isVisible = true
        }
        return false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let ax = AXIsProcessTrusted()
        let sc = CGPreflightScreenCaptureAccess()
        menu.addItem(withTitle: "DockPeek", action: nil, keyEquivalent: "")
        let axItem = menu.addItem(withTitle: ax ? "✓ Accesibilidad" : "✗ Accesibilidad — clic para abrir Ajustes",
                                  action: ax ? nil : #selector(openAccessibility), keyEquivalent: "")
        axItem.target = self
        let scItem = menu.addItem(withTitle: sc ? "✓ Grabación de pantalla" : "✗ Grabación de pantalla — clic para abrir Ajustes",
                                  action: sc ? nil : #selector(openScreenRecording), keyEquivalent: "")
        scItem.target = self
        menu.addItem(.separator())

        let one = menu.addItem(withTitle: "Mostrar con 1 ventana o más", action: #selector(setMinOne), keyEquivalent: "")
        one.target = self
        one.state = Settings.minWindows == 1 ? .on : .off
        let two = menu.addItem(withTitle: "Mostrar solo si hay 2+ ventanas", action: #selector(setMinTwo), keyEquivalent: "")
        two.target = self
        two.state = Settings.minWindows >= 2 ? .on : .off
        let onlyMin = menu.addItem(withTitle: "Solo ventanas minimizadas", action: #selector(toggleOnlyMinimized), keyEquivalent: "")
        onlyMin.target = self
        onlyMin.state = Settings.onlyMinimized ? .on : .off

        menu.addItem(.separator())
        let login = menu.addItem(withTitle: "Abrir al iniciar sesión", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off

        let hide = menu.addItem(withTitle: "Ocultar icono de la barra de menú", action: #selector(hideMenuIcon), keyEquivalent: "")
        hide.target = self

        menu.addItem(.separator())
        menu.addItem(withTitle: "Salir", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func setMinOne() { Settings.minWindows = 1 }
    @objc private func setMinTwo() { Settings.minWindows = 2 }
    @objc private func toggleOnlyMinimized() { Settings.onlyMinimized.toggle() }

    @objc private func hideMenuIcon() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "¿Ocultar el icono de DockPeek?"
        alert.informativeText = "DockPeek seguirá funcionando. Para volver a ver el icono, abre DockPeek otra vez desde Spotlight o el Finder."
        alert.addButton(withTitle: "Ocultar")
        alert.addButton(withTitle: "Cancelar")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        Settings.hideMenuIcon = true
        statusItem.isVisible = false
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSLog("DockPeek: login item error \(error)")
        }
    }

    @objc private func openAccessibility() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    @objc private func openScreenRecording() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }
}
