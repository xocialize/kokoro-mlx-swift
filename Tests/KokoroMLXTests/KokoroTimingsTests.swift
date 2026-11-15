import XCTest
@testable import KokoroMLX

/// Word / phoneme timings (AB-A-0288) against upstream mlx-audio `KokoroPipeline.join_timestamps`, run in Python on the
/// same synthetic tokens and durations: [("hˈI", 0.1, 0.4), (",", 0.4, 0.575), ("ðˈɛɹ", 0.575, 1.075), (".", 1.075, 1.275)].
final class KokoroTimingsTests: XCTestCase {
    let tokens = [KokoroToken(text: "Hi", phonemes: "hˈI", whitespace: ""), KokoroToken(text: ",", phonemes: ",", whitespace: " "),
                  KokoroToken(text: "there", phonemes: "ðˈɛɹ", whitespace: ""), KokoroToken(text: ".", phonemes: ".", whitespace: "")]
    let predDur = [7, 3, 4, 5, 6, 2, 4, 4, 5, 6, 8, 9]
    let units: (String) -> [String] = { $0.map(String.init) }

    func testJoinMatchesUpstream() {
        let spans = KokoroTimings.join(tokens: tokens, predDur: predDur, units: { $0.count })
        let want: [(Double, Double)] = [(0.1, 0.4), (0.4, 0.575), (0.575, 1.075), (1.075, 1.275)]
        for (got, w) in zip(spans, want) {
            XCTAssertEqual(got!.start, w.0, accuracy: 1e-12); XCTAssertEqual(got!.end, w.1, accuracy: 1e-12)
        }
    }

    func testWordsAndPhonemes() {
        let (words, phonemes) = KokoroTimings.timings(tokens: tokens, predDur: predDur, units: units)
        XCTAssertEqual(words.map(\.text), ["Hi", "there"])  // punctuation is not a word
        XCTAssertEqual(words[0].start, 0.1, accuracy: 1e-12); XCTAssertEqual(words[0].duration, 0.3, accuracy: 1e-12)
        XCTAssertEqual(phonemes.map(\.symbol), ["h", "ˈ", "I", "ð", "ˈ", "ɛ", "ɹ"])
        XCTAssertEqual(phonemes.map(\.wordIndex), [0, 0, 0, 1, 1, 1, 1])
        // origin: <bos> 7 frames - 3 = 4 frames = 0.1 s; "ð" starts after h ˈ I , ␠ = 4 + 3+4+5+6+2 frames
        XCTAssertEqual(phonemes[0].start, 0.1, accuracy: 1e-12)
        XCTAssertEqual(phonemes[3].start, 24.0 / 40, accuracy: 1e-12)
        XCTAssertEqual(phonemes[3].duration, 4.0 / 40, accuracy: 1e-12)
    }
}
