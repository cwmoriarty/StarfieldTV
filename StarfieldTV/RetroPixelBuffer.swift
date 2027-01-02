import CoreGraphics
import SwiftUI

/// High-speed software RGBA8888 framebuffer + Z-buffer for authentic pixel-art,
/// textured raycasting, 3D Phong meshes, additive particle glow, and demoscene effects.
/// Memory layout is always byte-order `[R, G, B, A]` matching `premultipliedLast | byteOrder32Big`.
final class RetroPixelBuffer {
    let width: Int
    let height: Int
    var pixels: [UInt32]
    var zbuf: [Float]

    private static let colorSpace = CGColorSpaceCreateDeviceRGB()
    private static let bitmapInfo = CGBitmapInfo(
        rawValue: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
    )

    static let black: UInt32 = rgba(0, 0, 0, 255)

    init(width: Int, height: Int) {
        self.width = max(1, width)
        self.height = max(1, height)
        let count = self.width * self.height
        self.pixels = [UInt32](repeating: Self.black, count: count)
        self.zbuf = [Float](repeating: Float.greatestFiniteMagnitude, count: count)
    }

    /// Pack 8-bit RGBA into host-endian word whose in-memory bytes are `[R, G, B, A]`.
    @inline(__always)
    static func rgba(_ r: Int, _ g: Int, _ b: Int, _ a: Int = 255) -> UInt32 {
        let rr = UInt32(max(0, min(255, r)))
        let gg = UInt32(max(0, min(255, g)))
        let bb = UInt32(max(0, min(255, b)))
        let aa = UInt32(max(0, min(255, a)))
        return UInt32(littleEndian: rr | (gg << 8) | (bb << 16) | (aa << 24))
    }

    @inline(__always)
    static func rgbF(_ r: Double, _ g: Double, _ b: Double) -> UInt32 {
        rgba(Int(r * 255.0), Int(g * 255.0), Int(b * 255.0))
    }

    @inline(__always)
    static func unpackRGB(_ word: UInt32) -> (Int, Int, Int) {
        let le = word.littleEndian
        return (Int(le & 0xFF), Int((le >> 8) & 0xFF), Int((le >> 16) & 0xFF))
    }

    /// Apply CRT display palette tinting (EGA keeps true RGB; Amber/Green/Mono remap luminance).
    @inline(__always)
    static func tint(_ r: Int, _ g: Int, _ b: Int, palette: DisplayPalette) -> UInt32 {
        switch palette {
        case .ega:
            return rgba(r, g, b)
        case .amber:
            let lum = (max(0, min(255, r)) * 77 + max(0, min(255, g)) * 150 + max(0, min(255, b)) * 29) >> 8
            return rgba(min(255, (lum * 255) >> 8), (lum * 176) >> 8, (lum * 40) >> 8)
        case .phosphor:
            let lum = (max(0, min(255, r)) * 77 + max(0, min(255, g)) * 150 + max(0, min(255, b)) * 29) >> 8
            return rgba((lum * 56) >> 8, min(255, (lum * 255) >> 8), (lum * 76) >> 8)
        case .mono:
            let lum = (max(0, min(255, r)) * 77 + max(0, min(255, g)) * 150 + max(0, min(255, b)) * 29) >> 8
            return rgba(lum, lum, lum)
        }
    }

    @inline(__always)
    static func hsv(_ h: Double, _ s: Double, _ v: Double, palette: DisplayPalette) -> UInt32 {
        let hh = ((h.truncatingRemainder(dividingBy: 1.0)) + 1.0).truncatingRemainder(dividingBy: 1.0) * 6.0
        let i = Int(hh)
        let f = hh - Double(i)
        let p = v * (1.0 - s)
        let q = v * (1.0 - s * f)
        let t = v * (1.0 - s * (1.0 - f))
        let (rf, gf, bf): (Double, Double, Double) = switch i % 6 {
        case 0: (v, t, p)
        case 1: (q, v, p)
        case 2: (p, v, t)
        case 3: (p, q, v)
        case 4: (t, p, v)
        default: (v, p, q)
        }
        return tint(Int(rf * 255), Int(gf * 255), Int(bf * 255), palette: palette)
    }

    @inline(__always)
    func clear(_ color: UInt32 = RetroPixelBuffer.black) {
        pixels.withUnsafeMutableBufferPointer { buf in
            buf.initialize(repeating: color)
        }
    }

