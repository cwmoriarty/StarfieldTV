import CoreGraphics
import SwiftUI

/// Fast software RGBA framebuffer for pixel-accurate retro effects (plasma, fire,
/// textured DDA raycaster, fractals, demoscene, and 8/16-bit hardware modes).
/// Renders at authentic widescreen retro resolution (~320×180) and blits nearest-neighbor
/// or smooth into SwiftUI `GraphicsContext` at 60+ FPS with zero per-pixel SwiftUI Path overhead.
final class RetroPixelBuffer {
    let width: Int
    let height: Int
    var pixels: [UInt32]

    private static let colorSpace = CGColorSpaceCreateDeviceRGB()
    private static let bitmapInfo = CGBitmapInfo(
        rawValue: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
    )

    init(width: Int, height: Int) {
        self.width = max(1, width)
        self.height = max(1, height)
        self.pixels = [UInt32](repeating: 0x000000FF, count: self.width * self.height)
    }

    /// Pack 8-bit RGBA into big-endian 32-bit word (`0xRRGGBBAA`).
    @inline(__always)
    static func rgba(_ r: Int, _ g: Int, _ b: Int, _ a: Int = 255) -> UInt32 {
        let rr = UInt32(max(0, min(255, r)))
        let gg = UInt32(max(0, min(255, g)))
        let bb = UInt32(max(0, min(255, b)))
        let aa = UInt32(max(0, min(255, a)))
        return (rr << 24) | (gg << 16) | (bb << 8) | aa
    }

    @inline(__always)
    static func rgbF(_ r: Double, _ g: Double, _ b: Double) -> UInt32 {
        rgba(Int(r * 255.0), Int(g * 255.0), Int(b * 255.0))
    }

    /// Apply CRT display palette tinting (EGA keeps true RGB; Amber/Green/Mono remap luminance).
    @inline(__always)
    static func tint(_ r: Int, _ g: Int, _ b: Int, palette: DisplayPalette) -> UInt32 {
        switch palette {
        case .ega:
            return rgba(r, g, b)
        case .amber:
            let lum = (r * 77 + g * 150 + b * 29) >> 8
            return rgba(min(255, (lum * 255) >> 8), (lum * 176) >> 8, (lum * 42) >> 8)
        case .phosphor:
            let lum = (r * 77 + g * 150 + b * 29) >> 8
            return rgba((lum * 64) >> 8, min(255, (lum * 255) >> 8), (lum * 84) >> 8)
        case .mono:
            let lum = (r * 77 + g * 150 + b * 29) >> 8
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
    func clear(_ color: UInt32 = 0x000000FF) {
        pixels.withUnsafeMutableBufferPointer { buf in
            buf.initialize(repeating: color)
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
        let idx = y * width + x
        let dst = pixels[idx]
        let nr = min(255, Int((dst >> 24) & 0xFF) + Int((add >> 24) & 0xFF))
        let ng = min(255, Int((dst >> 16) & 0xFF) + Int((add >> 16) & 0xFF))
        let nb = min(255, Int((dst >> 8) & 0xFF) + Int((add >> 8) & 0xFF))
        pixels[idx] = Self.rgba(nr, ng, nb)
    }

    @inline(__always)
    func blendAlpha(_ x: Int, _ y: Int, _ color: UInt32, alpha: Int) {
        guard x >= 0, x < width, y >= 0, y < height, alpha > 0 else { return }
        let idx = y * width + x
        if alpha >= 255 {
            pixels[idx] = color
            return
        }
        let dst = pixels[idx]
        let inv = 255 - alpha
        let nr = (Int((color >> 24) & 0xFF) * alpha + Int((dst >> 24) & 0xFF) * inv) >> 8
        let ng = (Int((color >> 16) & 0xFF) * alpha + Int((dst >> 16) & 0xFF) * inv) >> 8
        let nb = (Int((color >> 8) & 0xFF) * alpha + Int((dst >> 8) & 0xFF) * inv) >> 8
        pixels[idx] = Self.rgba(nr, ng, nb)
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
                    let diff = max(0.15, -nx * 0.45 - ny * 0.55 + nz * 0.70)
                    let spec = pow(max(0.0, -nx * 0.32 - ny * 0.40 + nz * 0.86), 14.0)
                    let pr = min(255, Int(Double(r) * diff + spec * 210))
                    let pg = min(255, Int(Double(g) * diff + spec * 210))
                    let pb = min(255, Int(Double(b) * diff + spec * 210))
                    pixels[row + x] = Self.tint(pr, pg, pb, palette: palette)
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
                shouldInterpolate: smooth,
                intent: .defaultIntent
            )
        }
        guard let cgImage else { return }
        context.withCGContext { cg in
            cg.interpolationQuality = smooth ? .medium : .none
            cg.setShouldAntialias(smooth)
            // CoreGraphics draws CGImage bottom-up inside SwiftUI's flipped coordinate space;
            // flip vertically so row 0 is at the top of the screen.
            cg.saveGState()
            cg.translateBy(x: 0, y: size.height)
            cg.scaleBy(x: 1, y: -1)
            cg.draw(cgImage, in: CGRect(origin: .zero, size: size))
            cg.restoreGState()
        }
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
