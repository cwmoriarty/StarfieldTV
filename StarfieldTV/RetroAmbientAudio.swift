import AVFoundation
import Foundation

/// Opt-in procedural stereo ambient & event-synced vintage SFX synthesizer powered by AVAudioEngine.
/// Muted by default; starts only when explicitly enabled and stops immediately on pause/background/sleep.
final class RetroAmbientAudio: @unchecked Sendable {
    static let shared = RetroAmbientAudio()

    enum Profile: Int {
        case aquarium = 0
        case ocean = 1
        case rain = 2
        case cosmos = 3
        case crt = 4
        case mystery = 5
        case toasters = 6
        case baddog = 7

        static func forMode(_ mode: ScreensaverMode) -> Profile {
            switch mode {
            case .fishTank, .adAquarium, .plus95Underwater, .sgiAtlantis:
                return .aquarium
            case .sierraCastaway, .osxBeach:
                return .ocean
            case .plus95Mystery:
                return .mystery
            case .adToasters:
                return .toasters
            case .adBadDog:
                return .baddog
            case .rain, .adHardRain, .raindropsGlass, .lightning:
                return .rain
            case .starfield, .warpDrive, .osxCosmos, .plus95Space, .osxFlurry,
                 .osxSpectrum, .osxArabesque, .demoElevated, .x11GLPlanet:
                return .cosmos
            default:
                return .crt
            }
        }
    }

    private let lock = NSLock()
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var isRunning = false

    // DSP state (accessed on audio render thread)
    private var targetProfileRaw: Int32 = Int32(Profile.crt.rawValue)
    private var targetGain: Float = 0.0
    private var currentGain: Float = 0.0
    private var phase1: Double = 0
    private var phase2: Double = 0
    private var phase3: Double = 0
    private var lfoPhase: Double = 0
    private var noiseState: UInt32 = 0x1995_0824
    private var lpL: Float = 0
    private var lpR: Float = 0
    private var lp2L: Float = 0
    private var lp2R: Float = 0
    private var sfxEnv: Float = 0
    private var sfxFreq: Double = 420
    private var sfxPhase: Double = 0
    private var sfxKind: Int = 0
    private var sfxCountdown: Int = 18_000
    private var thunderEnv: Float = 0

    private init() {}

    func update(enabled: Bool, mode: ScreensaverMode, active: Bool) {
        lock.lock()
        defer { lock.unlock() }

        let profile = Profile.forMode(mode)
        targetProfileRaw = Int32(profile.rawValue)

        if enabled && active {
            targetGain = 0.22
            if !isRunning {
                startLocked()
            }
        } else {
            targetGain = 0.0
            if isRunning {
                stopLocked()
            }
        }
    }

    func stop() {
        lock.lock()
        defer { lock.unlock() }
        targetGain = 0.0
        if isRunning {
            stopLocked()
        }
    }

    private func startLocked() {
        #if os(iOS) || os(tvOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            return
        }
        #endif

