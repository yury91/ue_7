import Foundation

struct Recipe: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var author: String?
    var sourceURL: String?
    var isBuiltIn: Bool = false

    // Core settings
    var filmSimulation: FilmSimulation
    var whiteBalance: WhiteBalanceSettings
    var dynamicRange: DynamicRange

    // Tone
    var highlights: Int     // -2...+4  (Fuji scale)
    var shadows: Int        // -2...+4
    var contrast: Int       // -4...+4  (not on all bodies, but useful)

    // Color
    var color: Int          // -4...+4
    var colorChrome: EffectStrength
    var colorChromeBlue: EffectStrength

    // Detail
    var sharpness: Int      // -4...+4
    var noiseReduction: Int // -4...+4
    var clarity: Int        // -5...+5

    // Grain
    var grain: GrainSettings

    static let `default` = Recipe(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        name: "Provia Standard",
        author: nil, sourceURL: nil, isBuiltIn: true,
        filmSimulation: .provia,
        whiteBalance: WhiteBalanceSettings(),
        dynamicRange: .dr100,
        highlights: 0, shadows: 0, contrast: 0,
        color: 0, colorChrome: .off, colorChromeBlue: .off,
        sharpness: 0, noiseReduction: 0, clarity: 0,
        grain: GrainSettings()
    )
}

// MARK: - Supporting Types

struct WhiteBalanceSettings: Codable, Hashable {
    var mode: WhiteBalanceMode = .auto
    var redShift: Int = 0    // -9...+9
    var blueShift: Int = 0   // -9...+9
}

enum WhiteBalanceMode: String, Codable, CaseIterable, Identifiable {
    case auto        = "AUTO"
    case daylight    = "DAYLIGHT"
    case shade       = "SHADE"
    case fluorescent = "FLUORESCENT"
    case incandescent = "INCANDESCENT"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .auto:         return "Auto"
        case .daylight:     return "Daylight (5600K)"
        case .shade:        return "Shade (8000K)"
        case .fluorescent:  return "Fluorescent"
        case .incandescent: return "Incandescent (3000K)"
        }
    }
    // Base temperature in Kelvin
    var baseKelvin: Float {
        switch self {
        case .auto:         return 6500
        case .daylight:     return 5600
        case .shade:        return 8000
        case .fluorescent:  return 4000
        case .incandescent: return 3000
        }
    }
}

enum DynamicRange: String, Codable, CaseIterable, Identifiable {
    case dr100 = "DR100"
    case dr200 = "DR200"
    case dr400 = "DR400"

    var id: String { rawValue }
    var displayName: String { rawValue }

    // Shadow-lift amount to simulate DR expansion
    var shadowLift: Float {
        switch self {
        case .dr100: return 0.0
        case .dr200: return 0.05
        case .dr400: return 0.12
        }
    }
}

struct GrainSettings: Codable, Hashable {
    var effect: GrainEffect = .off
    var size: GrainSize = .small
}

enum GrainEffect: String, Codable, CaseIterable, Identifiable {
    case off    = "OFF"
    case weak   = "WEAK"
    case strong = "STRONG"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .off:    return "Off"
        case .weak:   return "Weak"
        case .strong: return "Strong"
        }
    }
    var amount: Float {
        switch self {
        case .off:    return 0.0
        case .weak:   return 0.035
        case .strong: return 0.075
        }
    }
}

enum GrainSize: String, Codable, CaseIterable, Identifiable {
    case small = "SMALL"
    case large = "LARGE"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .small: return "Small"
        case .large: return "Large"
        }
    }
    var scale: Float {
        switch self {
        case .small: return 1.5
        case .large: return 3.0
        }
    }
}

enum EffectStrength: String, Codable, CaseIterable, Identifiable {
    case off    = "OFF"
    case weak   = "WEAK"
    case strong = "STRONG"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .off:    return "Off"
        case .weak:   return "Weak"
        case .strong: return "Strong"
        }
    }
    var amount: Float {
        switch self {
        case .off:    return 0.0
        case .weak:   return 0.15
        case .strong: return 0.30
        }
    }
}
