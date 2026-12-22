import SwiftUI

let space = CGColorSpace(name: CGColorSpace.sRGB)!
let canvas = CGRect(x: 0, y: 0, width: 1024, height: 1024)

func bitmap(_ pixels: Int) -> CGContext {
    CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
              space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

let context = bitmap(1024)
context.translateBy(x: 0, y: canvas.height)
context.scaleBy(x: 1, y: -1)

func ink(_ rgb: Int, _ opacity: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: opacity)
}

func panel(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) -> CGPath {
    RoundedRectangle(cornerRadius: radius, style: .continuous)
        .path(in: CGRect(x: x, y: y, width: width, height: height)).cgPath
}

func clipped(to path: CGPath, _ draw: () -> Void) {
    context.saveGState()
    context.addPath(path)
    context.clip()
    draw()
    context.restoreGState()
}

func wash(_ colors: [CGColor], from x: CGFloat, _ y: CGFloat, to x2: CGFloat, _ y2: CGFloat) {
    let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
    context.drawLinearGradient(gradient, start: CGPoint(x: x, y: y), end: CGPoint(x: x2, y: y2),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func light(_ color: CGColor, at x: CGFloat, _ y: CGFloat, radius: CGFloat) {
    let gradient = CGGradient(colorsSpace: space, colors: [color, color.copy(alpha: 0)!] as CFArray, locations: nil)!
    let center = CGPoint(x: x, y: y)
    context.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                               endCenter: center, endRadius: radius, options: [])
}

func shadow(_ path: CGPath, _ color: CGColor, drop: CGFloat, blur: CGFloat, inside: Bool = false) {
    context.saveGState()
    if inside {
        context.addPath(path)
        context.clip()
        context.addRect(canvas.insetBy(dx: -200, dy: -200))
    }
    context.setShadow(offset: CGSize(width: 0, height: -drop), blur: blur, color: color)
    context.setFillColor(color.copy(alpha: 1)!)
    context.addPath(path)
    context.fillPath(using: .evenOdd)
    context.restoreGState()
}

func rim(_ path: CGPath, _ thickness: CGFloat, _ colors: [CGColor]) {
    let edge = path.copy(strokingWithWidth: thickness * 2, lineCap: .round, lineJoin: .round, miterLimit: 2)
    let rect = path.boundingBoxOfPath
    clipped(to: edge) {
        wash(colors, from: rect.midX, rect.minY, to: rect.midX, rect.maxY)
    }
}

func drawTile(_ tile: CGPath) {
    shadow(tile, ink(0x020416, 0.20), drop: 13, blur: 20)
    shadow(tile, ink(0x030321, 0.14), drop: 3, blur: 4)
    clipped(to: tile) {
        wash([ink(0x1B2044), ink(0x111638), ink(0x06091F)], from: 445, 100, to: 575, 924)
        light(ink(0x5260D6, 0.25), at: 370, 340, radius: 480)
        light(ink(0x02041B, 0.55), at: 862, 520, radius: 550)
        shadow(tile, ink(0xC0CFFF, 0.31), drop: 3, blur: 13, inside: true)
        shadow(tile, ink(0x080924, 0.62), drop: -6, blur: 15, inside: true)
        rim(tile, 3, [ink(0xDDE3FF, 0.28), ink(0x59678D, 0.06), ink(0x959CCD, 0.15)])
    }
}

func drawRearWindow(_ back: CGPath) {
    shadow(back, ink(0x020318, 0.70), drop: 26, blur: 56)
    shadow(back, ink(0x334DFF, 0.40), drop: 1, blur: 30)
    clipped(to: back) {
        wash([ink(0x496DFF), ink(0x242FD1), ink(0x341BEF)], from: 375, 222, to: 432, 650)
        light(ink(0x61E5FF, 0.62), at: 200, 202, radius: 214)
        light(ink(0x7264FB, 0.31), at: 700, 300, radius: 340)
        shadow(back, ink(0xC4CEFF, 0.86), drop: 8, blur: 36, inside: true)
        shadow(back, ink(0xB4C7FF, 0.43), drop: 3, blur: 9, inside: true)
        light(ink(0xA674FF, 0.5), at: 200, 642, radius: 126)
        rim(back, 2.5, [ink(0xF5FFFF, 0.86), ink(0xAAC9FF, 0.16), ink(0x958FFF, 0.54)])
    }
}

func drawControls(x: CGFloat, y: CGFloat) {
    for center in [x, x + 64, x + 128] {
        let bounds = CGRect(x: center - 21, y: y - 21, width: 42, height: 42)
        let dot = CGPath(ellipseIn: bounds, transform: nil)
        shadow(dot, ink(0x061692, 0.58), drop: 6, blur: 12)
        clipped(to: dot) {
            wash([ink(0xFFFFFF), ink(0xF4F7FF), ink(0xCFDDFF)], from: 0, bounds.minY, to: 0, bounds.maxY)
            rim(dot, 1.5, [ink(0xFFFFFF), ink(0xEAECFF, 0.5)])
        }
    }
}

func drawFrontWindow(_ front: CGPath) {
    shadow(front, ink(0x040626, 0.63), drop: 29, blur: 55)
    shadow(front, ink(0x0B0654, 0.48), drop: 7, blur: 15)
    shadow(front, ink(0x4C63FF, 0.37), drop: 10, blur: 43)
    clipped(to: front) {
        wash([ink(0xEFF3FF), ink(0xFBFAFF), ink(0xC9D0F9)], from: 489, 365, to: 645, 797)
        light(ink(0x6C89FA, 0.58), at: 376, 486, radius: 321)
        light(ink(0x817DE0, 0.28), at: 785, 470, radius: 257)
        light(ink(0x9DE1FF, 0.38), at: 292, 775, radius: 179)
        shadow(front, ink(0xFFFFFF, 0.90), drop: 12, blur: 42, inside: true)
        shadow(front, ink(0xFFFFFF, 0.68), drop: 3, blur: 14, inside: true)
        shadow(front, ink(0xE2EAFF, 0.62), drop: -6, blur: 19, inside: true)
        light(ink(0xFFFFFF, 0.65), at: 553, 788, radius: 169)
        rim(front, 3, [ink(0xFFFFFF), ink(0xFFFFFF, 0.47), ink(0xF6FCFF, 0.85)])
    }
}

func drawArrow(x: CGFloat, y: CGFloat, tip: CGFloat, wing: CGFloat, stroke: CGFloat, bar: CGFloat? = nil) {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: x, y: y))
    path.addLine(to: CGPoint(x: tip, y: y))
    path.move(to: CGPoint(x: tip - wing, y: y - wing))
    path.addLine(to: CGPoint(x: tip, y: y))
    path.addLine(to: CGPoint(x: tip - wing, y: y + wing))
    if let bar {
        path.move(to: CGPoint(x: bar, y: y - 86))
        path.addLine(to: CGPoint(x: bar, y: y + 86))
    }
    let glyph = path.copy(strokingWithWidth: stroke, lineCap: .round, lineJoin: .round, miterLimit: 2)
        .normalized(using: .winding)
    shadow(glyph, ink(0xFFFFFF), drop: 6, blur: 19)
    clipped(to: glyph) {
        wash([ink(0x3431E0), ink(0x2B3DF5), ink(0x3819D2)], from: 486, 478, to: 675, 667)
        shadow(glyph, ink(0x050491, 0.55), drop: 4, blur: 9, inside: true)
    }
}