        let eng = AVAudioEngine()
        let outFormat = eng.outputNode.inputFormat(forBus: 0)
        let sr = outFormat.sampleRate > 0 ? outFormat.sampleRate : 44_100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) else { return }

        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let leftBuf = abl[0].mData?.assumingMemoryBound(to: Float.self)
            let rightBuf = abl.count > 1 ? abl[1].mData?.assumingMemoryBound(to: Float.self) : nil
            let prof = Profile(rawValue: Int(self.targetProfileRaw)) ?? .crt
            let invSR = 1.0 / sr
            let twoPi = Double.pi * 2.0

            for i in 0..<Int(frameCount) {
                self.currentGain += (self.targetGain - self.currentGain) * 0.0008
                self.noiseState = self.noiseState &* 1_664_525 &+ 1_013_904_223
                let w1 = (Float(Int32(bitPattern: self.noiseState)) / 2_147_483_648.0)
                self.noiseState = self.noiseState &* 1_664_525 &+ 1_013_904_223
                let w2 = (Float(Int32(bitPattern: self.noiseState)) / 2_147_483_648.0)

                var outL: Float = 0
                var outR: Float = 0

                switch prof {
                case .aquarium:
                    self.lpL += (w1 - self.lpL) * 0.035
                    self.lpR += (w2 - self.lpR) * 0.035
                    self.lp2L += (self.lpL - self.lp2L) * 0.04
                    self.lp2R += (self.lpR - self.lp2R) * 0.04
                    self.sfxCountdown -= 1
                    if self.sfxCountdown <= 0 {
                        self.sfxEnv = 0.28
                        self.sfxFreq = 320.0 + Double(self.noiseState & 511) * 0.9
                        self.sfxCountdown = Int(sr * (0.22 + Double(self.noiseState % 1000) / 1400.0))
                    }
                    var bub: Float = 0
                    if self.sfxEnv > 0.001 {
                        self.sfxPhase += twoPi * self.sfxFreq * invSR
                        self.sfxFreq *= 1.00022
                        bub = Float(sin(self.sfxPhase)) * self.sfxEnv
                        self.sfxEnv *= 0.9986
                    }
                    outL = self.lp2L * 0.85 + bub * 0.45
                    outR = self.lp2R * 0.85 + bub * 0.35

                case .ocean:
                    self.lfoPhase += twoPi * 0.14 * invSR
                    let swell = Float(0.32 + 0.68 * pow(0.5 + 0.5 * sin(self.lfoPhase), 1.8))
                    let cutoff: Float = 0.02 + swell * 0.06
                    self.lpL += (w1 - self.lpL) * cutoff
                    self.lpR += (w2 - self.lpR) * cutoff
                    self.lp2L += (self.lpL - self.lp2L) * 0.05
                    self.lp2R += (self.lpR - self.lp2R) * 0.05
                    // Periodic distant seagull call
                    self.sfxCountdown -= 1
                    if self.sfxCountdown <= 0 {
                        self.sfxEnv = 0.16
                        self.sfxFreq = 1640.0 + Double(self.noiseState & 255)
                        self.sfxCountdown = Int(sr * (4.2 + Double(self.noiseState % 1000) / 240.0))
                    }
                    var gull: Float = 0
                    if self.sfxEnv > 0.001 {
                        self.sfxPhase += twoPi * self.sfxFreq * invSR
                        self.sfxFreq *= 0.99992
                        gull = Float(sin(self.sfxPhase)) * self.sfxEnv
                        self.sfxEnv *= 0.99968
                    }
                    outL = self.lp2L * swell * 1.35 + gull * 0.25
                    outR = self.lp2R * swell * 1.35 + gull * 0.18

                case .mystery:
                    // Eerie wind + periodic rolling thunderclap & two-tone owl hoot
                    self.lfoPhase += twoPi * 0.18 * invSR
                    let wind = Float(0.45 + 0.55 * sin(self.lfoPhase))
                    self.lpL += (w1 - self.lpL) * (0.025 + wind * 0.03)
                    self.lpR += (w2 - self.lpR) * (0.025 + wind * 0.03)
                    self.sfxCountdown -= 1
                    if self.sfxCountdown <= 0 {
                        if (self.noiseState & 1) == 0 {
                            self.thunderEnv = 0.95
                        } else {
                            self.sfxEnv = 0.24
                            self.sfxFreq = 420.0
                        }
                        self.sfxCountdown = Int(sr * (4.5 + Double(self.noiseState % 1000) / 220.0))
                    }
                    var owl: Float = 0
                    if self.sfxEnv > 0.001 {
                        self.sfxPhase += twoPi * self.sfxFreq * invSR
                        self.sfxFreq = max(330.0, self.sfxFreq * 0.99997)
                        owl = Float(sin(self.sfxPhase)) * self.sfxEnv
                        self.sfxEnv *= 0.99975
                    }
                    var thunder: Float = 0
                    if self.thunderEnv > 0.001 {
                        self.lp2L += (w1 - self.lp2L) * 0.014
                        thunder = self.lp2L * self.thunderEnv * 2.2
                        self.thunderEnv *= 0.99993
                    }
                    outL = self.lpL * 0.55 + owl * 0.35 + thunder
                    outR = self.lpR * 0.55 + owl * 0.28 + thunder * 0.92

                case .toasters:
                    // Quiet cabinet hum + soft rhythmic feathered wing flutter & occasional chrome pop ding
                    self.phase1 += twoPi * 60.0 * invSR
                    self.sfxCountdown -= 1
                    if self.sfxCountdown <= 0 {
                        self.sfxKind = (self.noiseState % 5 == 0) ? 1 : 0
                        self.sfxEnv = self.sfxKind == 1 ? 0.18 : 0.22
                        self.sfxFreq = 1760.0
                        self.sfxCountdown = Int(sr * (0.95 + Double(self.noiseState % 1000) / 800.0))
                    }
                    var ev: Float = 0
                    if self.sfxEnv > 0.001 {
                        if self.sfxKind == 1 {
                            self.sfxPhase += twoPi * self.sfxFreq * invSR
                            ev = Float(sin(self.sfxPhase)) * self.sfxEnv
                            self.sfxEnv *= 0.99975
                        } else {
                            self.lpL += (w1 - self.lpL) * 0.09
                            ev = self.lpL * self.sfxEnv * 1.1
                            self.sfxEnv *= 0.9991
                        }
                    }
                    let hum = Float(sin(self.phase1)) * 0.04
                    outL = hum + ev
                    outR = hum + ev * 0.90

                case .baddog:
                    // Playful synthesized retro dog bark
                    self.phase1 += twoPi * 60.0 * invSR
                    self.sfxCountdown -= 1
                    if self.sfxCountdown <= 0 {
                        self.sfxEnv = 0.24
                        self.sfxFreq = 360.0
                        self.sfxCountdown = Int(sr * (3.6 + Double(self.noiseState % 1000) / 300.0))
                    }
                    var bark: Float = 0
                    if self.sfxEnv > 0.001 {
                        self.sfxPhase += twoPi * self.sfxFreq * invSR
                        self.sfxFreq = max(140.0, self.sfxFreq * 0.99972)
                        let tri = Float(sin(self.sfxPhase) + 0.35 * sin(self.sfxPhase * 2.0))
                        bark = tri * self.sfxEnv * 0.45
                        self.sfxEnv *= 0.99935
                    }
                    outL = Float(sin(self.phase1)) * 0.03 + bark
                    outR = Float(sin(self.phase1)) * 0.03 + bark * 0.92

                case .rain:
                    self.lfoPhase += twoPi * 0.09 * invSR
                    let gust = Float(0.75 + 0.25 * sin(self.lfoPhase))
                    self.lpL += (w1 - self.lpL) * 0.14
                    self.lpR += (w2 - self.lpR) * 0.14
                    outL = self.lpL * 0.42 * gust
                    outR = self.lpR * 0.42 * gust

                case .cosmos:
                    self.lfoPhase += twoPi * 0.11 * invSR
                    let breath = Float(0.55 + 0.45 * sin(self.lfoPhase))
                    self.phase1 += twoPi * 110.0 * invSR
                    self.phase2 += twoPi * 164.81 * invSR
                    self.phase3 += twoPi * 220.0 * invSR
                    let s1 = Float(sin(self.phase1)) * 0.24
                    let s2 = Float(sin(self.phase2)) * 0.16 * breath
                    let s3 = Float(sin(self.phase3 + 0.4)) * 0.10
                    outL = s1 + s2 + s3
                    outR = s1 + s2 * 0.92 - s3 * 0.85

                case .crt:
                    self.phase1 += twoPi * 60.0 * invSR
                    self.phase2 += twoPi * 120.0 * invSR
                    self.lpL += (w1 - self.lpL) * 0.025
                    self.lpR += (w2 - self.lpR) * 0.025
                    let hum = Float(sin(self.phase1)) * 0.06 + Float(sin(self.phase2)) * 0.03
                    outL = hum + self.lpL * 0.18
                    outR = hum + self.lpR * 0.18
                }

                let g = self.currentGain
                leftBuf?[i] = max(-0.8, min(0.8, outL * g))
                rightBuf?[i] = max(-0.8, min(0.8, outR * g))
            }
            return noErr
        }

        eng.attach(node)
        eng.connect(node, to: eng.mainMixerNode, format: format)
        do {
            try eng.start()
            engine = eng
            sourceNode = node
            isRunning = true
        } catch {
            engine = nil
            sourceNode = nil
            isRunning = false
        }
    }

    private func stopLocked() {
        engine?.stop()
        if let node = sourceNode {
            engine?.detach(node)
        }
        sourceNode = nil
        engine = nil
        isRunning = false
        currentGain = 0
    }
}
