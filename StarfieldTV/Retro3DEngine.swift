import SwiftUI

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

private let keyLight = Vec3(x: -0.45, y: -0.62, z: -0.64).normalized

private struct LitFace {
    let pts: [CGPoint]
    let depth: Double
    let color: Color
    let strokeColor: Color?
}

private func project(_ v: Vec3, cx: CGFloat, cy: CGFloat, focal: CGFloat, camZ: Double) -> (CGPoint, Double)? {
    let z = v.z + camZ
    guard z > 0.2 else { return nil }
    let s = Double(focal) / z
    return (CGPoint(x: cx + CGFloat(v.x * s), y: cy + CGFloat(v.y * s)), z)
}

// MARK: - 5x7 Bitmap Font for 3D Text & Marquee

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

// MARK: - Win95 OpenGL 3D Engine (Pure-Math Software Renderer)

enum Retro3DEngine {
    // Shared pre-generated maze (11x11 odd-grid recursive backtracker)
    private static let mazeSize = 11
    private static let mazeGrid: [[Bool]] = {
        var grid = Array(repeating: Array(repeating: true, count: mazeSize), count: mazeSize)
        var rng = RetroRNG(seed: 0x1995_3D4A_2E17)
        func carve(_ x: Int, _ y: Int) {
            grid[y][x] = false
            var dirs = [(2, 0), (-2, 0), (0, 2), (0, -2)]
            for i in stride(from: dirs.count - 1, through: 1, by: -1) {
                let j = rng.nextInt(i + 1)
                dirs.swapAt(i, j)
            }
            for (dx, dy) in dirs {
                let nx = x + dx, ny = y + dy
                if nx > 0 && ny > 0 && nx < mazeSize - 1 && ny < mazeSize - 1 && grid[ny][nx] {
                    grid[y + dy / 2][x + dx / 2] = false
                    carve(nx, ny)
                }
            }
        }
        carve(1, 1)
        // Add a couple loops so the walker takes varied paths
        grid[3][4] = false
        grid[7][6] = false
        grid[5][2] = false
        return grid
    }()

    // Precomputed autonomous wall-following tour through mazeGrid
    private static let mazeTour: [(x: Double, y: Double, dirX: Double, dirY: Double)] = {
        let dirs = [(1, 0), (0, 1), (-1, 0), (0, -1)]
        var x = 1, y = 1, d = 0
        var path: [(Int, Int, Int)] = []
        for _ in 0..<240 {
            path.append((x, y, d))
            let right = (d + 1) % 4
            let left = (d + 3) % 4
            let back = (d + 2) % 4
            var chosen = back
            for cand in [right, d, left, back] {
                let nx = x + dirs[cand].0, ny = y + dirs[cand].1
                if nx >= 0 && ny >= 0 && nx < mazeSize && ny < mazeSize && !mazeGrid[ny][nx] {
                    chosen = cand
                    break
                }
            }
            d = chosen
            x += dirs[d].0
            y += dirs[d].1
        }
        return path.map { (Double($0.0) + 0.5, Double($0.1) + 0.5, Double(dirs[$0.2].0), Double(dirs[$0.2].1)) }
    }()

    // Precomputed deterministic 3D Pipes lattice sequences (regenerates per cycle)
    private struct PipeSeg {
        let a: Vec3
        let b: Vec3
        let colorIndex: Int
        let isElbow: Bool
        let isTeapot: Bool
    }

