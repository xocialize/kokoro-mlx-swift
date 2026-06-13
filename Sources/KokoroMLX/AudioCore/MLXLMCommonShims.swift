import Foundation
import MLX  // QuantizationMode

// Local stand-ins for the two `MLXLMCommon` value types the vendored Kokoro code used. Replicating
// them here lets this stay a *pure-TTS* core whose only runtime deps are mlx-swift + swift-huggingface
// — no LLM-runtime dependency (mlx-swift-lm) just for two small value types.

/// Sampling parameters carried by `SpeechGenerationModel.generate`. Kokoro is non-autoregressive and
/// does not sample, so these are inert pass-through values (the wrapper supplies
/// `defaultGenerationParameters`); the fields mirror the subset the upstream type exposed by name.
public struct GenerateParameters: Sendable {
    /// Sampling temperature.
    public var temperature: Float
    /// Top-p (nucleus) sampling cutoff.
    public var topP: Float

    public init(temperature: Float = 0, topP: Float = 1) {
        self.temperature = temperature
        self.topP = topP
    }
}

/// Namespace mirroring `MLXLMCommon.BaseConfiguration` for the one nested type the Kokoro config
/// decodes from `config.json` (`quantization` / `quantization_config`). Codable shape and defaults
/// match the upstream definition so existing checkpoints decode identically.
public enum BaseConfiguration {
    public struct Quantization: Codable, Sendable, Equatable {
        /// The number of weights that share the same scale and bias.
        public let groupSize: Int
        /// The bit-depth of the quantized weights (e.g. 4 or 8).
        public let bits: Int
        /// Internal storage for the quantization mode (absent in older configs → `.affine`).
        private var _mode: QuantizationMode? = nil

        /// The quantization method to use (defaults to `.affine`).
        public var mode: QuantizationMode { _mode ?? .affine }

        /// Tuple form compatible with `MLX.quantize`.
        public var asTuple: (Int, Int, QuantizationMode) { (groupSize, bits, mode) }

        public init(groupSize: Int, bits: Int) {
            self.groupSize = groupSize
            self.bits = bits
        }

        enum CodingKeys: String, CodingKey {
            case groupSize = "group_size"
            case bits = "bits"
            case _mode = "mode"
        }
    }
}
