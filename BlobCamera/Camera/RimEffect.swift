import SwiftUI

/// The shader light drawn around the bubble's edge: a white ring the shader turns into electric
/// arcs, flames or a rainbow (RimShaders.metal; the fire is CameraShaders.metal's `rimFire`).
enum RimBrush {
    case electric, fire, rainbow

    var lineWidth: CGFloat {
        switch self {
        case .electric: 3
        case .fire: 7
        case .rainbow: 6
        }
    }

    /// Room around the ring for the stroke width plus how far the shader samples (its maxSampleOffset).
    func layerMargin(_ tuning: ShaderTuning.Values) -> CGSize {
        let reach: CGSize
        switch self {
        case .rainbow:
            reach = .zero
        case .electric:
            let radius = tuning.electricJitter / 2 + tuning.electricGlow + 1
            reach = CGSize(width: radius, height: radius)
        case .fire:
            reach = CGSize(width: tuning.fireWobble / 2 + 1, height: tuning.fireHeight + 1)
        }
        return CGSize(width: reach.width + lineWidth, height: reach.height + lineWidth)
    }
}

extension View {
    /// Turns a white ring into the brush's light.
    @ViewBuilder
    func rimEffect(_ brush: RimBrush, time: Float, tuning: ShaderTuning.Values) -> some View {
        let value: (Double) -> Shader.Argument = { .float(Float($0)) }
        let margin = brush.layerMargin(tuning)
        switch brush {
        case .electric:
            layerEffect(ShaderLibrary.electric(.float(time), .float2(CGPoint.zero), value(tuning.electricJitter),
                                               value(tuning.electricRate), value(tuning.electricGlow)),
                        maxSampleOffset: margin)
        case .fire:
            layerEffect(ShaderLibrary.rimFire(.float(time), value(tuning.fireHeight), value(tuning.fireSpeed),
                                              value(tuning.fireWobble)),
                        maxSampleOffset: margin)
        case .rainbow:
            colorEffect(ShaderLibrary.rainbow(.float(time), .float2(CGPoint.zero), value(tuning.rainbowScale),
                                              value(tuning.rainbowSpeed)))
        }
    }
}
