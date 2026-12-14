//
//  SoundManager.swift
//  IOE
//
//  Created by Hoang Minh Tien on 22/2/25.
//

import Foundation
import AVKit

@MainActor
class SoundManager{
    static let instance = SoundManager()
    var player: AVAudioPlayer?
    
    enum SoundOption: String{
        case clickSound
        case correctSound
        case wrongSound
        case Musicgame1
        case FinishLesson
        case topicSelected
        case bubbleSound
        case waterDrop
        case endSound
        case submitSound
    }
    func playSound(sound: SoundOption){
        guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: ".mp3") else {return}
        do{
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
        }catch{
            print("Error: \(error.localizedDescription)")
        }
        
    }
    
    /// A coin dropped on a hard floor: a few metallic "tings" that bounce faster and quieter.
    /// Synthesised once (no audio asset needed) and cached as an in-memory WAV file.
    func playCoinDrop() {
        do {
            player = try AVAudioPlayer(data: Self.coinDropWAV)
            player?.play()
        } catch {
            print("Error: \(error.localizedDescription)")
        }
    }

    private static let coinDropWAV: Data = {
        let sampleRate = 44_100.0
        let duration = 0.75
        var samples = [Float](repeating: 0, count: Int(sampleRate * duration))

        // (start time in s, loudness) of each hit, spacing shrinks like a real bouncing coin.
        let hits: [(time: Double, gain: Float)] = [
            (0.00, 1.00), (0.15, 0.62), (0.27, 0.40), (0.36, 0.26), (0.43, 0.17), (0.48, 0.11)
        ]
        // Inharmonic partials (Hz, relative level) give the metallic ring of a coin.
        let partials: [(freq: Double, level: Float)] = [
            (2_637, 1.0), (3_520, 0.7), (4_950, 0.5), (6_700, 0.3)
        ]
        var noiseSeed: UInt32 = 12_345

        for hit in hits {
            let start = Int(hit.time * sampleRate)
            for n in 0..<Int(0.30 * sampleRate) where start + n < samples.count {
                let t = Double(n) / sampleRate
                let decay = Float(exp(-t / 0.055))
                var value: Float = 0
                for partial in partials {
                    value += partial.level * Float(sin(2 * .pi * partial.freq * t)) * decay
                }
                // Tiny noise burst for the "tick" of the impact.
                noiseSeed = noiseSeed &* 1_664_525 &+ 1_013_904_223
                let noise = Float(noiseSeed >> 16) / 32_768 - 1
                value += noise * Float(exp(-t / 0.004)) * 1.5
                samples[start + n] += value * hit.gain
            }
        }

        let peak = max(samples.map { abs($0) }.max() ?? 1, 0.0001)
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let byteCount = UInt32(samples.count * 2)
        data.append(contentsOf: Array("RIFF".utf8)); append(36 + byteCount)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8)); append(UInt32(16))
        append(UInt16(1)); append(UInt16(1))              // PCM, mono
        append(UInt32(sampleRate)); append(UInt32(sampleRate) * 2)
        append(UInt16(2)); append(UInt16(16))             // block align, bits
        data.append(contentsOf: Array("data".utf8)); append(byteCount)
        for sample in samples {
            append(Int16(max(-1, min(1, sample / peak * 0.85)) * Float(Int16.max)))
        }
        return data
    }()

    func pauseSound() {
        player?.pause()
    }
}
