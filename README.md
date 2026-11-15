# kokoro-mlx-swift

Kokoro-82M (StyleTTS2 + iSTFTNet, non-autoregressive ≈ real-time) text-to-speech core for
MLX-Swift on Apple Silicon. Exposes a single product, **`KokoroMLX`**.

This is the own-core for the `mlx-kokoro-tts-swift` MLXEngine wrapper — it exists so the wrapper
can be consumed **by version**, like every other model in the roster, instead of transitively
pinning a dependency by `revision:` (which SwiftPM forbids for a versioned package).

## Provenance

Vendored from [`Blaizzy/mlx-audio-swift`](https://github.com/Blaizzy/mlx-audio-swift) at the
validated **`417df212`** revision (MIT — see `LICENSE`), reduced to exactly the Kokoro English path:

- `StyleTTS2/Kokoro/` — the model, decoder, modules, config
- `StyleTTS2/` — Albert text encoder, shared blocks, ISTFTNet/PLBert configs
- `StyleTTS2/G2P/` — the misaki **English** grapheme-to-phoneme processor, lexicon, and the
  BART fallback network for out-of-dictionary words
- two small `MLXAudioCore` helpers (`GenerationTypes`, `ModelUtils`) the path actually uses

### Intentionally omitted (v0.1.x)

- **Multilingual phonemization** (`KokoroMultilingualProcessor` + the `MLXAudioG2P` neural
  phonemizer). It is dormant in the English-only voice set; re-vendoring it later is an additive
  857-line, pure-MLX change with no espeak/GPL dependency.
- The other ten TTS models in the upstream monorepo, and the `KittenTTS` sibling.

## Word and phoneme timings (0.2.0)

`KokoroModel.generateWithTimings(text:voice:)` returns the audio with `words: [KokoroWordTiming(text, start,
duration)]` and `phonemes: [KokoroPhonemeTiming(symbol, start, duration, wordIndex)]` (misaki symbols), in seconds from
the first sample, taken from the duration predictor the model already runs. Word times port upstream mlx-audio's
`KokoroPipeline.join_timestamps` (unit-tested against it). Measured against Qwen3-ForcedAligner on the 10 E19 English
lines × 2 voices (344 words): onsets off by 30 ms median / 65 ms p90, ends 35 / 170 ms (a sentence-final word absorbs
half the following pause). Needs `MisakiTextProcessor`.

## Dependencies

- `mlx-swift` (MLX / MLXNN / MLXFast)
- `swift-huggingface` (Hub download + cache for weights and the G2P lexicon, fetched at runtime)
- `mlx-swift-lm` (`MLXLMCommon` — only the `GenerateParameters` / `BaseConfiguration` value types
  the upstream code uses; consumed by version)

No `revision:` pins, no unsafe build flags.

## Usage

```swift
import KokoroMLX

let model = try await KokoroModel.fromPretrained(
    "mlx-community/Kokoro-82M-bf16",
    textProcessor: MisakiTextProcessor()   // English G2P
)
let waveform = try await model.generate(
    text: "Hello from Kokoro.",
    voice: "af_heart",
    refAudio: nil, refText: nil, language: nil,
    generationParameters: model.defaultGenerationParameters
)
```

## Consuming it

Public + version-tagged on github.com/xocialize. Add by tagged URL:
`.package(url: "https://github.com/xocialize/kokoro-mlx-swift", from: "0.1.1")`, then import `KokoroMLX`. This core exists so the `mlx-kokoro-tts-swift` MLXEngine wrapper can consume it **by version** instead of pinning a git `revision:` — its own deps are version-consumed net deps, so it builds standalone with no local checkouts.
