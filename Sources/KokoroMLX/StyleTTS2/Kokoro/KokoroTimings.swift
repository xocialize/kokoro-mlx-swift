// KokoroTimings.swift — word and phoneme timings from Kokoro's own duration predictor (AB-A-0288).
// Word times port upstream mlx-audio kokoro `KokoroPipeline.join_timestamps` (pipeline.py; MIT, Prince Canuma; from
// hexgrad/kokoro): half-frame accounting over `pred_dur`, the space between two words split between them, the leading
// <bos> duration minus 3 frames as the origin, 1 frame = 600 samples at 24 kHz = 25 ms. One deliberate difference: a
// token advances by the input ids it actually produced (its phonemes and its whitespace through the vocab), where
// upstream counts characters and treats a phoneme-less token as one space; the two agree whenever every token has
// phonemes in the vocab. Phoneme times are the predictor's frames per input id, on the same origin.
import Foundation

/// One misaki token the timings are joined over: its text, its phonemes (nil or empty = none) and trailing whitespace.
public struct KokoroToken: Sendable, Equatable {
    public let text: String
    public let phonemes: String?
    public let whitespace: String
    public init(text: String, phonemes: String?, whitespace: String) {
        self.text = text; self.phonemes = phonemes; self.whitespace = whitespace
    }
}

/// A word and when it is spoken, in seconds from the first sample.
public struct KokoroWordTiming: Sendable, Equatable, Codable {
    public let text: String
    public let start: Double
    public let duration: Double
}

/// One phoneme (a misaki symbol: one Kokoro input id) and when it is spoken; `wordIndex` indexes the words.
public struct KokoroPhonemeTiming: Sendable, Equatable, Codable {
    public let symbol: String
    public let start: Double
    public let duration: Double
    public let wordIndex: Int?
}

public struct KokoroTimedAudio {
    public let audio: [Float]
    public let sampleRate: Int
    public let words: [KokoroWordTiming]
    public let phonemes: [KokoroPhonemeTiming]
    /// The phoneme string Kokoro spoke (misaki alphabet).
    public let phonemized: String
}

public enum KokoroTimings {
    /// Frames per second of `pred_dur` (600 samples at 24 kHz).
    public static let framesPerSecond = 40.0

    /// `join_timestamps`: (start, end) in seconds per token, nil for tokens without phonemes or past the durations.
    /// `units(s)`: the input ids `s` produces (the model's tokenizer). `predDur` includes <bos> and <eos>.
    public static func join(tokens: [KokoroToken], predDur: [Int], units: (String) -> Int) -> [(start: Double, end: Double)?] {
        let divisor = 2 * framesPerSecond  // half-frames
        var out = [(start: Double, end: Double)?](repeating: nil, count: tokens.count)
        guard !tokens.isEmpty, predDur.count >= 3 else { return out }
        var left = Double(2 * max(0, predDur[0] - 3)), right = left
        var i = 1
        for (k, t) in tokens.enumerated() {
            if i >= predDur.count - 1 { break }
            let ph = t.phonemes ?? ""
            let n = units(ph), w = units(t.whitespace)
            let j = i + n
            if !ph.isEmpty && j >= predDur.count { break }
            let tokenDur = predDur[i..<min(j, predDur.count)].reduce(0, +)
            let spaceDur = w > 0 && j < predDur.count ? predDur[j..<min(j + w, predDur.count)].reduce(0, +) : 0
            if !ph.isEmpty { out[k] = (left / divisor, (right + Double(2 * tokenDur + spaceDur)) / divisor) }
            left = right + Double(2 * tokenDur + spaceDur)
            right = left + Double(spaceDur)
            i = j + w
        }
        return out
    }

    /// Words (tokens with a letter or digit and phonemes) and phonemes (every id of those tokens) with their times.
    public static func timings(tokens: [KokoroToken], predDur: [Int], units: (String) -> [String])
        -> (words: [KokoroWordTiming], phonemes: [KokoroPhonemeTiming]) {
        let spans = join(tokens: tokens, predDur: predDur, units: { units($0).count })
        var words: [KokoroWordTiming] = [], phonemes: [KokoroPhonemeTiming] = []
        let origin = Double(max(0, (predDur.first ?? 0) - 3))
        var frame = origin  // start frame of id i
        var i = 1
        for (k, t) in tokens.enumerated() {
            let symbols = units(t.phonemes ?? ""), ws = units(t.whitespace).count
            let isWord = t.text.contains { $0.isLetter || $0.isNumber } && !(t.phonemes ?? "").isEmpty
            var index: Int? = nil
            if isWord, let span = spans[k] {
                index = words.count
                words.append(KokoroWordTiming(text: t.text, start: span.start, duration: span.end - span.start))
            }
            for s in symbols {
                guard i < predDur.count - 1 else { break }
                if let index {
                    phonemes.append(KokoroPhonemeTiming(symbol: s, start: frame / framesPerSecond, duration: Double(predDur[i]) / framesPerSecond, wordIndex: index))
                }
                frame += Double(predDur[i]); i += 1
            }
            for _ in 0..<ws where i < predDur.count - 1 { frame += Double(predDur[i]); i += 1 }
        }
        return (words, phonemes)
    }
}
