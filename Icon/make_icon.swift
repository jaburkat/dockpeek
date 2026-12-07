// Genera Icon/AppIcon.icns.   Uso: swift Icon/make_icon.swift
import AppKit

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

func drawIcon(size: CGFloat) -> NSImage {
    NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
        let s = size / 1024
        func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect {
            NSRect(x: x * s, y: y * s, width: w * s, height: h * s)
        }

        // Fondo tipo "squircle" de macOS con degradado.
        let bg = NSBezierPath(roundedRect: R(100, 100, 824, 824), xRadius: 185 * s, yRadius: 185 * s)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = .black.withAlphaComponent(0.3)
        shadow.shadowOffset = NSSize(width: 0, height: -10 * s)
        shadow.shadowBlurRadius = 24 * s
        shadow.set()
        rgb(40, 60, 140).setFill()
        bg.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(colors: [rgb(92, 120, 255), rgb(150, 82, 235)])!.draw(in: bg, angle: -60)

        // Dock en la parte inferior.
        let dock = NSBezierPath(roundedRect: R(190, 175, 644, 120), xRadius: 40 * s, yRadius: 40 * s)
        NSColor.white.withAlphaComponent(0.28).setFill()
        dock.fill()
        let appColors = [rgb(255, 196, 70), rgb(255, 255, 255), rgb(90, 220, 160), rgb(255, 120, 120)]
        for (i, c) in appColors.enumerated() {
            let x = 230 + CGFloat(i) * 150
            let icon = NSBezierPath(roundedRect: R(x, 195, 80, 80), xRadius: 20 * s, yRadius: 20 * s)
            c.setFill()
            icon.fill()
        }
        // Indicador del icono "señalado".
        NSColor.white.setFill()
        NSBezierPath(ovalIn: R(413, 179, 14, 14)).fill()

        // Panel flotante con las miniaturas.
        let panel = NSBezierPath(roundedRect: R(170, 360, 684, 400), xRadius: 46 * s, yRadius: 46 * s)
        NSGraphicsContext.saveGraphicsState()
        let ps = NSShadow()
        ps.shadowColor = .black.withAlphaComponent(0.25)
        ps.shadowOffset = NSSize(width: 0, height: -8 * s)
        ps.shadowBlurRadius = 30 * s
        ps.set()
        NSColor.white.withAlphaComponent(0.92).setFill()
        panel.fill()
        NSGraphicsContext.restoreGraphicsState()

        // Flecha del panel apuntando al icono.
        let tip = NSBezierPath()
        tip.move(to: NSPoint(x: 385 * s, y: 362 * s))
        tip.line(to: NSPoint(x: 420 * s, y: 322 * s))
        tip.line(to: NSPoint(x: 455 * s, y: 362 * s))
        tip.close()
        NSColor.white.withAlphaComponent(0.92).setFill()
        tip.fill()

        // Tres ventanas en miniatura con sus botones rojo/amarillo/verde.
        let thumbs: [(CGFloat, NSColor)] = [(205, rgb(120, 150, 255)), (420, rgb(170, 130, 245)), (635, rgb(110, 200, 220))]
        for (x, c) in thumbs {
            let win = NSBezierPath(roundedRect: R(x, 400, 185, 320), xRadius: 24 * s, yRadius: 24 * s)
            c.withAlphaComponent(0.9).setFill()
            win.fill()
            let bar = NSBezierPath(roundedRect: R(x, 660, 185, 60), xRadius: 24 * s, yRadius: 24 * s)
            NSColor.white.withAlphaComponent(0.55).setFill()
            bar.fill()
            for (i, lc) in [rgb(255, 95, 87), rgb(254, 188, 46), rgb(40, 200, 64)].enumerated() {
                lc.setFill()
                NSBezierPath(ovalIn: R(x + 20 + CGFloat(i) * 32, 678, 22, 22)).fill()
            }
            NSColor.white.withAlphaComponent(0.7).setFill()
            for row in 0..<3 {
                let w: CGFloat = row == 2 ? 90 : 140
                NSBezierPath(roundedRect: R(x + 22, 600 - CGFloat(row) * 50, w, 22), xRadius: 11 * s, yRadius: 11 * s).fill()
            }
        }
        return true
    }
}

func png(_ img: NSImage, _ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    img.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let dir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Icon")
let iconset = dir.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
let image = drawIcon(size: 1024)
for base in [16, 32, 128, 256, 512] {
    try! png(image, base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try! png(image, base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try! png(image, 1024).write(to: dir.appendingPathComponent("AppIcon.png"))
print("ok")