    private static let pipeCycleSegments: [PipeSeg] = {
        var rng = RetroRNG(seed: 0x3D91_9E57_1995)
        let gx = 9, gy = 7, gz = 9
        let halfX = 4.0, halfY = 3.0, halfZ = 4.0
        var occ = Set<Int>()
        func key(_ x: Int, _ y: Int, _ z: Int) -> Int { (z * gy + y) * gx + x }
        func world(_ x: Int, _ y: Int, _ z: Int) -> Vec3 {
            Vec3(x: (Double(x) - halfX) * 0.9, y: (Double(y) - halfY) * 0.9, z: (Double(z) - halfZ) * 0.9)
        }
        let dirs = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
        var segs: [PipeSeg] = []
        var totalTeapots = 0

        for pipeRun in 0..<8 {
            var cx = rng.nextInt(gx), cy = rng.nextInt(gy), cz = rng.nextInt(gz)
            var tries = 0
            while occ.contains(key(cx, cy, cz)) && tries < 40 {
                cx = rng.nextInt(gx); cy = rng.nextInt(gy); cz = rng.nextInt(gz)
                tries += 1
            }
            if occ.contains(key(cx, cy, cz)) { continue }
            occ.insert(key(cx, cy, cz))
            var dir = rng.nextInt(6)
            let colorIdx = pipeRun % 6

            for step in 0..<32 {
                let wantStraight = rng.nextUnit() < 0.62
                var options: [Int] = []
                if wantStraight {
                    options.append(dir)
                }
                for cand in 0..<6 where cand != dir && cand != (dir ^ 1) {
                    options.append(cand)
                }
                if !wantStraight {
                    options.append(dir)
                }
                var moved = false
                var picked = dir
                // Shuffle non-first options
                if options.count > 2 {
                    for i in stride(from: options.count - 1, through: 2, by: -1) {
                        let j = 1 + rng.nextInt(i)
                        options.swapAt(i, j)
                    }
                }
                for cand in options {
                    let (dx, dy, dz) = dirs[cand]
                    let nx = cx + dx, ny = cy + dy, nz = cz + dz
                    if nx >= 0 && nx < gx && ny >= 0 && ny < gy && nz >= 0 && nz < gz && !occ.contains(key(nx, ny, nz)) {
                        let isElbow = (step > 0 && cand != dir)
                        let teapot = isElbow && totalTeapots < 4 && rng.nextUnit() < 0.14
                        if teapot { totalTeapots += 1 }
                        segs.append(PipeSeg(
                            a: world(cx, cy, cz),
                            b: world(nx, ny, nz),
                            colorIndex: colorIdx,
                            isElbow: isElbow,
                            isTeapot: teapot
                        ))
                        occ.insert(key(nx, ny, nz))
                        cx = nx; cy = ny; cz = nz
                        picked = cand
                        moved = true
                        break
                    }
                }
                if !moved { break }
                dir = picked
            }
        }
        return segs
    }()

