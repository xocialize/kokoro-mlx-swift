// swift-tools-version: 6.0
// kokoro-mlx-swift — Kokoro-82M (StyleTTS2 + iSTFTNet) TTS core for MLX-Swift.
//
// Vendored from Blaizzy/mlx-audio-swift @ 417df212 (MIT) — the validated "known-good" revision —
// reduced to exactly the Kokoro English path: the model, StyleTTS2 blocks, the misaki English G2P
// (+ Lexicon + BART fallback network), and the two MLXAudioCore helpers it actually uses.
// Multilingual phonemization (KokoroMultilingualProcessor / MLXAudioG2P) is intentionally omitted
// from v0.1.0 — it is dormant in the English-only voice set and can be re-vendored additively.
//
// This is the own-core that lets the `mlx-kokoro-tts-swift` wrapper be consumed by version like
// every other model in the roster: no `revision:` pin and no unsafe-flags. The one external runtime
// dep beyond MLX/HF is mlx-swift-lm (MLXLMCommon value types) — consumed by version, already in the
// workspace graph, and the blocker (the revision pin on mlx-audio-swift) is gone.
import PackageDescription

let package = Package(
    name: "kokoro-mlx-swift",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "KokoroMLX", targets: ["KokoroMLX"]),
    ],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift.git", from: "0.30.0"),
        .package(url: "https://github.com/huggingface/swift-huggingface.git",
                 .upToNextMajor(from: "0.8.1")),
        // MLXLMCommon supplies the `GenerateParameters` / `BaseConfiguration` value types the
        // upstream Kokoro code uses. Consumed BY VERSION (not revision) and already co-resolved in
        // the workspace via mlx-qwen-llm-swift, so it adds no new external surface and keeps the
        // model code byte-for-byte from the validated 417df212. (Future: stub these two types to
        // drop the LLM-runtime dep from a pure-TTS core.)
        .package(url: "https://github.com/ml-explore/mlx-swift-lm.git",
                 .upToNextMajor(from: "3.31.3")),
    ],
    targets: [
        .target(
            name: "KokoroMLX",
            dependencies: [
                .product(name: "MLX", package: "mlx-swift"),
                .product(name: "MLXNN", package: "mlx-swift"),
                .product(name: "MLXFast", package: "mlx-swift"),
                .product(name: "HuggingFace", package: "swift-huggingface"),
                .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
            ],
            path: "Sources/KokoroMLX"
        ),
        .testTarget(
            name: "KokoroMLXTests",
            dependencies: ["KokoroMLX"],
            path: "Tests/KokoroMLXTests"
        ),
    ],
    // Upstream (mlx-audio-swift) is swift-tools 6.2 / not Sendable-audited; v5 mode keeps the
    // strict region-isolation issues as warnings. The wrapper isolates lifecycle on @InferenceActor.
    swiftLanguageModes: [.v5]
)
