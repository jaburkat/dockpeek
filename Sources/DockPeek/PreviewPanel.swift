import AppKit
import SwiftUI

enum Settings {
    /// 1 = mostrar siempre que haya ventanas; 2 = solo si la app tiene varias.
    static var minWindows: Int {
        get { max(1, UserDefaults.standard.integer(forKey: "minWindows")) }
        set { UserDefaults.standard.set(newValue, forKey: "minWindows") }
    }
    static var hideMenuIcon: Bool {
        get { UserDefaults.standard.bool(forKey: "hideMenuIcon") }
        set { UserDefaults.standard.set(newValue, forKey: "hideMenuIcon") }
    }
    static var onlyMinimized: Bool {
        get { UserDefaults.standard.bool(forKey: "onlyMinimized") }
        set { UserDefaults.standard.set(newValue, forKey: "onlyMinimized") }
    }
}

// MARK: - Modelo

struct PreviewItem: Identifiable {
    let window: AppWindow
    var image: NSImage?
    var id: CGWindowID { window.id }
}

@MainActor
final class PreviewModel: ObservableObject {
    @Published var appName = ""
    @Published var appIcon: NSImage?
    @Published var items: [PreviewItem] = []
    /// Tamaño de miniatura y columnas: se calculan según la cantidad de ventanas y el espacio de pantalla.
    @Published var thumbWidth: CGFloat = 220
    @Published var columns = 1
    @Published var hoveredCard: CGWindowID?
    @Published var hoveredButton: String?

    var onFocus: (AppWindow) -> Void = { _ in }
    var onClose: (AppWindow) -> Void = { _ in }
    var onMinimize: (AppWindow) -> Void = { _ in }
    var onZoom: (AppWindow) -> Void = { _ in }
}

// MARK: - Vistas

struct PreviewView: View {
    @ObservedObject var model: PreviewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if let icon = model.appIcon {
                    Image(nsImage: icon).resizable().frame(width: 16, height: 16)
                }
                Text(model.appName).font(.system(size: 12, weight: .semibold))
                Text("· \(model.items.count)").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            let cols = max(1, model.columns)
            let rows = stride(from: 0, to: model.items.count, by: cols).map {
                Array(model.items[$0..<min($0 + cols, model.items.count)])
            }
            VStack(alignment: .leading, spacing: PreviewMetrics.spacing) {
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: PreviewMetrics.spacing) {
                        ForEach(rows[r]) { item in
                            WindowCard(item: item, model: model)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.15)))
        .fixedSize()
    }
}

enum PreviewMetrics {
    static let maxThumb: CGFloat = 220
    static let minThumb: CGFloat = 120
    static let aspect: CGFloat = 0.64          // alto / ancho de la miniatura
    static let spacing: CGFloat = 10
    static let cardExtraW: CGFloat = 12        // padding de la tarjeta
    static let cardExtraH: CGFloat = 12 + 6 + 15 // padding + separación + título
    static let chromeW: CGFloat = 24           // padding del panel
    static let chromeH: CGFloat = 24 + 16 + 8  // padding + cabecera

    static func size(count n: Int, cols: Int, thumb: CGFloat) -> CGSize {
        let rows = Int(ceil(Double(n) / Double(cols)))
        let w = CGFloat(cols) * (thumb + cardExtraW) + CGFloat(cols - 1) * spacing + chromeW
        let h = CGFloat(rows) * (thumb * aspect + cardExtraH) + CGFloat(rows - 1) * spacing + chromeH
        return CGSize(width: w, height: h)
    }

    /// Elige el tamaño de miniatura más grande (y la cuadrícula) que quepa en `avail`.
    /// Dock abajo: se llenan filas a lo ancho. Dock lateral: se llenan columnas a lo alto.
    static func fit(count n: Int, in avail: CGSize, sideDock: Bool) -> (thumb: CGFloat, cols: Int) {
        guard n > 0 else { return (maxThumb, 1) }
        var thumb = maxThumb
        while thumb >= minThumb {
            let cols: Int
            if sideDock {
                let rowH = thumb * aspect + cardExtraH + spacing
                let maxRows = max(1, Int((avail.height - chromeH + spacing) / rowH))
                let rows = min(n, maxRows)
                cols = Int(ceil(Double(n) / Double(rows)))
            } else {
                let colW = thumb + cardExtraW + spacing
                let maxCols = max(1, Int((avail.width - chromeW + spacing) / colW))
                cols = min(n, maxCols)
            }
            let s = size(count: n, cols: cols, thumb: thumb)
            if s.width <= avail.width && s.height <= avail.height { return (thumb, cols) }
            thumb -= 10
        }
        // Muchísimas ventanas: miniatura mínima y tantas columnas como quepan.
        let colW = minThumb + cardExtraW + spacing
        return (minThumb, max(1, min(n, Int((avail.width - chromeW + spacing) / colW))))
    }
}