    // MARK: - 1. 3D Pipes (sspipes.scr)
    static func drawPipes(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 0.92
        let camZ = 8.4
        let yaw = elapsed * 2.1
        let pitch = 0.28 + sin(elapsed * 0.9) * 0.18

        let maxPool = Int(Double(pipeCycleSegments.count) * min(1.0, 0.55 + density.scaleFactor * 0.35))
        let cycle = max(20, maxPool)
        let cursor = (elapsed * 32.0).truncatingRemainder(dividingBy: Double(cycle + 14))
        let visibleCount = min(cycle, max(1, Int(cursor)))
        let fadeOut = cursor > Double(cycle + 4) ? max(0.0, 1.0 - (cursor - Double(cycle + 4)) / 10.0) : 1.0

        struct PipeDraw {
            let p1: CGPoint
            let p2: CGPoint
            let depth: Double
            let radius: CGFloat
            let colorIndex: Int
            let isElbow: Bool
            let isTeapot: Bool
            let startDepth: Double
        }

        var items: [PipeDraw] = []
        items.reserveCapacity(visibleCount)

        for i in 0..<visibleCount {
            let seg = pipeCycleSegments[i]
            let a = seg.a.rotated(rx: pitch, ry: yaw, rz: 0)
            let b = seg.b.rotated(rx: pitch, ry: yaw, rz: 0)
            guard let (pa, za) = project(a, cx: cx, cy: cy, focal: focal, camZ: camZ),
                  let (pb, zb) = project(b, cx: cx, cy: cy, focal: focal, camZ: camZ) else { continue }
            let midZ = (za + zb) * 0.5
            let r = max(3.5, focal * CGFloat(0.16 / midZ))
            items.append(PipeDraw(
                p1: pa, p2: pb, depth: midZ, radius: r,
                colorIndex: seg.colorIndex, isElbow: seg.isElbow, isTeapot: seg.isTeapot, startDepth: za
            ))
        }
        items.sort { $0.depth > $1.depth }

        context.opacity = fadeOut
        for item in items {
            let shade = max(0.28, min(1.0, 1.45 - item.depth * 0.085))
            let darkRim = palette.shaded(index: item.colorIndex, intensity: shade * 0.44)
            let midColor = palette.shaded(index: item.colorIndex, intensity: shade * 0.90)
            let specColor = palette.shaded(index: item.colorIndex, intensity: min(1.22, shade * 1.30))

            var pipe = Path()
            pipe.move(to: item.p1)
            pipe.addLine(to: item.p2)
            // Outer cylindrical shadow rim + lit cylinder body for 3D metallic depth
            context.stroke(pipe, with: .color(darkRim), style: StrokeStyle(lineWidth: item.radius * 2.05, lineCap: .round))
            context.stroke(pipe, with: .color(midColor), style: StrokeStyle(lineWidth: item.radius * 1.56, lineCap: .round))

            // Specular highlight stripe simulating Phong tube lighting
            let dx = item.p2.x - item.p1.x
            let dy = item.p2.y - item.p1.y
            let len = max(1, hypot(dx, dy))
            let nx = -dy / len * item.radius * 0.34
            let ny = dx / len * item.radius * 0.34
            var hi = Path()
            hi.move(to: CGPoint(x: item.p1.x + nx, y: item.p1.y + ny))
            hi.addLine(to: CGPoint(x: item.p2.x + nx, y: item.p2.y + ny))
            context.stroke(hi, with: .color(specColor), style: StrokeStyle(lineWidth: max(1.2, item.radius * 0.42), lineCap: .round))

            if item.isTeapot {
                // Iconic classic Win95 Easter egg: Utah teapot joint
                let r = item.radius * 1.65
                let c = item.p1
                let body = CGRect(x: c.x - r, y: c.y - r * 0.78, width: r * 2.0, height: r * 1.56)
                context.fill(Path(ellipseIn: body), with: .color(midColor))
                context.stroke(Path(ellipseIn: body), with: .color(specColor.opacity(0.6)), lineWidth: 1.2)
                var spout = Path()
                spout.move(to: CGPoint(x: c.x + r * 0.85, y: c.y))
                spout.addLine(to: CGPoint(x: c.x + r * 1.55, y: c.y - r * 0.45))
                context.stroke(spout, with: .color(specColor), style: StrokeStyle(lineWidth: max(2, r * 0.36), lineCap: .round))
                let handle = CGRect(x: c.x - r * 1.48, y: c.y - r * 0.48, width: r * 0.72, height: r * 0.96)
                context.stroke(Path(ellipseIn: handle), with: .color(midColor), lineWidth: max(1.5, r * 0.24))
                let lid = CGRect(x: c.x - r * 0.24, y: c.y - r * 1.08, width: r * 0.48, height: r * 0.42)
                context.fill(Path(ellipseIn: lid), with: .color(specColor))
            } else if item.isElbow {
                // Ball joint sphere
                let r = item.radius * 1.32
                let rect = CGRect(x: item.p1.x - r, y: item.p1.y - r, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: rect), with: .color(midColor))
                let glint = CGRect(x: item.p1.x - r * 0.42, y: item.p1.y - r * 0.42, width: r * 0.56, height: r * 0.56)
                context.fill(Path(ellipseIn: glint), with: .color(specColor))
            }
        }
        context.opacity = 1.0
    }

    // MARK: - 2. 3D Maze (ssmaze.scr — Textured DDA Raycaster with Hi-Def & Original Modes)
    static func drawMaze(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool = false
    ) {
        let bw: Int = hiDef
            ? (density == .low ? 384 : (density == .normal ? 480 : 576))
            : (density == .low ? 200 : (density == .normal ? 240 : 300))
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let halfH = bh / 2

        // Smooth camera along the autonomous maze tour
        let stepPos = (elapsed * 14.0).truncatingRemainder(dividingBy: Double(mazeTour.count))
        let idx = Int(stepPos)
        let frac = stepPos - Double(idx)
        let p0 = mazeTour[idx]
        let p1 = mazeTour[(idx + 1) % mazeTour.count]
        let camX = p0.x + (p1.x - p0.x) * frac
        let camY = p0.y + (p1.y - p0.y) * frac

        let a0 = atan2(p0.dirY, p0.dirX)
        let a1 = atan2(p1.dirY, p1.dirX)
        var dAngle = a1 - a0
        while dAngle > .pi { dAngle -= .pi * 2 }
        while dAngle < -.pi { dAngle += .pi * 2 }
        let angle = a0 + dAngle * frac

        let dirX = cos(angle), dirY = sin(angle)
        let planeX = -dirY * 0.66, planeY = dirX * 0.66

        // Textured floor (wood planks) & ceiling (coffered stone tiles) casting
        let rayDirX0 = dirX - planeX, rayDirY0 = dirY - planeY
        let rayDirX1 = dirX + planeX, rayDirY1 = dirY + planeY
        let posZ = 0.5 * Double(bh)

        for y in 0..<halfH {
            let p = max(1, halfH - y)
            let rowDist = posZ / Double(p)
            let fog = max(0.08, min(1.0, 1.15 - rowDist * 0.17))
            let stepX = rowDist * (rayDirX1 - rayDirX0) / Double(bw)
            let stepY = rowDist * (rayDirY1 - rayDirY0) / Double(bw)
            var fx = camX + rowDist * rayDirX0
            var fy = camY + rowDist * rayDirY0
            let ceilRow = y * bw
            let floorRow = (bh - 1 - y) * bw

            for x in 0..<bw {
                let tx = Int(floor(fx * 64.0)) & 63
                let ty = Int(floor(fy * 64.0)) & 63
                fx += stepX
                fy += stepY

                // Ceiling: coffered beige stone panels
                let border = (tx < 3 || tx > 60 || ty < 3 || ty > 60)
                let inner = (tx > 10 && tx < 53 && ty > 10 && ty < 53)
                let cBase = border ? 0.55 : (inner ? 0.88 : 0.74)
                let cNoise = Double(((tx ^ ty) & 7)) * 0.014
                let cf = (cBase + cNoise) * fog
                buf.pixels[ceilRow + x] = RetroPixelBuffer.tint(
                    Int(168 * cf), Int(162 * cf), Int(148 * cf), palette: palette
                )

                // Floor: warm wood planks with subtle grain & plank seams
                let plankSeam = (ty & 15) == 0 || ((tx + ((ty >> 4) * 23)) & 63) == 0
                let grain = sin(Double(tx) * 0.25 + Double(ty & 15) * 0.9) * 0.06
                let fBase = plankSeam ? 0.36 : (0.72 + grain)
                let ff = fBase * fog
                buf.pixels[floorRow + x] = RetroPixelBuffer.tint(
                    Int(156 * ff), Int(112 * ff), Int(66 * ff), palette: palette
                )
            }
        }

        // Wall DDA raycasting with running-bond 64x64 procedural red brick texture
        for col in 0..<bw {
            let cameraX = 2.0 * Double(col) / Double(bw) - 1.0
            let rayDirX = dirX + planeX * cameraX
            let rayDirY = dirY + planeY * cameraX

            var mapX = Int(floor(camX))
            var mapY = Int(floor(camY))
            let deltaDistX = abs(rayDirX) < 1e-9 ? 1e30 : abs(1.0 / rayDirX)
            let deltaDistY = abs(rayDirY) < 1e-9 ? 1e30 : abs(1.0 / rayDirY)

            var stepX = 0, stepY = 0
            var sideDistX = 0.0, sideDistY = 0.0
            if rayDirX < 0 {
                stepX = -1; sideDistX = (camX - Double(mapX)) * deltaDistX
            } else {
                stepX = 1; sideDistX = (Double(mapX) + 1.0 - camX) * deltaDistX
            }
            if rayDirY < 0 {
                stepY = -1; sideDistY = (camY - Double(mapY)) * deltaDistY
            } else {
                stepY = 1; sideDistY = (Double(mapY) + 1.0 - camY) * deltaDistY
            }

            var hit = false, side = 0, steps = 0
            while !hit && steps < 28 {
                steps += 1
                if sideDistX < sideDistY {
                    sideDistX += deltaDistX; mapX += stepX; side = 0
                } else {
                    sideDistY += deltaDistY; mapY += stepY; side = 1
                }
                if mapX < 0 || mapY < 0 || mapX >= mazeSize || mapY >= mazeSize || mazeGrid[mapY][mapX] {
                    hit = true
                }
            }

            let perpDist = max(0.08, side == 0 ? sideDistX - deltaDistX : sideDistY - deltaDistY)
            let lineH = Int(Double(bh) / perpDist)
            let drawStart = max(0, -lineH / 2 + halfH)
            let drawEnd = min(bh - 1, lineH / 2 + halfH)

            let wallX = (side == 0 ? camY + perpDist * rayDirY : camX + perpDist * rayDirX)
            let texX = Int((wallX - floor(wallX)) * 64.0) & 63
            let shade = max(0.14, min(1.0, 1.18 - perpDist * 0.14)) * (side == 1 ? 0.74 : 1.0)
            let texStep = 64.0 / Double(max(1, lineH))
            var texPos = Double(drawStart - halfH + lineH / 2) * texStep

            for y in drawStart...drawEnd {
                let ty = Int(texPos) & 63
                texPos += texStep
                let brickRow = ty >> 3
                let shiftedX = (texX + ((brickRow & 1) == 1 ? 16 : 0)) & 31
                let isMortar = (ty & 7) == 0 || shiftedX == 0
                let color: UInt32
                if isMortar {
                    let mf = 0.65 * shade
                    color = RetroPixelBuffer.tint(Int(168 * mf), Int(162 * mf), Int(154 * mf), palette: palette)
                } else {
                    let hash = ((brickRow * 37 + (shiftedX >> 4) * 19 + mapX * 7 + mapY * 13) & 15)
                    let vary = 0.84 + Double(hash) * 0.018
                    let speck = Double(((texX * 11 ^ ty * 17) & 7)) * 0.015
                    let bf = min(1.15, (vary + speck) * shade)
                    color = RetroPixelBuffer.tint(Int(182 * bf), Int(62 * bf), Int(44 * bf), palette: palette)
                }
                buf.pixels[y * bw + col] = color
            }
        }

        buf.blit(into: &context, size: size, smooth: hiDef)

        // Classic floating rotating OpenGL polyhedron ahead in the corridor
        let w = size.width, h = size.height
        let polySpin = elapsed * 14.0
        let polyR = min(w, h) * 0.068 * CGFloat(0.75 + 0.25 * sin(elapsed * 5.0))
        let px = w * 0.5 + CGFloat(sin(elapsed * 4.0)) * w * 0.04
        let py = h * 0.46 + CGFloat(cos(elapsed * 9.0)) * h * 0.03
        var diamond = Path()
        for k in 0..<6 {
            let a = polySpin + Double(k) * (.pi / 3.0)
            let pt = CGPoint(x: px + CGFloat(cos(a)) * polyR, y: py + CGFloat(sin(a)) * polyR * 0.85)
            if k == 0 { diamond.move(to: pt) } else { diamond.addLine(to: pt) }
        }
        diamond.closeSubpath()
        context.fill(diamond, with: .color(palette.accent.opacity(0.72)))
        context.stroke(diamond, with: .color(palette.primaryText), lineWidth: 2)
    }

    // MARK: - 3. 3D FlowerBox (ssflwbox.scr)
    static func drawFlowerBox(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        let w = size.width, h = size.height
        let pad = min(w, h) * 0.24
        let cx = pad + StarSimulation.triangleBounce(elapsed * 1.1) * max(1, w - pad * 2)
        let cy = pad + StarSimulation.triangleBounce(elapsed * 0.85 + 0.37) * max(1, h - pad * 2)
        let focal = min(w, h) * 1.12
        let rx = elapsed * 6.5, ry = elapsed * 8.2, rz = elapsed * 3.1
        let morph = 0.5 + 0.5 * sin(elapsed * 4.4)
        let n = density == .low ? 6 : (density == .normal ? 8 : 10)
        let shapeMode = sin(elapsed * 2.2)

        func morphPoint(u: Double, v: Double) -> Vec3 {
            // Cube coordinates mapped from (u, v) in [-1, 1] x [0..5]
            let s = u, t = v
            let base = Vec3(x: s, y: t, z: 1.0)
            let r = max(0.01, base.length)
            let spike = 1.0 + morph * (0.65 * cos(s * .pi) * cos(t * .pi) - 0.15)
            let factor = shapeMode > 0 ? (1.0 / r) * (0.78 + spike * 0.42) : (0.72 + (1.0 / r) * 0.35 + (spike - 1.0) * 0.55)
            return base * factor
        }

        let faceAxes: [(Vec3, Vec3, Vec3, Int)] = [
            (Vec3(x: 1, y: 0, z: 0), Vec3(x: 0, y: 1, z: 0), Vec3(x: 0, y: 0, z: 1), 0),
            (Vec3(x: -1, y: 0, z: 0), Vec3(x: 0, y: 1, z: 0), Vec3(x: 0, y: 0, z: -1), 1),
            (Vec3(x: 0, y: 0, z: -1), Vec3(x: 0, y: 1, z: 0), Vec3(x: 1, y: 0, z: 0), 2),
            (Vec3(x: 0, y: 0, z: 1), Vec3(x: 0, y: 1, z: 0), Vec3(x: -1, y: 0, z: 0), 3),
            (Vec3(x: 1, y: 0, z: 0), Vec3(x: 0, y: 0, z: -1), Vec3(x: 0, y: 1, z: 0), 4),
            (Vec3(x: 1, y: 0, z: 0), Vec3(x: 0, y: 0, z: 1), Vec3(x: 0, y: -1, z: 0), 5)
        ]

        var faces: [LitFace] = []
        faces.reserveCapacity(6 * n * n)

        for (axU, axV, axN, cIdx) in faceAxes {
            for i in 0..<n {
                let u0 = -1.0 + 2.0 * Double(i) / Double(n)
                let u1 = -1.0 + 2.0 * Double(i + 1) / Double(n)
                for j in 0..<n {
                    let v0 = -1.0 + 2.0 * Double(j) / Double(n)
                    let v1 = -1.0 + 2.0 * Double(j + 1) / Double(n)
                    func mapV(_ u: Double, _ v: Double) -> Vec3 {
                        let m = morphPoint(u: u, v: v)
                        return (axU * m.x + axV * m.y + axN * m.z).rotated(rx: rx, ry: ry, rz: rz)
                    }
                    let p0 = mapV(u0, v0), p1 = mapV(u1, v0), p2 = mapV(u1, v1), p3 = mapV(u0, v1)
                    let normal = (p1 - p0).cross(p3 - p0).normalized
                    if normal.z > 0.15 { continue } // backface cull
                    guard let s0 = project(p0, cx: cx, cy: cy, focal: focal, camZ: 5.2),
                          let s1 = project(p1, cx: cx, cy: cy, focal: focal, camZ: 5.2),
                          let s2 = project(p2, cx: cx, cy: cy, focal: focal, camZ: 5.2),
                          let s3 = project(p3, cx: cx, cy: cy, focal: focal, camZ: 5.2) else { continue }
                    let light = max(0.22, abs(normal.dot(keyLight)))
                    let depth = (s0.1 + s1.1 + s2.1 + s3.1) * 0.25
                    faces.append(LitFace(
                        pts: [s0.0, s1.0, s2.0, s3.0],
                        depth: depth,
                        color: palette.shaded(index: cIdx, intensity: light * 1.1),
                        strokeColor: nil
                    ))
                }
            }
        }
        faces.sort { $0.depth > $1.depth }
        for f in faces {
            var p = Path()
            p.addLines(f.pts)
            p.closeSubpath()
            context.fill(p, with: .color(f.color))
        }
    }

    // MARK: - 4. 3D Flying Objects (ss3dfo.scr)
    static func drawFlyingObjects(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 0.78
        let objCount = density == .low ? 2 : (density == .normal ? 3 : 4)
        var faces: [LitFace] = []

        // 0: Waving Flag (grid mesh)
        if objCount >= 1 {
            let off = Vec3(x: sin(elapsed * 3.1) * 2.1, y: cos(elapsed * 2.4) * 1.1, z: sin(elapsed * 2.0) * 1.2)
            let cols = 7, rows = 5
            for r in 0..<rows {
                for c in 0..<cols {
                    func fpt(_ i: Int, _ j: Int) -> Vec3 {
                        let u = (Double(i) / Double(cols) - 0.5) * 2.2
                        let v = (Double(j) / Double(rows) - 0.5) * 1.5
                        let wave = sin(u * 2.6 + elapsed * 18.0) * 0.28 + cos(v * 2.0 + elapsed * 10.0) * 0.1
                        return Vec3(x: u, y: v, z: wave).rotated(rx: 0.3 + sin(elapsed * 3.0) * 0.3, ry: elapsed * 4.5, rz: 0.2) + off
                    }
                    let p0 = fpt(c, r), p1 = fpt(c + 1, r), p2 = fpt(c + 1, r + 1), p3 = fpt(c, r + 1)
                    let norm = (p1 - p0).cross(p3 - p0).normalized
                    let light = max(0.28, abs(norm.dot(keyLight)))
                    guard let s0 = project(p0, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                          let s1 = project(p1, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                          let s2 = project(p2, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                          let s3 = project(p3, cx: cx, cy: cy, focal: focal, camZ: 6.5) else { continue }
                    let cIdx = (r < 2 ? 0 : 2) + (c < 3 ? 0 : 1)
                    faces.append(LitFace(pts: [s0.0, s1.0, s2.0, s3.0], depth: (s0.1 + s1.1 + s2.1 + s3.1) * 0.25, color: palette.shaded(index: cIdx, intensity: light * 1.15), strokeColor: nil))
                }
            }
        }

        // 1: Spinning Torus
        if objCount >= 2 {
            let off = Vec3(x: cos(elapsed * 2.6 + 1.8) * 2.4, y: sin(elapsed * 3.3 + 0.9) * 1.3, z: cos(elapsed * 1.8) * 1.5)
            let segU = 16, segV = 8
            let R = 0.78, rr = 0.26
            for i in 0..<segU {
                let u0 = Double(i) / Double(segU) * .pi * 2
                let u1 = Double(i + 1) / Double(segU) * .pi * 2
                for j in 0..<segV {
                    let v0 = Double(j) / Double(segV) * .pi * 2
                    let v1 = Double(j + 1) / Double(segV) * .pi * 2
                    func tpt(_ u: Double, _ v: Double) -> Vec3 {
                        let p = Vec3(x: (R + rr * cos(v)) * cos(u), y: (R + rr * cos(v)) * sin(u), z: rr * sin(v))
                        return p.rotated(rx: elapsed * 7.2, ry: elapsed * 5.1, rz: elapsed * 2.2) + off
                    }
                    let p0 = tpt(u0, v0), p1 = tpt(u1, v0), p2 = tpt(u1, v1), p3 = tpt(u0, v1)
                    let norm = (p1 - p0).cross(p3 - p0).normalized
                    let light = max(0.24, abs(norm.dot(keyLight)))
                    guard let s0 = project(p0, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                          let s1 = project(p1, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                          let s2 = project(p2, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                          let s3 = project(p3, cx: cx, cy: cy, focal: focal, camZ: 6.5) else { continue }
                    faces.append(LitFace(pts: [s0.0, s1.0, s2.0, s3.0], depth: (s0.1 + s1.1 + s2.1 + s3.1) * 0.25, color: palette.shaded(index: (i + j) % 2 == 0 ? 4 : 3, intensity: light * 1.1), strokeColor: nil))
                }
            }
        }

        // 2: Tumbling Octahedron
        if objCount >= 3 {
            let off = Vec3(x: sin(elapsed * 2.1 + 3.4) * 2.2, y: sin(elapsed * 2.9 + 2.5) * 1.4, z: sin(elapsed * 1.5 + 1.0) * 1.1)
            let verts = [
                Vec3(x: 0, y: 0.9, z: 0), Vec3(x: 0, y: -0.9, z: 0),
                Vec3(x: 0.72, y: 0, z: 0), Vec3(x: -0.72, y: 0, z: 0),
                Vec3(x: 0, y: 0, z: 0.72), Vec3(x: 0, y: 0, z: -0.72)
            ].map { $0.rotated(rx: elapsed * 8.4, ry: -elapsed * 6.0, rz: elapsed * 3.1) + off }
            let tris = [(0, 2, 4), (0, 4, 3), (0, 3, 5), (0, 5, 2), (1, 4, 2), (1, 3, 4), (1, 5, 3), (1, 2, 5)]
            for (tIdx, (a, b, c)) in tris.enumerated() {
                let norm = (verts[b] - verts[a]).cross(verts[c] - verts[a]).normalized
                let light = max(0.28, abs(norm.dot(keyLight)))
                guard let s0 = project(verts[a], cx: cx, cy: cy, focal: focal, camZ: 6.5),
                      let s1 = project(verts[b], cx: cx, cy: cy, focal: focal, camZ: 6.5),
                      let s2 = project(verts[c], cx: cx, cy: cy, focal: focal, camZ: 6.5) else { continue }
                faces.append(LitFace(pts: [s0.0, s1.0, s2.0], depth: (s0.1 + s1.1 + s2.1) / 3.0, color: palette.shaded(index: tIdx % 6, intensity: light * 1.12), strokeColor: palette.primaryText.opacity(0.25)))
            }
        }

        // 3: Twisted Ribbon
        if objCount >= 4 {
            let off = Vec3(x: cos(elapsed * 2.0 + 4.2) * 2.5, y: -cos(elapsed * 2.2) * 1.4, z: cos(elapsed * 2.7) * 1.2)
            let steps = 16
            for i in 0..<steps {
                let t0 = (Double(i) / Double(steps) - 0.5) * 2.8
                let t1 = (Double(i + 1) / Double(steps) - 0.5) * 2.8
                func rpt(_ t: Double, _ side: Double) -> Vec3 {
                    let a = t * 2.2 + elapsed * 10.0
                    return Vec3(x: t * 0.72, y: sin(a) * 0.36 + side * 0.28 * cos(a), z: cos(a) * 0.36 + side * 0.28 * sin(a))
                        .rotated(rx: elapsed * 3.8, ry: elapsed * 5.2, rz: 0.4) + off
                }
                let p0 = rpt(t0, -1), p1 = rpt(t1, -1), p2 = rpt(t1, 1), p3 = rpt(t0, 1)
                let norm = (p1 - p0).cross(p3 - p0).normalized
                let light = max(0.25, abs(norm.dot(keyLight)))
                guard let s0 = project(p0, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                      let s1 = project(p1, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                      let s2 = project(p2, cx: cx, cy: cy, focal: focal, camZ: 6.5),
                      let s3 = project(p3, cx: cx, cy: cy, focal: focal, camZ: 6.5) else { continue }
                faces.append(LitFace(pts: [s0.0, s1.0, s2.0, s3.0], depth: (s0.1 + s1.1 + s2.1 + s3.1) * 0.25, color: palette.shaded(index: i % 2 == 0 ? 0 : 2, intensity: light * 1.15), strokeColor: nil))
            }
        }

        faces.sort { $0.depth > $1.depth }
        for f in faces {
            var p = Path()
            p.addLines(f.pts)
            p.closeSubpath()
            context.fill(p, with: .color(f.color))
            if let stroke = f.strokeColor {
                context.stroke(p, with: .color(stroke), lineWidth: 1)
            }
        }
    }

    // MARK: - 5. 3D Text (sstext3d.scr)
    static func drawText3D(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        text: String,
        palette: DisplayPalette
    ) {
        let label = text.uppercased()
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 1.08
        let ry = sin(elapsed * 5.2) * 0.56
        let rx = sin(elapsed * 3.8) * 0.26
        let rz = cos(elapsed * 2.9) * 0.08

        let charW = 6.0
        let totalCols = Double(max(1, label.count)) * charW - 1.0
        let unit = 6.2 / max(totalCols, 18.0)
        let depthHalf = unit * 1.15

        var faces: [LitFace] = []
        let half = unit * 0.48

        for (cIdx, ch) in label.enumerated() {
            guard let rows = RetroFont5x7.glyphs[ch] else { continue }
            for (rIdx, bits) in rows.enumerated() {
                for bit in 0..<5 where ((bits >> (4 - bit)) & 1) == 1 {
                    let gx = (Double(cIdx) * charW + Double(bit) - totalCols * 0.5) * unit
                    let gy = (Double(rIdx) - 3.0) * unit
                    let box = [
                        Vec3(x: gx - half, y: gy - half, z: -depthHalf),
                        Vec3(x: gx + half, y: gy - half, z: -depthHalf),
                        Vec3(x: gx + half, y: gy + half, z: -depthHalf),
                        Vec3(x: gx - half, y: gy + half, z: -depthHalf),
                        Vec3(x: gx - half, y: gy - half, z: depthHalf),
                        Vec3(x: gx + half, y: gy - half, z: depthHalf),
                        Vec3(x: gx + half, y: gy + half, z: depthHalf),
                        Vec3(x: gx - half, y: gy + half, z: depthHalf)
                    ].map { $0.rotated(rx: rx, ry: ry, rz: rz) }

                    let quads: [(Int, Int, Int, Int, Int)] = [
                        (0, 1, 2, 3, 0), // front
                        (5, 4, 7, 6, 0), // back
                        (4, 0, 3, 7, 1), // left
                        (1, 5, 6, 2, 1), // right
                        (4, 5, 1, 0, 2), // top
                        (3, 2, 6, 7, 2)  // bottom
                    ]
                    for (a, b, c, d, kind) in quads {
                        let norm = (box[b] - box[a]).cross(box[d] - box[a]).normalized
                        if norm.z > 0.12 { continue }
                        guard let s0 = project(box[a], cx: cx, cy: cy, focal: focal, camZ: 7.4),
                              let s1 = project(box[b], cx: cx, cy: cy, focal: focal, camZ: 7.4),
                              let s2 = project(box[c], cx: cx, cy: cy, focal: focal, camZ: 7.4),
                              let s3 = project(box[d], cx: cx, cy: cy, focal: focal, camZ: 7.4) else { continue }
                        let light = max(0.24, abs(norm.dot(keyLight)))
                        let colIdx = kind == 0 ? (cIdx % 6) : 3
                        let boost = kind == 0 ? 1.15 : 0.72
                        faces.append(LitFace(pts: [s0.0, s1.0, s2.0, s3.0], depth: (s0.1 + s1.1 + s2.1 + s3.1) * 0.25, color: palette.shaded(index: colIdx, intensity: light * boost), strokeColor: nil))
                    }
                }
            }
        }
        faces.sort { $0.depth > $1.depth }
        for f in faces {
            var p = Path()
            p.addLines(f.pts)
            p.closeSubpath()
            context.fill(p, with: .color(f.color))
        }
    }
}
