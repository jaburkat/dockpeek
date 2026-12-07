import AppKit
import ScreenCaptureKit

/// Captura miniaturas con ScreenCaptureKit.
/// macOS no puede capturar el contenido de una ventana ya minimizada, así que
/// guardamos en caché la última captura de cada ventana visible y la usamos después.
@MainActor
final class Thumbnails {
    static let shared = Thumbnails()

    private var cache: [CGWindowID: NSImage] = [:]
    private var timer: Timer?

    func cached(_ id: CGWindowID) -> NSImage? { cache[id] }

    var hasPermission: Bool { CGPreflightScreenCaptureAccess() }

    /// Refresca en segundo plano las ventanas visibles de la app activa, para que
    /// cuando el usuario minimice una ventana ya tengamos su imagen.
    func startBackgroundRefresh() {
        timer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { _ in
            MainActor.assumeIsolated {
                guard let app = NSWorkspace.shared.frontmostApplication,
                      app.processIdentifier != getpid() else { return }
                let ids = Windows.list(for: app).filter { !$0.isMinimized }.map(\.id)
                Task { await Thumbnails.shared.capture(ids) }
            }
        }
    }

    /// Captura las ventanas indicadas que estén en pantalla y actualiza la caché.
    @discardableResult
    func capture(_ ids: [CGWindowID]) async -> [CGWindowID: NSImage] {
        guard !ids.isEmpty, hasPermission else { return [:] }
        guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true) else {
            return [:]
        }
        let wanted = Set(ids)
        var result: [CGWindowID: NSImage] = [:]
        for w in content.windows where wanted.contains(w.windowID) && w.isOnScreen {
            let config = SCStreamConfiguration()
            let scale = min(1.0, 640.0 / max(w.frame.width, w.frame.height, 1)) * 2
            config.width = max(1, Int(w.frame.width * scale))
            config.height = max(1, Int(w.frame.height * scale))
            config.showsCursor = false
            config.ignoreShadowsSingleWindow = true
            let filter = SCContentFilter(desktopIndependentWindow: w)
            if let cg = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) {
                let img = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
                cache[w.windowID] = img
                result[w.windowID] = img
            }
        }
        return result
    }

    func forget(_ id: CGWindowID) { cache[id] = nil }
}