struct WindowCard: View {
    let item: PreviewItem
    @ObservedObject var model: PreviewModel
    private var hovering: Bool { model.hoveredCard == item.id }

    private var thumbSize: CGSize {
        CGSize(width: model.thumbWidth, height: model.thumbWidth * PreviewMetrics.aspect)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                thumbnail
                    .frame(width: thumbSize.width, height: thumbSize.height)
                    .background(Color.black.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .opacity(item.window.isMinimized ? 0.75 : 1)

                if hovering {
                    TrafficLights(item: item, model: model)
                        .padding(7)
                }
            }

            HStack(spacing: 4) {
                if item.window.isMinimized {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                        .help("Minimizada")
                }
                Text(item.window.title)
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(width: thumbSize.width, alignment: .leading)
        }
        .padding(6)
        .background(hovering ? Color.accentColor.opacity(0.25) : .clear, in: RoundedRectangle(cornerRadius: 10))
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { model.hoveredCard = item.id } else if model.hoveredCard == item.id { model.hoveredCard = nil }
        }
        .onTapGesture { model.onFocus(item.window) }
    }

    @ViewBuilder private var thumbnail: some View {
        if let img = item.image {
            Image(nsImage: img).resizable().aspectRatio(contentMode: .fit)
        } else {
            VStack(spacing: 6) {
                if let icon = model.appIcon {
                    Image(nsImage: icon).resizable().frame(width: 48, height: 48)
                }
                Text(item.window.isMinimized ? "Minimizada (sin vista previa aún)" : "Sin vista previa")
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }
    }
}

/// Botones rojo / amarillo / verde como los de las ventanas de macOS.
/// Los símbolos aparecen al pasar el cursor sobre el grupo, igual que en el sistema.
struct TrafficLights: View {
    let item: PreviewItem
    @ObservedObject var model: PreviewModel
    private var groupID: String { "lights-\(item.id)" }
    private var showSymbols: Bool { model.hoveredButton == groupID }

    var body: some View {
        HStack(spacing: 8) {
            light(color: Color(red: 1.00, green: 0.37, blue: 0.34),
                  border: Color(red: 0.88, green: 0.24, blue: 0.21),
                  symbol: "xmark", help: "Cerrar") { model.onClose(item.window) }
            light(color: Color(red: 1.00, green: 0.74, blue: 0.18),
                  border: Color(red: 0.87, green: 0.60, blue: 0.10),
                  symbol: item.window.isMinimized ? "plus" : "minus",
                  help: item.window.isMinimized ? "Restaurar" : "Minimizar") { model.onMinimize(item.window) }
            light(color: Color(red: 0.16, green: 0.78, blue: 0.25),
                  border: Color(red: 0.10, green: 0.64, blue: 0.16),
                  symbol: "arrow.up.left.and.arrow.down.right", help: "Pantalla completa") { model.onZoom(item.window) }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(.ultraThinMaterial, in: Capsule())
        .onHover { inside in
            if inside { model.hoveredButton = groupID } else if model.hoveredButton == groupID { model.hoveredButton = nil }
        }
    }

    private func light(color: Color, border: Color, symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle().fill(color)
                Circle().strokeBorder(border, lineWidth: 0.5)
                if showSymbols {
                    Image(systemName: symbol)
                        .font(.system(size: 7, weight: .heavy))
                        .foregroundStyle(Color.black.opacity(0.55))
                }
            }
            .frame(width: 12, height: 12)
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

// MARK: - Panel

final class FirstMouseHostingView<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class PreviewPanelController {
    private let model = PreviewModel()
    private let panel: NSPanel
    private var current: DockHover?
    private var trackTimer: Timer?
    private var outsideTicks = 0
    private var loadTask: Task<Void, Never>?

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = FirstMouseHostingView(rootView: PreviewView(model: model))

        model.onFocus = { [weak self] w in
            guard let self, let app = self.current?.app else { return }
            Windows.focus(w, of: app)
            self.hide()
        }
        model.onClose = { [weak self] w in
            Windows.close(w)
            Thumbnails.shared.forget(w.id)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self?.reload() }
        }
        model.onZoom = { [weak self] w in
            guard let self, let app = self.current?.app else { return }
            Windows.focus(w, of: app)
            self.hide()
            DispatchQueue.main.asyncAfter(deadline: .now() + (w.isMinimized ? 0.6 : 0.15)) {
                Windows.zoom(w)
            }
        }
        model.onMinimize = { [weak self] w in
            Task { @MainActor in
                if !w.isMinimized { await Thumbnails.shared.capture([w.id]) }
                Windows.toggleMinimize(w)
                try? await Task.sleep(nanoseconds: 600_000_000)
                self?.reload()
            }
        }
    }