    @inline(__always)
    func clearZ() {
        zbuf.withUnsafeMutableBufferPointer { buf in
            buf.initialize(repeating: Float.greatestFiniteMagnitude)
        }
    }

    @inline(__always)
    func setPixel(_ x: Int, _ y: Int, _ color: UInt32) {
        guard x >= 0, x < width, y >= 0, y < height else { return }
        pixels[y * width + x] = color
    }

    @inline(__always)
    func blendAdd(_ x: Int, _ y: Int, r: Int, g: Int, b: Int, palette: DisplayPalette) {
        guard x >= 0, x < width, y >= 0, y < height else { return }
        let add = Self.tint(r, g, b, palette: palette)
        let (ar, ag, ab) = Self.unpackRGB(add)
        let idx = y * width + x
        let (dr, dg, db) = Self.unpackRGB(pixels[idx])
        pixels[idx] = Self.rgba(min(255, dr + ar), min(255, dg + ag), min(255, db + ab))
    }

    @inline(__always)
    func blendAlpha(_ x: Int, _ y: Int, _ color: UInt32, alpha: Int) {
        guard x >= 0, x < width, y >= 0, y < height, alpha > 0 else { return }
        let idx = y * width + x
        if alpha >= 255 {
            pixels[idx] = color
            return
        }
        let (sr, sg, sb) = Self.unpackRGB(color)
        let (dr, dg, db) = Self.unpackRGB(pixels[idx])
        let inv = 255 - alpha
        pixels[idx] = Self.rgba(
            (sr * alpha + dr * inv) >> 8,
            (sg * alpha + dg * inv) >> 8,
            (sb * alpha + db * inv) >> 8
        )
    }

    func fillRect(_ x0: Int, _ y0: Int, _ w: Int, _ h: Int, _ color: UInt32) {
        let sx = max(0, x0)
        let sy = max(0, y0)
        let ex = min(width, x0 + w)
        let ey = min(height, y0 + h)
        guard sx < ex, sy < ey else { return }
        for y in sy..<ey {
            let row = y * width
            for x in sx..<ex {
                pixels[row + x] = color
            }
        }
    }

    func fillVerticalGradient(
        y0: Int, y1: Int,
        top: (Int, Int, Int), bottom: (Int, Int, Int),
        dither: Bool = false, palette: DisplayPalette
    ) {
        let sy = max(0, y0)
        let ey = min(height, y1)
        let span = max(1, y1 - y0)
        guard sy < ey else { return }
        for y in sy..<ey {
            let f = Double(y - y0) / Double(span)
            let row = y * width
            if !dither {
                let c = Self.tint(
                    Int(Double(top.0) + Double(bottom.0 - top.0) * f),
                    Int(Double(top.1) + Double(bottom.1 - top.1) * f),
                    Int(Double(top.2) + Double(bottom.2 - top.2) * f),
                    palette: palette
                )
                for x in 0..<width { pixels[row + x] = c }
            } else {
                for x in 0..<width {
                    let df = min(1.0, max(0.0, f + (Self.bayer4(x, y) - 0.5) * 0.09))
                    pixels[row + x] = Self.tint(
                        Int(Double(top.0) + Double(bottom.0 - top.0) * df),
                        Int(Double(top.1) + Double(bottom.1 - top.1) * df),
                        Int(Double(top.2) + Double(bottom.2 - top.2) * df),
                        palette: palette
                    )
                }
            }
        }
    }

    func drawLine(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ color: UInt32) {
        var x = x0, y = y0
        let dx = abs(x1 - x0), dy = -abs(y1 - y0)
        let sx = x0 < x1 ? 1 : -1
        let sy = y0 < y1 ? 1 : -1
        var err = dx + dy
        while true {
            setPixel(x, y, color)
            if x == x1 && y == y1 { break }
            let e2 = 2 * err
            if e2 >= dy { err += dy; x += sx }
            if e2 <= dx { err += dx; y += sy }
        }
    }

