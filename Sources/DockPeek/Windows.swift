import AppKit
import ApplicationServices

struct AppWindow: Identifiable {
    let id: CGWindowID
    let element: AXUIElement
    let title: String
    let isMinimized: Bool
}

@MainActor
enum Windows {
    /// Ventanas "normales" de una app (incluye minimizadas y las de apps ocultas con ⌘H).
    /// Nota: macOS no expone por Accessibility las ventanas que están en otros Espacios.
    static func list(for app: NSRunningApplication) -> [AppWindow] {
        let appEl = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(appEl, 0.5)
        return appEl.elements(kAXWindowsAttribute).compactMap { w in
            let subrole = w.string(kAXSubroleAttribute)
            guard subrole == kAXStandardWindowSubrole || subrole == kAXDialogSubrole,
                  let id = w.windowID
            else { return nil }
            let title = w.string(kAXTitleAttribute).flatMap { $0.isEmpty ? nil : $0 } ?? (app.localizedName ?? "Ventana")
            return AppWindow(id: id, element: w, title: title, isMinimized: w.bool(kAXMinimizedAttribute) ?? false)
        }
    }

    static func focus(_ w: AppWindow, of app: NSRunningApplication) {
        if app.isHidden { app.unhide() }
        if w.isMinimized { w.element.set(kAXMinimizedAttribute, kCFBooleanFalse) }
        w.element.set(kAXMainAttribute, kCFBooleanTrue)
        w.element.perform(kAXRaiseAction)
        app.activate()
    }

    static func close(_ w: AppWindow) {
        if let button = w.element.element(kAXCloseButtonAttribute) {
            button.perform(kAXPressAction)
        }
    }

    /// Pulsa el botón verde real de la ventana (pantalla completa, o zoom si la app no la admite).
    static func zoom(_ w: AppWindow) {
        if let button = w.element.element("AXFullScreenButton") ?? w.element.element(kAXZoomButtonAttribute) {
            button.perform(kAXPressAction)
        }
    }

    static func toggleMinimize(_ w: AppWindow) {
        w.element.set(kAXMinimizedAttribute, w.isMinimized ? kCFBooleanFalse : kCFBooleanTrue)
    }
}
