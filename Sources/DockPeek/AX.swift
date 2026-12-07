import AppKit
import ApplicationServices

/// API privada (estable desde hace años y usada por AltTab, DockDoor, etc.)
/// para obtener el CGWindowID de un AXUIElement de ventana.
@_silgen_name("_AXUIElementGetWindow")
func _AXUIElementGetWindow(_ element: AXUIElement, _ wid: UnsafeMutablePointer<CGWindowID>) -> AXError

extension AXUIElement {
    func value(_ attribute: String) -> CFTypeRef? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &v) == .success else { return nil }
        return v
    }

    func string(_ attribute: String) -> String? { value(attribute) as? String }
    func bool(_ attribute: String) -> Bool? { (value(attribute) as? NSNumber)?.boolValue }

    func elements(_ attribute: String) -> [AXUIElement] {
        guard let v = value(attribute), CFGetTypeID(v) == CFArrayGetTypeID() else { return [] }
        return (v as! [AnyObject]).compactMap { obj in
            CFGetTypeID(obj) == AXUIElementGetTypeID() ? (obj as! AXUIElement) : nil
        }
    }

    func element(_ attribute: String) -> AXUIElement? {
        guard let v = value(attribute), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    private func axRaw(_ attribute: String) -> AXValue? {
        guard let v = value(attribute), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        return (v as! AXValue)
    }

    var position: CGPoint? {
        var p = CGPoint.zero
        guard let v = axRaw(kAXPositionAttribute), AXValueGetValue(v, .cgPoint, &p) else { return nil }
        return p
    }

    var size: CGSize? {
        var s = CGSize.zero
        guard let v = axRaw(kAXSizeAttribute), AXValueGetValue(v, .cgSize, &s) else { return nil }
        return s
    }

    /// Marco en coordenadas AX (origen arriba-izquierda de la pantalla principal).
    var frame: CGRect? {
        guard let p = position, let s = size else { return nil }
        return CGRect(origin: p, size: s)
    }

    var windowID: CGWindowID? {
        var id: CGWindowID = 0
        return _AXUIElementGetWindow(self, &id) == .success && id != 0 ? id : nil
    }

    @discardableResult
    func set(_ attribute: String, _ value: CFTypeRef) -> Bool {
        AXUIElementSetAttributeValue(self, attribute as CFString, value) == .success
    }

    @discardableResult
    func perform(_ action: String) -> Bool {
        AXUIElementPerformAction(self, action as CFString) == .success
    }
}

enum Coords {
    /// Convierte un rect en coordenadas AX/CG (arriba-izquierda) a coordenadas Cocoa (abajo-izquierda).
    static func toCocoa(_ r: CGRect) -> CGRect {
        let h = NSScreen.screens.first?.frame.height ?? 0
        return CGRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height)
    }
}
