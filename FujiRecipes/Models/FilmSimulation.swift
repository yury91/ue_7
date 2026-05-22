import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins

enum FilmSimulation: String, CaseIterable, Codable, Identifiable {
    case provia       = "PROVIA"
    case velvia       = "VELVIA"
    case astia        = "ASTIA"
    case classicChrome = "CLASSIC_CHROME"
    case classicNeg   = "CLASSIC_NEG"
    case proNegHi     = "PRO_NEG_HI"
    case proNegStd    = "PRO_NEG_STD"
    case eterna       = "ETERNA"
    case acros        = "ACROS"
    case noirWhite    = "MONOCHROME"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .provia:        return "Provia / Standard"
        case .velvia:        return "Velvia / Vivid"
        case .astia:         return "Astia / Soft"
        case .classicChrome: return "Classic Chrome"
        case .classicNeg:    return "Classic Neg."
        case .proNegHi:      return "Pro Neg. Hi"
        case .proNegStd:     return "Pro Neg. Std"
        case .eterna:        return "Eterna / Cinema"
        case .acros:         return "Acros"
        case .noirWhite:     return "Monochrome"
        }
    }

    var isMonochrome: Bool {
        self == .acros || self == .noirWhite
    }

    // Filter parameters that approximate each film simulation
    var params: FilterParams {
        switch self {
        case .provia:
            return FilterParams(saturation: 1.05, contrast: 1.05, brightness: 0.0,
                                warmthShift: 0, shadowLift: 0.0, vibrance: 0.0)
        case .velvia:
            return FilterParams(saturation: 1.45, contrast: 1.15, brightness: -0.02,
                                warmthShift: 50, shadowLift: -0.02, vibrance: 0.25)
        case .astia:
            return FilterParams(saturation: 0.85, contrast: 0.92, brightness: 0.02,
                                warmthShift: 100, shadowLift: 0.03, vibrance: -0.05)
        case .classicChrome:
            return FilterParams(saturation: 0.65, contrast: 1.10, brightness: -0.01,
                                warmthShift: -150, shadowLift: 0.04, vibrance: -0.1)
        case .classicNeg:
            return FilterParams(saturation: 0.80, contrast: 1.08, brightness: 0.01,
                                warmthShift: 80, shadowLift: 0.05, vibrance: 0.0)
        case .proNegHi:
            return FilterParams(saturation: 0.90, contrast: 0.97, brightness: 0.01,
                                warmthShift: 120, shadowLift: 0.02, vibrance: -0.05)
        case .proNegStd:
            return FilterParams(saturation: 0.80, contrast: 0.93, brightness: 0.02,
                                warmthShift: 150, shadowLift: 0.04, vibrance: -0.1)
        case .eterna:
            return FilterParams(saturation: 0.75, contrast: 0.90, brightness: 0.0,
                                warmthShift: 50, shadowLift: 0.06, vibrance: -0.1)
        case .acros:
            return FilterParams(saturation: 0.0, contrast: 1.15, brightness: 0.0,
                                warmthShift: 0, shadowLift: 0.0, vibrance: 0.0,
                                acrosChannelMix: (r: 0.299, g: 0.587, b: 0.114))
        case .noirWhite:
            return FilterParams(saturation: 0.0, contrast: 1.0, brightness: 0.0,
                                warmthShift: 0, shadowLift: 0.0, vibrance: 0.0,
                                acrosChannelMix: (r: 0.33, g: 0.34, b: 0.33))
        }
    }

    struct FilterParams {
        var saturation: Float
        var contrast: Float
        var brightness: Float
        var warmthShift: Float          // kelvin offset from neutral
        var shadowLift: Float           // black point lift (0 = none)
        var vibrance: Float
        // for monochrome: custom luminosity channel mix
        var acrosChannelMix: (r: Float, g: Float, b: Float)? = nil
    }
}
