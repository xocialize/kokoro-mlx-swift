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
// every other model in the roster: no `revision:` pin and no unsafe-flags. A pure-TTS core — its
// only runtime deps are mlx-swift + swift-huggingface (the two MLXLMCommon value types the upstream
// code used are reproduced locally in MLXLMCommonShims.swift).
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
        // The fleet's fork, as mlx-engine-swift ≥ 0.74.1 takes it (AB-D-0208): a consumer that also depends on the
        // engine would otherwise see two URLs for one package identity.
        .package(url: "https://github.com/xocialize/mlx-swift", from: "0.32.4"),
        .package(url: "https://github.com/huggingface/swift-huggingface.git",
                 .upToNextMajor(from: "0.8.1")),
    ],
    targets: [
        .target(
            name: "KokoroMLX",
            dependencies: [
                .product(name: "MLX", package: "mlx-swift"),
                .product(name: "MLXNN", package: "mlx-swift"),
                .product(name: "MLXFast", package: "mlx-swift"),
                .product(name: "HuggingFace", package: "swift-huggingface"),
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
