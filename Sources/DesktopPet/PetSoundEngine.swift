import AVFoundation
import Foundation

@MainActor
@Observable
final class PetSoundEngine {
    static let shared = PetSoundEngine()

    var isMuted: Bool = false

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private let format: AVAudioFormat
    private var isStarted = false

    private init() {
        self.format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    func playSound(for species: PetSpecies) {
        guard !isMuted else { return }
        ensureStarted()

        let buffer: AVAudioPCMBuffer
        switch species {
        case .cat:
            buffer = synthesizeCatMeow()
        case .shiba:
            buffer = synthesizeDogBark()
        case .bunny:
            buffer = synthesizeBunnySqueak()
        case .fox:
            buffer = synthesizeFoxYip()
        case .penguin:
            buffer = synthesizePenguinNoot()
        case .frog:
            buffer = synthesizeFrogRibbit()
        }

        player.scheduleBuffer(buffer, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    private func ensureStarted() {
        guard !isStarted else {
            if !engine.isRunning {
                try? engine.start()
            }
            return
        }
        do {
            try engine.start()
            isStarted = true
        } catch {
            // Audio device unavailable; fail silently
        }
    }

    // MARK: - Vocal-Tract Formant Synthesizers

    private func synthesizeCatMeow() -> AVAudioPCMBuffer {
        // Real cat meow: closed "m" -> open "e/a" -> rounded "ow"
        renderVocal(duration: 0.40) { t, _ in
            let pitch: Double
            let f1: Double
            let f2: Double
            if t < 0.28 {
                let u = smoothstep(t / 0.28)
                pitch = 350 + (620 - 350) * u
                f1 = 320 + (780 - 320) * u
                f2 = 1350 + (2050 - 1350) * u
            } else {
                let u = pow((t - 0.28) / 0.72, 1.1)
                pitch = 620 + (370 - 620) * u
                f1 = 780 + (440 - 780) * u
                f2 = 2050 + (1020 - 2050) * u
            }
            let vibrato = sin(t * .pi * 2 * 5.8) * 9.0
            let env = min(t / 0.12, 1.0) * min((1.0 - t) / 0.28, 1.0)
            return VocalParams(pitch: pitch + vibrato, f1: f1, q1: 4.5, f2: f2, q2: 6.0, breath: 0.08, gain: env * 0.65)
        }
    }

    private func synthesizeDogBark() -> AVAudioPCMBuffer {
        // Two chesty, throaty "woof-woof!" barks
        let seg1 = 0.14
        let gap = 0.065
        let seg2 = 0.15
        return renderVocal(duration: seg1 + gap + seg2) { _, elapsed in
            let u: Double
            let second: Bool
            if elapsed < seg1 {
                u = elapsed / seg1
                second = false
            } else if elapsed < seg1 + gap {
                return VocalParams(pitch: 150, f1: 350, q1: 3.0, f2: 800, q2: 4.0, breath: 0, gain: 0)
            } else {
                u = (elapsed - seg1 - gap) / seg2
                second = true
            }

            let pStart = second ? 220.0 : 195.0
            let pEnd = second ? 105.0 : 95.0
            let pitch = pStart + (pEnd - pStart) * pow(u, 0.55)
            let f1 = 460 - 190 * u
            let f2 = 1020 - 340 * u
            let env = min(u / 0.07, 1.0) * pow(max(0, 1.0 - u), 1.35)
            let breath = max(0, 1.0 - u * 2.5) * 0.35
            return VocalParams(pitch: pitch, f1: f1, q1: 3.2, f2: f2, q2: 4.5, breath: breath, gain: env * 0.85)
        }
    }

    private func synthesizeBunnySqueak() -> AVAudioPCMBuffer {
        let seg1 = 0.09
        let gap = 0.055
        let seg2 = 0.10
        return renderVocal(duration: seg1 + gap + seg2) { _, elapsed in
            let u: Double
            let boost: Double
            if elapsed < seg1 {
                u = elapsed / seg1
                boost = 0
            } else if elapsed < seg1 + gap {
                return VocalParams(pitch: 800, f1: 1100, q1: 4.0, f2: 2200, q2: 5.0, breath: 0, gain: 0)
            } else {
                u = (elapsed - seg1 - gap) / seg2
                boost = 80
            }

            let pitch = 840 + boost + sin(u * .pi) * 260
            let env = sin(u * .pi)
            return VocalParams(pitch: pitch, f1: 1150, q1: 4.2, f2: 2350, q2: 5.5, breath: 0.16, gain: env * 0.42)
        }
    }

    private func synthesizeFoxYip() -> AVAudioPCMBuffer {
        let seg1 = 0.15
        let gap = 0.05
        let seg2 = 0.14
        return renderVocal(duration: seg1 + gap + seg2) { _, elapsed in
            let u: Double
            let peak: Double
            if elapsed < seg1 {
                u = elapsed / seg1
                peak = 940
            } else if elapsed < seg1 + gap {
                return VocalParams(pitch: 500, f1: 750, q1: 4.0, f2: 1800, q2: 5.0, breath: 0, gain: 0)
            } else {
                u = (elapsed - seg1 - gap) / seg2
                peak = 1040
            }

            let pitch = 470 + (peak - 470) * sin(u * .pi * 0.88)
            let f1 = 620 + 280 * sin(u * .pi)
            let f2 = 1650 + 450 * sin(u * .pi)
            let env = min(u / 0.09, 1.0) * min((1.0 - u) / 0.28, 1.0)
            return VocalParams(pitch: pitch, f1: f1, q1: 4.5, f2: f2, q2: 6.0, breath: 0.14, gain: env * 0.58)
        }
    }

    private func synthesizePenguinNoot() -> AVAudioPCMBuffer {
        let seg1 = 0.12
        let gap = 0.065
        let seg2 = 0.15
        return renderVocal(duration: seg1 + gap + seg2) { _, elapsed in
            let u: Double
            let base: Double
            if elapsed < seg1 {
                u = elapsed / seg1
                base = 310
            } else if elapsed < seg1 + gap {
                return VocalParams(pitch: 320, f1: 580, q1: 5.0, f2: 1450, q2: 6.0, breath: 0, gain: 0)
            } else {
                u = (elapsed - seg1 - gap) / seg2
                base = 345
            }

            let pitch = base + 85 * smoothstep(min(u * 2.1, 1.0)) - 20 * max(0, u - 0.65)
            let env = min(u / 0.10, 1.0) * min((1.0 - u) / 0.22, 1.0)
            return VocalParams(pitch: pitch, f1: 580, q1: 6.5, f2: 1480, q2: 7.5, breath: 0.06, gain: env * 0.62)
        }
    }

    private func synthesizeFrogRibbit() -> AVAudioPCMBuffer {
        // Low-frequency glottal pops through a hollow throat resonator
        let seg1 = 0.115
        let gap = 0.055
        let seg2 = 0.145
        return renderVocal(duration: seg1 + gap + seg2) { _, elapsed in
            let u: Double
            let pStart: Double
            let pEnd: Double
            let f1: Double
            if elapsed < seg1 {
                u = elapsed / seg1
                pStart = 72
                pEnd = 115
                f1 = 340 + 140 * u
            } else if elapsed < seg1 + gap {
                return VocalParams(pitch: 90, f1: 380, q1: 5.0, f2: 950, q2: 5.0, breath: 0, gain: 0)
            } else {
                u = (elapsed - seg1 - gap) / seg2
                pStart = 95
                pEnd = 175
                f1 = 420 + 220 * u
            }

            let pitch = pStart + (pEnd - pStart) * smoothstep(u)
            let env = min(u / 0.08, 1.0) * min((1.0 - u) / 0.24, 1.0)
            return VocalParams(pitch: pitch, f1: f1, q1: 7.0, f2: f1 * 2.4, q2: 5.5, breath: 0.05, gain: env * 0.90)
        }
    }

    // MARK: - Glottal + Dual-Formant Engine

    private struct VocalParams {
        let pitch: Double
        let f1: Double
        let q1: Double
        let f2: Double
        let q2: Double
        let breath: Double
        let gain: Double
    }

    private struct BiquadBandpass {
        var b0 = 0.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0
        var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0

        mutating func update(freq: Double, q: Double, sampleRate: Double) {
            let f = min(max(freq, 40.0), sampleRate * 0.42)
            let w0 = 2.0 * .pi * f / sampleRate
            let alpha = sin(w0) / (2.0 * max(q, 0.5))
            let a0 = 1.0 + alpha
            b0 = (sin(w0) / 2.0) / a0
            b1 = 0.0
            b2 = -(sin(w0) / 2.0) / a0
            a1 = (-2.0 * cos(w0)) / a0
            a2 = (1.0 - alpha) / a0
        }

        mutating func process(_ x: Double) -> Double {
            let y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2 = x1
            x1 = x
            y2 = y1
            y1 = y
            return y
        }
    }

    private func renderVocal(
        duration: Double,
        paramsAt: (_ progress: Double, _ elapsed: Double) -> VocalParams
    ) -> AVAudioPCMBuffer {
        let frames = max(Int(duration * sampleRate), 1)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames))!
        buffer.frameLength = AVAudioFrameCount(frames)
        guard let channel = buffer.floatChannelData?[0] else { return buffer }

        var phase = 0.0
        var bp1 = BiquadBandpass()
        var bp2 = BiquadBandpass()
        var lpPrev = 0.0

        for i in 0..<frames {
            let progress = Double(i) / Double(max(frames - 1, 1))
            let elapsed = Double(i) / sampleRate
            let p = paramsAt(progress, elapsed)

            if i % 8 == 0 {
                bp1.update(freq: p.f1, q: p.q1, sampleRate: sampleRate)
                bp2.update(freq: p.f2, q: p.q2, sampleRate: sampleRate)
            }

            // Organic pitch micro-jitter (1%)
            let jitter = 1.0 + Double.random(in: -0.008...0.008)
            phase += (p.pitch * jitter) / sampleRate
            if phase >= 1.0 { phase -= floor(phase) }

            // Rosenberg-style glottal pulse (smooth opening, crisp closure)
            let glottal: Double
            if phase < 0.42 {
                let u = phase / 0.42
                glottal = 0.5 * (1.0 - cos(.pi * u))
            } else if phase < 0.62 {
                let u = (phase - 0.42) / 0.20
                glottal = cos(.pi * 0.5 * u)
            } else {
                glottal = 0.0
            }

            // Center around 0 + add aspiration breath noise
            let excitation = (glottal - 0.30) + Double.random(in: -1...1) * p.breath

            // Parallel vocal-tract formants + gentle chest fundamental
            let formants = bp1.process(excitation) * 1.45 + bp2.process(excitation) * 0.85 + excitation * 0.18

            // Gentle one-pole low-pass warmth
            lpPrev += (formants - lpPrev) * 0.45
            let out = Float(lpPrev * p.gain * 0.55)
            channel[i] = max(-0.95, min(0.95, out))
        }

        return buffer
    }

    private func smoothstep(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return x * x * (3 - 2 * x)
    }
}
