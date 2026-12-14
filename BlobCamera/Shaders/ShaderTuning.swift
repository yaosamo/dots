import Foundation

/// Shader and transition parameters.
enum ShaderTuning {
    struct Values: Equatable {
        // Rim effects (Shaders/RimShaders.metal, CameraShaders.metal)
        var electricJitter: Double = 21.795
        var electricRate: Double = 10.42
        var electricGlow: Double = 9.7
        var fireHeight: Double = 22.148
        var fireSpeed: Double = 0.956
        var fireWobble: Double = 30
        var rainbowScale: Double = 0.88
        var rainbowSpeed: Double = 0.728
    }

    static let values = Values()
}