    func fillCircle(_ cx: Int, _ cy: Int, _ radius: Int, _ color: UInt32) {
        guard radius > 0 else { setPixel(cx, cy, color); return }
        let r2 = radius * radius
        let sy = max(0, cy - radius), ey = min(height - 1, cy + radius)
        let sx = max(0, cx - radius), ex = min(width - 1, cx + radius)
        guard sy <= ey, sx <= ex else { return }
        for y in sy...ey {
            let dy = y - cy
            let dy2 = dy * dy
            let row = y * width
            for x in sx...ex {
                let dx = x - cx
                if dx * dx + dy2 <= r2 {
                    pixels[row + x] = color
                }
            }
        }
    }

    func fillEllipse(_ cx: Int, _ cy: Int, _ rx: Int, _ ry: Int, _ color: UInt32) {
        guard rx > 0, ry > 0 else { return }
        let sy = max(0, cy - ry), ey = min(height - 1, cy + ry)
        let sx = max(0, cx - rx), ex = min(width - 1, cx + rx)
        guard sy <= ey, sx <= ex else { return }
        let invRx2 = 1.0 / Double(rx * rx)
        let invRy2 = 1.0 / Double(ry * ry)
        for y in sy...ey {
            let dy = Double(y - cy)
            let dyTerm = dy * dy * invRy2
            let row = y * width
            for x in sx...ex {
                let dx = Double(x - cx)
                if dx * dx * invRx2 + dyTerm <= 1.0 {
                    pixels[row + x] = color
                }
            }
        }
    }

    /// Soft radial additive glow splat (ideal for OS X Flurry, fireworks, stars, lasers).
    func drawGlowDisk(_ cx: Int, _ cy: Int, radius: Int, r: Int, g: Int, b: Int, palette: DisplayPalette) {
        guard radius > 0 else { return }
        let sy = max(0, cy - radius), ey = min(height - 1, cy + radius)
        let sx = max(0, cx - radius), ex = min(width - 1, cx + radius)
        guard sy <= ey, sx <= ex else { return }
        let invR2 = 1.0 / Double(radius * radius)
        for y in sy...ey {
            let dy = Double(y - cy)
            let dy2 = dy * dy
            for x in sx...ex {
                let dx = Double(x - cx)
                let d2 = (dx * dx + dy2) * invR2
                if d2 < 1.0 {
                    let w = (1.0 - d2) * (1.0 - d2)
                    blendAdd(x, y, r: Int(Double(r) * w), g: Int(Double(g) * w), b: Int(Double(b) * w), palette: palette)
                }
            }
        }
    }

    func fillShadedSphere(_ cx: Int, _ cy: Int, _ radius: Int, r: Int, g: Int, b: Int, palette: DisplayPalette) {
        guard radius > 0 else { return }
        let r2 = Double(radius * radius)
        let invR = 1.0 / Double(radius)
        let sy = max(0, cy - radius), ey = min(height - 1, cy + radius)
        let sx = max(0, cx - radius), ex = min(width - 1, cx + radius)
        guard sy <= ey, sx <= ex else { return }
        for y in sy...ey {
            let dy = Double(y - cy)
            let dy2 = dy * dy
            let row = y * width
            for x in sx...ex {
                let dx = Double(x - cx)
                let d2 = dx * dx + dy2
                if d2 <= r2 {
                    let nz = sqrt(max(0.0, r2 - d2)) * invR
                    let nx = dx * invR
                    let ny = dy * invR
                    let diff = max(0.16, -nx * 0.44 - ny * 0.54 + nz * 0.72)
                    let spec = pow(max(0.0, -nx * 0.30 - ny * 0.38 + nz * 0.87), 16.0)
                    let rim = pow(1.0 - nz, 3.0) * 0.22
                    let pr = min(255, Int(Double(r) * (diff + rim) + spec * 225))
                    let pg = min(255, Int(Double(g) * (diff + rim) + spec * 225))
                    let pb = min(255, Int(Double(b) * (diff + rim) + spec * 235))
                    pixels[row + x] = Self.tint(pr, pg, pb, palette: palette)
                }
            }
        }
    }