// Draw at a fixed resolution so the screen's backing scale never changes the artwork.
func artwork(for pixels: Int) -> CGImage {
    context.clear(canvas)
    switch pixels {
    case 16:
        // At one pixel per stroke, the window controls and Tab stop would run together.
        drawTile(panel(64, 64, 896, 896, 206))
        drawRearWindow(panel(192, 192, 512, 448, 84))
        drawFrontWindow(panel(320, 384, 512, 448, 89))
        drawArrow(x: 416, y: 608, tip: 712, wing: 104, stroke: 72)
    case 32:
        drawTile(panel(96, 96, 832, 832, 187))
        drawRearWindow(panel(192, 224, 512, 416, 84))
        drawControls(x: 272, y: 272)
        drawFrontWindow(panel(288, 352, 544, 448, 89))
        drawArrow(x: 406, y: 576, tip: 608, wing: 82, stroke: 60, bar: 704)
    default:
        drawTile(panel(100, 100, 824, 824, 185))
        drawRearWindow(panel(180, 222, 540, 412, 84))
        drawControls(x: 261, y: 291)
        drawFrontWindow(panel(288, 365, 554, 428, 89))
        drawArrow(x: 406, y: 579, tip: 618, wing: 76, stroke: 48, bar: 707)
    }
    return context.makeImage()!
}

let master = artwork(for: 1024)

func png(at pixels: Int) throws -> Data {
    var image = master
    if pixels < master.width {
        let scaled = bitmap(pixels)
        scaled.interpolationQuality = .high
        scaled.draw(pixels <= 32 ? artwork(for: pixels) : master,
                    in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
        image = scaled.makeImage()!
    }
    guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return data
}

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources")
try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
let iconset = root.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

try png(at: 1024).write(to: root.appendingPathComponent("icon-1024.png"))
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 2 ? "@2x" : ""
        let name = "icon_\(size)x\(size)\(suffix).png"
        try png(at: size * scale).write(to: iconset.appendingPathComponent(name))
    }
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