    /// Llamado cuando cambia el icono bajo el cursor en el Dock.
    func dockHoverChanged(_ hover: DockHover?) {
        guard let hover else { return } // salir del Dock lo gestiona el timer de seguimiento
        if hover == current, panel.isVisible { return }
        show(hover)
    }

    private func show(_ hover: DockHover) {
        current = hover
        model.appName = hover.app.localizedName ?? ""
        model.appIcon = hover.app.icon
        if !reload() { return }
        startTracking()
    }

    /// Reconstruye la lista de ventanas. Devuelve false si no hay nada que mostrar.
    @discardableResult
    private func reload() -> Bool {
        guard let hover = current else { return false }
        var windows = Windows.list(for: hover.app)
        if Settings.onlyMinimized { windows = windows.filter(\.isMinimized) }
        guard !windows.isEmpty, windows.count >= Settings.minWindows else {
            hide()
            return false
        }
        model.items = windows.map { PreviewItem(window: $0, image: Thumbnails.shared.cached($0.id)) }
        layout(for: hover)
        panel.orderFrontRegardless()

        // Capturas frescas de las ventanas visibles.
        loadTask?.cancel()
        let ids = windows.filter { !$0.isMinimized }.map(\.id)
        let pid = hover.app.processIdentifier
        loadTask = Task { @MainActor [weak self] in
            let images = await Thumbnails.shared.capture(ids)
            guard let self, !Task.isCancelled, self.current?.app.processIdentifier == pid else { return }
            for i in self.model.items.indices {
                if let img = images[self.model.items[i].id] { self.model.items[i].image = img }
            }
        }
        return true
    }

    private func layout(for hover: DockHover) {
        let icon = hover.iconFrame
        let screen = NSScreen.screens.first { $0.frame.intersects(icon) } ?? NSScreen.main ?? NSScreen.screens[0]
        let sf = screen.frame

        // Deducir la orientación del Dock según dónde está el icono.
        let edge: NSRectEdge
        if icon.minY - sf.minY < 150 { edge = .minY }
        else if icon.minX - sf.minX < 150 { edge = .minX }
        else { edge = .maxX }

        // Espacio máximo para el panel: así nunca ocupa toda la pantalla.
        let avail = edge == .minY
            ? CGSize(width: sf.width * 0.7, height: (icon.minY - sf.minY > 0 ? sf.maxY - icon.maxY : sf.height) * 0.75)
            : CGSize(width: sf.width * 0.6, height: sf.height * 0.85)
        let fit = PreviewMetrics.fit(count: model.items.count, in: avail, sideDock: edge != .minY)
        model.thumbWidth = fit.thumb
        model.columns = fit.cols
        let host = panel.contentView!
        host.layoutSubtreeIfNeeded()
        let computed = PreviewMetrics.size(count: model.items.count, cols: fit.cols, thumb: fit.thumb)
        var size = CGSize(width: computed.width + 6, height: computed.height + 6)
        let maxW = sf.width - 20, maxH = sf.height - 20
        size = CGSize(width: min(size.width, maxW), height: min(size.height, maxH))

        let gap: CGFloat = 6
        var origin: CGPoint
        switch edge {
        case .minX: origin = CGPoint(x: icon.maxX + gap, y: icon.midY - size.height / 2)
        case .maxX: origin = CGPoint(x: icon.minX - gap - size.width, y: icon.midY - size.height / 2)
        default:    origin = CGPoint(x: icon.midX - size.width / 2, y: icon.maxY + gap)
        }
        origin.x = min(max(origin.x, sf.minX + 10), sf.maxX - size.width - 10)
        origin.y = min(max(origin.y, sf.minY + 10), sf.maxY - size.height - 10)
        panel.setFrame(CGRect(origin: origin, size: size), display: true)
    }

    // Ocultar cuando el cursor sale del icono y del panel.
    private func startTracking() {
        trackTimer?.invalidate()
        outsideTicks = 0
        trackTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        guard let hover = current, panel.isVisible else { return }
        let mouse = NSEvent.mouseLocation
        let keep = panel.frame.union(hover.iconFrame).insetBy(dx: -8, dy: -8)
        if keep.contains(mouse) {
            outsideTicks = 0
        } else {
            outsideTicks += 1
            if outsideTicks >= 3 { hide() }
        }
    }

    func hide() {
        trackTimer?.invalidate()
        trackTimer = nil
        loadTask?.cancel()
        panel.orderOut(nil)
        current = nil
    }
}