    /// Z-buffered 3D filled triangle rasterizer with constant face color (flat/Phong lit).
    func fillTriangleZ(
        _ p0: (x: Double, y: Double, z: Double),
        _ p1: (x: Double, y: Double, z: Double),
        _ p2: (x: Double, y: Double, z: Double),
        color: UInt32
    ) {
        let minX = max(0, Int(floor(min(p0.x, min(p1.x, p2.x)))))
        let maxX = min(width - 1, Int(ceil(max(p0.x, max(p1.x, p2.x)))))
        let minY = max(0, Int(floor(min(p0.y, min(p1.y, p2.y)))))
        let maxY = min(height - 1, Int(ceil(max(p0.y, max(p1.y, p2.y)))))
        guard minX <= maxX, minY <= maxY else { return }

        let area = (p1.x - p0.x) * (p2.y - p0.y) - (p2.x - p0.x) * (p1.y - p0.y)
        guard abs(area) > 1e-4 else { return }
        let invArea = 1.0 / area

        for y in minY...maxY {
            let py = Double(y) + 0.5
            let row = y * width
            for x in minX...maxX {
                let px = Double(x) + 0.5
                let w0 = ((p1.x - px) * (p2.y - py) - (p2.x - px) * (p1.y - py)) * invArea
                if w0 < 0 { continue }
                let w1 = ((p2.x - px) * (p0.y - py) - (p0.x - px) * (p2.y - py)) * invArea
                if w1 < 0 { continue }
                let w2 = 1.0 - w0 - w1
                if w2 < 0 { continue }
                let z = Float(w0 * p0.z + w1 * p1.z + w2 * p2.z)
                let idx = row + x
                if z < zbuf[idx] {
                    zbuf[idx] = z
                    pixels[idx] = color
                }
            }
        }
    }

    /// Draw a multi-color ASCII pixel-art sprite at `(x, y)` (top-left) with integer scaling and optional horizontal flip.
    func drawSprite(
        _ rows: [String],
        colors: [Character: UInt32],
        x: Int,
        y: Int,
        scale: Int = 1,
        flipX: Bool = false
    ) {
        let s = max(1, scale)
        for (ry, line) in rows.enumerated() {
            let chars = Array(line)
            let count = chars.count
            for cx in 0..<count {
                let ch = flipX ? chars[count - 1 - cx] : chars[cx]
                guard let col = colors[ch] else { continue }
                if s == 1 {
                    setPixel(x + cx, y + ry, col)
                } else {
                    fillRect(x + cx * s, y + ry * s, s, s, col)
                }
            }
        }
    }

    func drawText5x7(_ text: String, x: Int, y: Int, scale: Int = 1, color: UInt32) {
        var cursorX = x
        let step = 6 * scale
        for ch in text.uppercased() {
            if let rows = RetroFont5x7.glyphs[ch] {
                for (r, bits) in rows.enumerated() {
                    for b in 0..<5 where ((bits >> (4 - b)) & 1) == 1 {
                        if scale == 1 {
                            setPixel(cursorX + b, y + r, color)
                        } else {
                            fillRect(cursorX + b * scale, y + r * scale, scale, scale, color)
                        }
                    }
                }
            }
            cursorX += step
        }
    }

    /// 4x4 Bayer ordered dithering threshold in [0, 1).
    @inline(__always)
    static func bayer4(_ x: Int, _ y: Int) -> Double {
        let table: [Int] = [
             0,  8,  2, 10,
            12,  4, 14,  6,
             3, 11,  1,  9,
            15,  7, 13,  5
        ]
        return Double(table[((y & 3) << 2) | (x & 3)]) / 16.0
    }

    /// Render the pixel buffer into a SwiftUI `GraphicsContext` filling `size`.
    func blit(into context: inout GraphicsContext, size: CGSize, smooth: Bool = false) {
        let useSmooth = smooth || RetroRenderStyle.hiDef
        let byteCount = width * height * 4
        let cgImage: CGImage? = pixels.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return nil }
            let data = Data(bytes: base, count: byteCount)
            guard let provider = CGDataProvider(data: data as CFData) else { return nil }
            return CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: Self.colorSpace,
                bitmapInfo: Self.bitmapInfo,
                provider: provider,
                decode: nil,
                shouldInterpolate: useSmooth,
                intent: .defaultIntent
            )
        }
        guard let cgImage else { return }
        context.withCGContext { cg in
            cg.interpolationQuality = useSmooth ? .high : .none
            cg.setShouldAntialias(useSmooth)
            cg.saveGState()
            cg.translateBy(x: 0, y: size.height)
            cg.scaleBy(x: 1, y: -1)
            cg.draw(cgImage, in: CGRect(origin: .zero, size: size))
            cg.restoreGState()
        }
    }
}

