import AVFoundation
import Foundation

/// Opt-in procedural stereo ambient soundscape synthesizer powered by AVAudioEngine.
/// Muted by default; starts only when explicitly enabled by the user and stops immediately on pause/background/sleep.
final class RetroAmbientAudio: @unchecked Sendable {
    static let shared = RetroAmbientAudio()

    enum Profile: Int {
        case aquarium = 0
        case ocean = 1
        case rain = 2
        case cosmos = 3
        case crt = 4

        static func forMode(_ mode: ScreensaverMode) -> Profile {
            switch mode {
            case .fishTank, .adAquarium, .plus95Underwater, .sgiAtlantis:
                return .aquarium
            case .sierraCastaway, .osxBeach:
                return .ocean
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

    // DSP state (accessed on audio render thread; atomic profile target read)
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
    private var bubbleEnv: Float = 0
    private var bubbleFreq: Double = 420
    private var bubblePhase: Double = 0
    private var bubbleCountdown: Int = 18_000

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
                // Fast deterministic white noise
                self.noiseState = self.noiseState &* 1_664_525 &+ 1_013_904_223
                let w1 = (Float(Int32(bitPattern: self.noiseState)) / 2_147_483_648.0)
                self.noiseState = self.noiseState &* 1_664_525 &+ 1_013_904_223
                let w2 = (Float(Int32(bitPattern: self.noiseState)) / 2_147_483_648.0)

                var outL: Float = 0
                var outR: Float = 0

                switch prof {
                case .aquarium:
                    // Gentle low-passed aquarium filter rumble + soft upward-chirping bubbles
                    self.lpL += (w1 - self.lpL) * 0.035
                    self.lpR += (w2 - self.lpR) * 0.035
                    self.lp2L += (self.lpL - self.lp2L) * 0.04
                    self.lp2R += (self.lpR - self.lp2R) * 0.04
                    self.bubbleCountdown -= 1
                    if self.bubbleCountdown <= 0 {
                        self.bubbleEnv = 0.28
                        self.bubbleFreq = 320.0 + Double(self.noiseState & 511) * 0.9
                        self.bubbleCountdown = Int(sr * (0.22 + Double(self.noiseState % 1000) / 1400.0))
                    }
                    var bub: Float = 0
                    if self.bubbleEnv > 0.001 {
                        self.bubblePhase += twoPi * self.bubbleFreq * invSR
                        self.bubbleFreq *= 1.00022
                        bub = Float(sin(self.bubblePhase)) * self.bubbleEnv
                        self.bubbleEnv *= 0.9986
                    }
                    outL = self.lp2L * 0.85 + bub * 0.45
                    outR = self.lp2R * 0.85 + bub * 0.35

                case .ocean:
                    // Rhythmic rolling ocean surf swells (~7 second swell period)
                    self.lfoPhase += twoPi * 0.14 * invSR
                    let swell = Float(0.32 + 0.68 * pow(0.5 + 0.5 * sin(self.lfoPhase), 1.8))
                    let cutoff: Float = 0.02 + swell * 0.06
                    self.lpL += (w1 - self.lpL) * cutoff
                    self.lpR += (w2 - self.lpR) * cutoff
                    self.lp2L += (self.lpL - self.lp2L) * 0.05
                    self.lp2R += (self.lpR - self.lp2R) * 0.05
                    outL = self.lp2L * swell * 1.4
                    outR = self.lp2R * swell * 1.4

                case .rain:
                    // Soft rain shower texture + subtle low rumble
                    self.lfoPhase += twoPi * 0.09 * invSR
                    let gust = Float(0.75 + 0.25 * sin(self.lfoPhase))
                    self.lpL += (w1 - self.lpL) * 0.14
                    self.lpR += (w2 - self.lpR) * 0.14
                    outL = self.lpL * 0.42 * gust
                    outR = self.lpR * 0.42 * gust

                case .cosmos:
                    // Warm breathing cosmic fifth chord (110Hz + 165Hz + 220Hz soft sines)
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
                    // Whisper-quiet 60Hz/120Hz analog CRT cabinet hum + faint room noise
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
