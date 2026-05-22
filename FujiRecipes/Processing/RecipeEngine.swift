import CoreImage
import CoreImage.CIFilterBuiltins
import CoreGraphics

// Applies a Recipe's parameters to a decoded CIImage.
// Each step produces a new CIImage — no mutation of the source.
actor RecipeEngine {

    static let shared = RecipeEngine()
    private init() {}

    // Full pipeline — call from a background Task
    func apply(recipe: Recipe, to source: CIImage) -> CIImage {
        var img = source

        img = applyDynamicRange(img, dr: recipe.dynamicRange)
        img = applyWhiteBalance(img, settings: recipe.whiteBalance)
        img = applyToneCurve(img, highlights: recipe.highlights, shadows: recipe.shadows, contrast: recipe.contrast)
        img = applyFilmSimulation(img, simulation: recipe.filmSimulation, colorAmount: recipe.color)
        img = applyColorChrome(img, strength: recipe.colorChrome, blue: recipe.colorChromeBlue)
        img = applyClarity(img, amount: recipe.clarity)
        img = applySharpness(img, amount: recipe.sharpness)
        if recipe.grain.effect != .off {
            img = applyGrain(img, settings: recipe.grain)
        }
        return img
    }

    // MARK: - Dynamic Range

    private func applyDynamicRange(_ img: CIImage, dr: DynamicRange) -> CIImage {
        guard dr != .dr100 else { return img }
        // Shadow lift simulates Fuji's highlight preservation via wider exposure
        let lift = dr.shadowLift
        let filter = CIFilter.colorPolynomial()
        filter.inputImage = img
        // Lift shadows: out = lift + (1 - lift) * in  →  stored as polynomial ax^0 + bx^1
        let v = CIVector(x: CGFloat(lift), y: CGFloat(1.0 - lift), z: 0, w: 0)
        filter.redCoefficients   = v
        filter.greenCoefficients = v
        filter.blueCoefficients  = v
        filter.alphaCoefficients = CIVector(x: 0, y: 1, z: 0, w: 0)
        return filter.outputImage ?? img
    }

    // MARK: - White Balance

    private func applyWhiteBalance(_ img: CIImage, settings: WhiteBalanceSettings) -> CIImage {
        guard settings.redShift != 0 || settings.blueShift != 0
                || settings.mode != .auto else { return img }

        let baseK   = settings.mode.baseKelvin
        let tempK   = baseK + Float(settings.redShift) * 200.0
        let tintVal = Float(settings.blueShift) * -8.0

        let filter = CIFilter.temperatureAndTint()
        filter.inputImage    = img
        filter.neutral       = CIVector(x: CGFloat(tempK), y: CGFloat(tintVal))
        filter.targetNeutral = CIVector(x: 6500, y: 0)
        return filter.outputImage ?? img
    }

    // MARK: - Tone Curve (Highlights / Shadows / Contrast)

    private func applyToneCurve(_ img: CIImage,
                                highlights: Int, shadows: Int, contrast: Int) -> CIImage {
        let hAdj = Float(highlights) * 0.04
        let sAdj = Float(shadows)    * 0.04
        let cAdj = Float(contrast)   * 0.03

        let filter = CIFilter.toneCurve()
        filter.inputImage = img
        // p0: blacks  p1: shadows  p2: midtones  p3: highlights  p4: whites
        filter.point0 = CGPoint(x: 0.00, y: CGFloat(max(0.0, sAdj * 0.5)))
        filter.point1 = CGPoint(x: 0.25, y: CGFloat(0.25 + sAdj * 0.7 - cAdj * 0.5))
        filter.point2 = CGPoint(x: 0.50, y: 0.50)
        filter.point3 = CGPoint(x: 0.75, y: CGFloat(0.75 + hAdj * 0.7 + cAdj * 0.5))
        filter.point4 = CGPoint(x: 1.00, y: CGFloat(min(1.0, 1.0 + hAdj * 0.5)))
        return filter.outputImage ?? img
    }

    // MARK: - Film Simulation

    private func applyFilmSimulation(_ img: CIImage,
                                     simulation: FilmSimulation,
                                     colorAmount: Int) -> CIImage {
        let p = simulation.params
        var result = img

        if simulation.isMonochrome {
            result = applyMonochrome(result, params: p)
        } else {
            // Saturation from both film sim and recipe color param
            let satScale = p.saturation * (1.0 + Float(colorAmount) * 0.12)
            let ctrl = CIFilter.colorControls()
            ctrl.inputImage = result
            ctrl.saturation = satScale
            ctrl.brightness = p.brightness
            ctrl.contrast   = p.contrast
            result = ctrl.outputImage ?? result

            if p.vibrance != 0 {
                let vib = CIFilter.vibrance()
                vib.inputImage = result
                vib.amount     = p.vibrance
                result = vib.outputImage ?? result
            }

            if p.warmthShift != 0 {
                let filter = CIFilter.temperatureAndTint()
                filter.inputImage    = result
                filter.neutral       = CIVector(x: CGFloat(6500 + p.warmthShift), y: 0)
                filter.targetNeutral = CIVector(x: 6500, y: 0)
                result = filter.outputImage ?? result
            }

            if p.shadowLift > 0 {
                let poly = CIFilter.colorPolynomial()
                poly.inputImage = result
                let v = CIVector(x: CGFloat(p.shadowLift * 0.5),
                                 y: CGFloat(1.0 - p.shadowLift * 0.5), z: 0, w: 0)
                poly.redCoefficients   = v
                poly.greenCoefficients = v
                poly.blueCoefficients  = v
                poly.alphaCoefficients = CIVector(x: 0, y: 1, z: 0, w: 0)
                result = poly.outputImage ?? result
            }
        }
        return result
    }

    private func applyMonochrome(_ img: CIImage,
                                 params: FilmSimulation.FilterParams) -> CIImage {
        let mix = params.acrosChannelMix ?? (r: 0.299, g: 0.587, b: 0.114)
        // Custom channel mix via color matrix
        let matrix = CIFilter.colorMatrix()
        matrix.inputImage = img
        matrix.rVector = CIVector(x: CGFloat(mix.r), y: CGFloat(mix.g), z: CGFloat(mix.b), w: 0)
        matrix.gVector = CIVector(x: CGFloat(mix.r), y: CGFloat(mix.g), z: CGFloat(mix.b), w: 0)
        matrix.bVector = CIVector(x: CGFloat(mix.r), y: CGFloat(mix.g), z: CGFloat(mix.b), w: 0)
        matrix.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        matrix.biasVector = .zero
        var result = matrix.outputImage ?? img

        // Contrast for mono
        let ctrl = CIFilter.colorControls()
        ctrl.inputImage = result
        ctrl.saturation = 0
        ctrl.brightness = params.brightness
        ctrl.contrast   = params.contrast
        result = ctrl.outputImage ?? result
        return result
    }

    // MARK: - Color Chrome Effect

    private func applyColorChrome(_ img: CIImage,
                                  strength: EffectStrength,
                                  blue: EffectStrength) -> CIImage {
        guard strength != .off else { return img }
        var result = img
        // Color Chrome: selective chroma boost in mid-saturated areas → vibrance approximation
        let vib = CIFilter.vibrance()
        vib.inputImage = result
        vib.amount     = strength.amount
        result = vib.outputImage ?? result

        // Color Chrome Blue: shifts blue-cyan hues slightly
        if blue != .off {
            // Hue rotation ~+5° in blue channel via color matrix — subtle
            let angle = Float.pi / 36.0 * blue.amount   // ~5°–10°
            let cos_a = cos(angle)
            let sin_a = sin(angle)
            let hue = CIFilter.hueAdjust()
            hue.inputImage = result
            hue.angle      = angle
            // Note: a full per-channel hue shift needs a Metal kernel;
            // global hue rotation is the best approximation via built-in filters.
            _ = cos_a; _ = sin_a   // suppress unused-variable warnings
            result = hue.outputImage ?? result
        }
        return result
    }

    // MARK: - Clarity (Local Contrast)

    private func applyClarity(_ img: CIImage, amount: Int) -> CIImage {
        guard amount != 0 else { return img }
        // Clarity = high-radius unsharp mask (structure) blended with original
        let radius: Float = 25.0
        let intensity: Float = Float(amount) * 0.18

        let blur = CIFilter.gaussianBlur()
        blur.inputImage = img
        blur.radius     = radius
        guard let blurred = blur.outputImage?.cropped(to: img.extent) else { return img }

        // Difference signal (clamped, then scaled)
        let diff = CIFilter.subtractBlendMode()
        diff.inputImage      = blurred
        diff.backgroundImage = img
        guard let diffImg = diff.outputImage?.cropped(to: img.extent) else { return img }

        let scale = CIFilter.colorMatrix()
        scale.inputImage   = diffImg
        let sv = CIVector(x: CGFloat(abs(intensity)), y: 0, z: 0, w: 0)
        scale.rVector = CIVector(x: CGFloat(abs(intensity)), y: 0, z: 0, w: 0)
        scale.gVector = CIVector(x: 0, y: CGFloat(abs(intensity)), z: 0, w: 0)
        scale.bVector = CIVector(x: 0, y: 0, z: CGFloat(abs(intensity)), w: 0)
        scale.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        scale.biasVector = .zero
        _ = sv
        guard let scaledDiff = scale.outputImage?.cropped(to: img.extent) else { return img }

        let add = CIFilter.additionCompositing()
        add.inputImage      = scaledDiff
        add.backgroundImage = img
        return add.outputImage?.cropped(to: img.extent) ?? img
    }

    // MARK: - Sharpness

    private func applySharpness(_ img: CIImage, amount: Int) -> CIImage {
        guard amount != 0 else { return img }
        let filter = CIFilter.unsharpMask()
        filter.inputImage = img
        filter.radius     = 2.0
        filter.intensity  = Float(amount) * 0.22
        return filter.outputImage ?? img
    }

    // MARK: - Film Grain

    private func applyGrain(_ img: CIImage, settings: GrainSettings) -> CIImage {
        guard let randomFilter = CIFilter(name: "CIRandomGenerator"),
              let rawGrain = randomFilter.outputImage
        else { return img }

        let scaledGrain = rawGrain
            .transformed(by: .init(scaleX: CGFloat(settings.size.scale),
                                   y: CGFloat(settings.size.scale)))
            .cropped(to: img.extent)

        // Desaturate + reduce brightness so grain is luminance-only
        let mono = CIFilter.colorControls()
        mono.inputImage = scaledGrain
        mono.saturation = 0
        mono.brightness = -0.5
        mono.contrast   = 1.2
        guard let monoGrain = mono.outputImage?.cropped(to: img.extent) else { return img }

        // Overlay blend grain onto image
        let overlay = CIFilter.overlayBlendMode()
        overlay.inputImage      = monoGrain
        overlay.backgroundImage = img
        guard let blended = overlay.outputImage?.cropped(to: img.extent) else { return img }

        // Mix by grain amount
        let mix = CIFilter.dissolveTransition()
        mix.inputImage  = img
        mix.targetImage = blended
        mix.time        = CGFloat(settings.effect.amount)
        return mix.outputImage?.cropped(to: img.extent) ?? img
    }
}