/// Scoped active render style propagated from `StarfieldView.renderMode` so all 176 modes
/// distinguish crisp pixel-exact `Original` output from smooth high-resolution `Hi-Def` output.
enum RetroRenderStyle {
    nonisolated(unsafe) static var hiDef: Bool = false

    @inline(__always)
    static func withHiDef<T>(_ enabled: Bool, _ body: () -> T) -> T {
        let previous = hiDef
        hiDef = enabled
        defer { hiDef = previous }
        return body()
    }
}

/// Shared pooled framebuffers keyed by resolution to avoid per-frame allocations.
enum RetroBufferPool {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var buffers: [String: RetroPixelBuffer] = [:]

    static func acquire(width: Int = 320, height: Int = 180) -> RetroPixelBuffer {
        let key = "\(width)x\(height)"
        lock.lock()
        defer { lock.unlock() }
        if let existing = buffers[key] {
            return existing
        }
        let created = RetroPixelBuffer(width: width, height: height)
        buffers[key] = created
        return created
    }
}

/// Resolves the enclosing bundle (main app or `.saver` plugin) for Metal shaders and asset plates.
final class StarfieldBundleToken {
    static let bundle: Bundle = Bundle(for: StarfieldBundleToken.self)
}

/// Lightweight 3D vector helper used by classic wireframe modules.
struct Vec3 {
    var x: Double
    var y: Double
    var z: Double

    static func + (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
    static func - (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
    static func * (a: Vec3, s: Double) -> Vec3 { Vec3(x: a.x * s, y: a.y * s, z: a.z * s) }

    func dot(_ b: Vec3) -> Double { x * b.x + y * b.y + z * b.z }
    func cross(_ b: Vec3) -> Vec3 {
        Vec3(x: y * b.z - z * b.y, y: z * b.x - x * b.z, z: x * b.y - y * b.x)
    }
    var length: Double { sqrt(x * x + y * y + z * z) }
    var normalized: Vec3 {
        let len = length
        return len > 1e-9 ? Vec3(x: x / len, y: y / len, z: z / len) : Vec3(x: 0, y: 0, z: 1)
    }
    func rotated(rx: Double, ry: Double, rz: Double) -> Vec3 {
        let cx = cos(rx), sx = sin(rx)
        let y1 = y * cx - z * sx
        let z1 = y * sx + z * cx
        let cy = cos(ry), sy = sin(ry)
        let x2 = x * cy + z1 * sy
        let z2 = -x * sy + z1 * cy
        let cz = cos(rz), sz = sin(rz)
        return Vec3(x: x2 * cz - y1 * sz, y: x2 * sz + y1 * cz, z: z2)
    }
}

/// Classic 5x7 monochrome bitmap font used by vintage pixel-buffer modules.
enum RetroFont5x7 {
    static let glyphs: [Character: [UInt8]] = [
        "A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
        "B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
        "C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
        "D": [0x1E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x1E],
        "E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
        "F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
        "G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0E],
        "H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
        "I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
        "J": [0x07, 0x02, 0x02, 0x02, 0x12, 0x12, 0x0C],
        "K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
        "L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
        "M": [0x11, 0x1B, 0x15, 0x11, 0x11, 0x11, 0x11],
        "N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
        "O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
        "P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
        "Q": [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
        "R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
        "S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
        "T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
        "U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
        "V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
        "W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
        "X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
        "Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
        "Z": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
        "0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
        "1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
        "2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
        "3": [0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
        "4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
        "5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
        "6": [0x0E, 0x10, 0x10, 0x1E, 0x11, 0x11, 0x0E],
        "7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
        "8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
        "9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x01, 0x0E],
        ":": [0x00, 0x04, 0x04, 0x00, 0x04, 0x04, 0x00],
        ".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
        "-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
        "&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
        "#": [0x0A, 0x0A, 0x1F, 0x0A, 0x1F, 0x0A, 0x0A],
        "(": [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02],
        ")": [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08],
        "/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
        ",": [0x00, 0x00, 0x00, 0x00, 0x04, 0x04, 0x08],
        "\"": [0x0A, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00],
        "*": [0x00, 0x0A, 0x04, 0x1F, 0x04, 0x0A, 0x00],
        "+": [0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00],
        " ": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]
    ]
}
