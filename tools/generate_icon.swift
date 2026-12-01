import AppKit
import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import Metal

/* ==========================================================================
 * Karesansui Apple 2026 HIG Master App Icon Generator ("Optical Zen Lens")
 * --------------------------------------------------------------------------
 * - Renders offscreen on Apple Silicon Metal at 2048 x 2048 (4x RGSS = 16x
 *   effective supersampling) using the app's optical flute, Snell refraction,
 *   Beer-Lambert absorption, and negative-space Zen Void (Ma) shader math.
 * - Downsamples via CoreImage Lanczos (`CILanczosScaleTransform`) to an
 *   unmasked, full-bleed, 100% opaque (`alpha = 1.0`, `noneSkipLast`)
 *   1024 x 1024 master PNG + complete macOS `AppIcon.appiconset` slots.
 * - Palette: Deep Obsidian (`#070908`), Deep Courtyard Moss (`#1E3528`),
 *   Celadon Slate (`#5E7A6E`), and Upper-Left Solar Bamboo Gold (`#DFB468`).
 * ========================================================================== */

enum IconGenError: Error, CustomStringConvertible {
    case message(String)

    var description: String {
        switch self {
        case .message(let text): return text
        }
    }
}

private let iconMetalShaderSource = #"""
#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut iconVertex(uint vid [[vertex_id]]) {
    const float2 pos[3] = {
        float2(-1.0f, -1.0f),
        float2( 3.0f, -1.0f),
        float2(-1.0f,  3.0f)
    };
    VertexOut out;
    out.position = float4(pos[vid], 0.0f, 1.0f);
    /* Metal texture Y=0 is top; map p.y = +1 to top, p.x = -1 to left */
    out.uv = float2(pos[vid].x * 0.5f + 0.5f, 0.5f - pos[vid].y * 0.5f);
    return out;
}

static inline float2x2 rot2(float angle) {
    const float cs = cos(angle);
    const float sn = sin(angle);
    return float2x2(cs, -sn, sn, cs);
}

static inline float smoothFluteArch(float phase) {
    const float uVal = 0.5f + 0.5f * cos(phase);
    const float kVal = 0.032f;
    return (sqrt(uVal + kVal) - sqrt(kVal)) / (sqrt(1.0f + kVal) - sqrt(kVal));
}

struct IconField {
    float height;
    float fluteArch;
    float diagBand;
    float voidMask;
    float voidRim;
    float safeLens;
};

/* Evaluates ~12 bold high-contrast flutes + concentric ripples curving around an off-center Ma void */
static inline IconField evaluateIconOptics(float2 pt) {
    /* Off-center negative-space Zen Void (Ma) inside Apple's ~10% icon safe zone */
    const float2 voidCenter = float2(-0.08f, -0.05f);
    const float2 dVoid = rot2(-0.24f) * (pt - voidCenter);
    const float2 radii = float2(0.265f, 0.200f);
    const float rEllip = length(dVoid / radii);
    const float r2 = rEllip * rEllip;

    const float potential = 1.26f * exp(-1.75f * r2);
    const float voidMask = smoothstep(0.45f, 0.72f, potential);
    const float rimDiff = (rEllip - 0.78f) * 8.2f;
    const float voidRim = exp(-(rimDiff * rimDiff)) * (1.0f - voidMask * 0.75f);

    /* Concentric raked-glass ripples expanding around the void + potential-flow deflection */
    const float concentricEnv = exp(-max(rEllip - 0.76f, 0.0f) * 1.15f) * (1.0f - voidMask);
    const float concentricWave = 0.5f + 0.5f * cos((rEllip - 0.76f) * 15.5f);
    const float wakeDeflect = 0.28f * exp(-0.95f * r2) + dVoid.y * 0.36f * exp(-1.35f * r2);

    /* Clean architectural diagonal glass refraction band (upper-left to lower-right) */
    const float2 diagCoord = rot2(0.68f) * (pt - float2(0.04f, 0.03f));
    const float diagBand = smoothstep(0.36f, 0.02f, abs(diagCoord.y));
    const float diagShear = 0.095f * tanh(diagCoord.y * 5.2f);

    /* ~11-12 bold cylindrical glass ribs across [-1..+1] for crisp 32x32 Dock legibility */
    const float2 fluteCoord = rot2(0.22f) * pt;
    const float fluteFreq = 5.6f * 3.14159265f;
    const float phase = (fluteCoord.x + wakeDeflect + diagShear) * fluteFreq;

    const float linearArch = smoothFluteArch(phase);
    const float arch = mix(linearArch, 0.62f * linearArch + 0.38f * concentricWave, concentricEnv * 0.72f);
    const float bevel = 0.5f + 0.5f * cos(phase * 2.0f);
    const float presence = 1.0f - voidMask;

    /* Centered Optical Zen Lens safe-zone falloff (~10% outer margin settles into #070908 obsidian) */
    const float radialDist = length(pt);
    const float safeLens = 1.0f - smoothstep(0.52f, 0.96f, radialDist);

    const float fluteRelief = (arch + 0.07f * bevel * arch) * 0.098f * presence * (0.30f + 0.70f * safeLens);
    const float bandRelief  = diagBand * 0.024f * presence * safeLens;
    const float meniscus    = voidRim * 0.030f;

    IconField f;
    f.height    = fluteRelief + bandRelief + meniscus;
    f.fluteArch = arch * presence;
    f.diagBand  = diagBand * presence;
    f.voidMask  = voidMask;
    f.voidRim   = voidRim;
    f.safeLens  = safeLens;
    return f;
}

static inline float ggxSpec(float ndoth, float roughness) {
    const float a = roughness * roughness;
    const float a2 = a * a;
    const float d = (ndoth * ndoth) * (a2 - 1.0f) + 1.0f;
    return a2 / (3.14159265f * d * d + 1e-6f);
}

static inline float3 acesFilm(float3 x) {
    return clamp((x * (2.51f * x + 0.03f)) / (x * (2.43f * x + 0.59f) + 0.14f), 0.0f, 1.0f);
}

static inline float3 toSRGB(float3 c) {
    const float3 lo = c * 12.92f;
    const float3 hi = 1.055f * pow(max(c, 0.0f), float3(1.0f / 2.4f)) - 0.055f;
    return select(hi, lo, c <= 0.0031308f);
}

static inline float3 sampleIconPixel(float2 uv) {
    /* Map uv [0..1] (top-left origin) to centered Cartesian pt [-1..+1] (Y up) */
    const float2 pt = float2(uv.x * 2.0f - 1.0f, 1.0f - uv.y * 2.0f);
    const float eps = 1.0f / 1024.0f;

    const IconField cur = evaluateIconOptics(pt);
    const IconField cL  = evaluateIconOptics(pt - float2(eps, 0.0f));
    const IconField cR  = evaluateIconOptics(pt + float2(eps, 0.0f));
    const IconField cD  = evaluateIconOptics(pt - float2(0.0f, eps));
    const IconField cU  = evaluateIconOptics(pt + float2(0.0f, eps));

    const float2 grad = float2(cR.height - cL.height, cU.height - cD.height) / (2.0f * eps);
    const float3 norm = normalize(float3(-grad.x * 1.45f, -grad.y * 1.45f, 1.0f));
    const float lap = ((cL.height + cR.height + cD.height + cU.height) * 0.25f - cur.height) / (eps * eps);

    /* Exact Linear RGB equivalents of 3-Channel Mineral Pigment Harmony + #070908 Obsidian */
    const float3 obsidianBg  = float3(0.0021f, 0.0029f, 0.0025f); /* #070908 full-bleed obsidian */
    const float3 pigmentMoss    = float3(0.0135f, 0.0365f, 0.0218f); /* #1E3528 deep moss green body */
    const float3 pigmentCeladon = float3(0.1120f, 0.1940f, 0.1560f); /* #5E7A6E celadon/slate bevels */
    const float3 pigmentGold    = float3(0.7380f, 0.4560f, 0.1380f); /* #DFB468 warm bamboo gold */

    const float3 viewDir = normalize(float3(-pt * 0.14f, 1.0f));
    const float ndotv = clamp(dot(norm, viewDir), 0.0f, 1.0f);

    /* Upper-left Apple HIG solar light vector + subtle lower-right celadon counter-rim */
    const float3 solarDir = normalize(float3(-0.60f, 0.64f, 0.48f));
    const float3 rimDir   = normalize(float3( 0.62f, -0.54f, 0.57f));

    /* Snell refraction across bold flutes & diagonal refraction band */
    const float3 refrVec = refract(-viewDir, norm, 1.0f / 1.52f);
    const float2 refrPt  = pt + refrVec.xy * (0.10f + 0.06f * cur.diagBand);
    const IconField sub  = evaluateIconOptics(refrPt);

    /* Radial safe-zone lens glow (#070908 at outer margins, grounded #1E3528 moss lens core) */
    const float coreGlow = exp(-dot(refrPt * 1.26f, refrPt * 1.26f));
    const float upperLeftSun = smoothstep(-0.65f, 0.85f, -refrPt.x * 0.68f + refrPt.y * 0.73f);

    /* 70% Deep Obsidian & Moss Body + 22% Celadon Diagonal Refraction Band & Bevels */
    float3 glassBody = obsidianBg;
    glassBody += pigmentMoss * (0.55f + 2.65f * coreGlow) * pow(sub.fluteArch, 1.25f);
    glassBody += pigmentCeladon * (sub.diagBand * 0.56f + pow(sub.fluteArch, 2.8f) * 0.24f * upperLeftSun)
               * cur.safeLens;

    /* Deep flute trough contrast for instant 32x32 px Dock readability */
    const float troughAO = mix(0.05f, 1.0f, smoothstep(0.05f, 0.64f, cur.fluteArch));
    glassBody *= troughAO * (0.18f + 0.82f * cur.safeLens);

    /* Restrained 8% Upper-Left Bamboo Gold (#DFB468) solar ridge glints & continuous Ma void crescent */
    const float ridgeCrown = smoothstep(0.54f, 0.98f, cur.fluteArch) * smoothstep(-0.1f, 3.4f, -lap);
    const float crownMask  = clamp(ridgeCrown * (0.20f + 0.80f * cur.safeLens), 0.0f, 1.0f);

    const float3 hSolar = normalize(solarDir + viewDir);
    const float ndotl = clamp(dot(norm, solarDir), 0.0f, 1.0f);
    const float ndoth = clamp(dot(norm, hSolar), 0.0f, 1.0f);

    const float specCrisp = min(ggxSpec(ndoth, 0.075f) * 0.16f, 1.25f);
    const float specBroad = ggxSpec(ndoth, 0.23f) * 0.24f;
    const float3 solarGoldSpec = pigmentGold * (specCrisp + specBroad * 0.72f)
                               * ndotl * crownMask * (0.35f + 0.85f * upperLeftSun);

    /* Smooth, continuous upper-left golden meniscus arc framing the negative-space Ma void */
    const float2 voidRel = normalize(pt - float2(-0.08f, -0.05f) + 1e-4f);
    const float voidArcLight = pow(clamp(dot(voidRel, float2(-0.66f, 0.75f)) * 0.5f + 0.5f, 0.0f, 1.0f), 1.8f);
    const float3 meniscusGold = mix(pigmentCeladon * 0.85f, pigmentGold, voidArcLight)
                              * cur.voidRim * (0.34f + 0.92f * voidArcLight);

    /* Subtle celadon counter-rim on lower-right bevels */
    const float3 hRim = normalize(rimDir + viewDir);
    const float specCounter = min(ggxSpec(clamp(dot(norm, hRim), 0.0f, 1.0f), 0.18f) * 0.12f, 0.52f);
    const float3 celadonRim = pigmentCeladon * specCounter * clamp(dot(norm, rimDir), 0.0f, 1.0f)
                            * (1.0f - cur.voidMask) * cur.safeLens;

    const float fresnel = 0.04f + 0.96f * pow(1.0f - ndotv, 4.2f);
    float3 col = glassBody * (1.0f + 0.22f * fresnel)
               + solarGoldSpec
               + meniscusGold
               + celadonRim;

    /* Dissolve interior of Ma void into pure unlit negative-space stillness (#030404) */
    const float3 voidCore = float3(0.0009f, 0.0012f, 0.0010f);
    col = mix(col, voidCore, cur.voidMask * 0.98f);

    /* Full-bleed #070908 obsidian floor with zero transparency and zero outer drop shadow */
    col = max(col, obsidianBg);
    col = acesFilm(col * 1.48f);
    return toSRGB(col);
}

fragment float4 iconFragment(VertexOut inFrag [[stage_in]]) {
    /* 4x Rotated-Grid Supersampling inside 2048x2048 render (= 16x supersampled 1024x1024 master) */
    const float invRes = 1.0f / 2048.0f;
    const float2 offsets[4] = {
        float2(-0.125f, -0.375f),
        float2( 0.375f, -0.125f),
        float2(-0.375f,  0.125f),
        float2( 0.125f,  0.375f)
    };
    float3 accum = float3(0.0f);
    for (uint i = 0u; i < 4u; ++i) {
        accum += sampleIconPixel(clamp(inFrag.uv + offsets[i] * invRes, 0.0f, 1.0f));
    }
    return float4(accum * 0.25f, 1.0f);
}
"""#

func renderSupersampledMaster2048() throws -> CGImage {
    guard let device = MTLCreateSystemDefaultDevice(),
          let queue = device.makeCommandQueue() else {
        throw IconGenError.message("Metal device unavailable for icon generation.")
    }

    let library = try device.makeLibrary(source: iconMetalShaderSource, options: nil)
    guard let vertFn = library.makeFunction(name: "iconVertex"),
          let fragFn = library.makeFunction(name: "iconFragment") else {
        throw IconGenError.message("Icon shader functions missing.")
    }

    let pipeDesc = MTLRenderPipelineDescriptor()
    pipeDesc.vertexFunction = vertFn
    pipeDesc.fragmentFunction = fragFn
    pipeDesc.colorAttachments[0].pixelFormat = .rgba16Float
    let pipeline = try device.makeRenderPipelineState(descriptor: pipeDesc)

    let renderDim = 2_048
    let texDesc = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .rgba16Float,
        width: renderDim,
        height: renderDim,
        mipmapped: false
    )
    texDesc.usage = [.renderTarget, .shaderRead]
    texDesc.storageMode = .shared
    guard let texture = device.makeTexture(descriptor: texDesc),
          let cmdBuf = queue.makeCommandBuffer() else {
        throw IconGenError.message("Failed to allocate 2048x2048 RGBA16Float texture.")
    }

    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = texture
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].storeAction = .store
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0.027, green: 0.035, blue: 0.031, alpha: 1.0)

    guard let enc = cmdBuf.makeRenderCommandEncoder(descriptor: pass) else {
        throw IconGenError.message("Failed to create render command encoder.")
    }
    enc.setRenderPipelineState(pipeline)
    enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
    enc.endEncoding()
    cmdBuf.commit()
    cmdBuf.waitUntilCompleted()

    let channelCount = renderDim * renderDim * 4
    var halfBuf = [UInt16](repeating: 0, count: channelCount)
    halfBuf.withUnsafeMutableBytes { rawPtr in
        if let base = rawPtr.baseAddress {
            texture.getBytes(
                base,
                bytesPerRow: renderDim * 8,
                from: MTLRegionMake2D(0, 0, renderDim, renderDim),
                mipmapLevel: 0
            )
        }
    }

    var rgb16 = [UInt16](repeating: 65_535, count: channelCount)
    for idx in stride(from: 0, to: channelCount, by: 4) {
        for c in 0..<3 {
            let fVal = Float(Float16(bitPattern: halfBuf[idx + c]))
            let clamped = min(max(fVal.isNaN ? 0.0 : fVal, 0.0), 1.0)
            rgb16[idx + c] = UInt16(clamped * 65_535.0 + 0.5)
        }
        rgb16[idx + 3] = 65_535 /* Strictly 100% opaque */
    }

    guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
          let provider = CGDataProvider(data: rgb16.withUnsafeBytes { Data($0) } as CFData) else {
        throw IconGenError.message("Failed to create sRGB CGDataProvider.")
    }

    let bitmapInfo = CGBitmapInfo(
        rawValue: CGBitmapInfo.byteOrder16Little.rawValue | CGImageAlphaInfo.noneSkipLast.rawValue
    )
    guard let masterImage = CGImage(
        width: renderDim,
        height: renderDim,
        bitsPerComponent: 16,
        bitsPerPixel: 64,
        bytesPerRow: renderDim * 8,
        space: srgb,
        bitmapInfo: bitmapInfo,
        provider: provider,
        decode: nil,
        shouldInterpolate: true,
        intent: .defaultIntent
    ) else {
        throw IconGenError.message("Failed to create 2048x2048 CGImage.")
    }
    return masterImage
}

/// Downsamples the 2048x2048 master via CoreImage Lanczos into an unmasked, opaque sRGB PNG (`noneSkipLast`).
func writeLanczosOpaquePNG(from master2048: CGImage, targetPx: Int, to url: URL, ciContext: CIContext) throws {
    let ciInput = CIImage(cgImage: master2048)
    let scale = Double(targetPx) / Double(master2048.width)

    guard let lanczos = CIFilter(name: "CILanczosScaleTransform") else {
        throw IconGenError.message("CILanczosScaleTransform unavailable.")
    }
    lanczos.setValue(ciInput, forKey: kCIInputImageKey)
    lanczos.setValue(scale, forKey: kCIInputScaleKey)
    lanczos.setValue(1.0, forKey: kCIInputAspectRatioKey)

    let targetRect = CGRect(x: 0, y: 0, width: targetPx, height: targetPx)
    guard let scaledCI = lanczos.outputImage?.cropped(to: targetRect),
          let srgb = CGColorSpace(name: CGColorSpace.sRGB),
          let cgFiltered = ciContext.createCGImage(scaledCI, from: targetRect, format: .RGBA16, colorSpace: srgb),
          let opaqueCtx = CGContext(
              data: nil,
              width: targetPx,
              height: targetPx,
              bitsPerComponent: 8,
              bytesPerRow: targetPx * 4,
              space: srgb,
              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
          ) else {
        throw IconGenError.message("Failed Lanczos scale to \(targetPx)x\(targetPx).")
    }

    opaqueCtx.interpolationQuality = .high
    opaqueCtx.draw(cgFiltered, in: targetRect)

    guard let opaqueImage = opaqueCtx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        throw IconGenError.message("Failed PNG destination for \(url.path).")
    }
    CGImageDestinationAddImage(dest, opaqueImage, nil)
    guard CGImageDestinationFinalize(dest) else {
        throw IconGenError.message("CGImageDestinationFinalize failed for \(url.path).")
    }
}

func populateAppIconset(at appiconsetURL: URL, master2048: CGImage, ciContext: CIContext) throws {
    try FileManager.default.createDirectory(at: appiconsetURL, withIntermediateDirectories: true)

    let slots: [(pt: Int, scale: Int, filename: String)] = [
        (16, 1, "AppIcon-16.png"),
        (16, 2, "AppIcon-16@2x.png"),
        (32, 1, "AppIcon-32.png"),
        (32, 2, "AppIcon-32@2x.png"),
        (128, 1, "AppIcon-128.png"),
        (128, 2, "AppIcon-128@2x.png"),
        (256, 1, "AppIcon-256.png"),
        (256, 2, "AppIcon-256@2x.png"),
        (512, 1, "AppIcon-512.png"),
        (512, 2, "AppIcon-1024.png")
    ]

    var uniqueSizes: [Int: URL] = [:]
    for slot in slots {
        let px = slot.pt * slot.scale
        let outURL = appiconsetURL.appendingPathComponent(slot.filename)
        if let existing = uniqueSizes[px] {
            if FileManager.default.fileExists(atPath: outURL.path) {
                try FileManager.default.removeItem(at: outURL)
            }
            try FileManager.default.copyItem(at: existing, to: outURL)
        } else {
            try writeLanczosOpaquePNG(from: master2048, targetPx: px, to: outURL, ciContext: ciContext)
            uniqueSizes[px] = outURL
        }
    }

    let contentsJSON = """
    {
      "images" : [
        { "filename" : "AppIcon-16.png",    "idiom" : "mac", "scale" : "1x", "size" : "16x16" },
        { "filename" : "AppIcon-16@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "16x16" },
        { "filename" : "AppIcon-32.png",    "idiom" : "mac", "scale" : "1x", "size" : "32x32" },
        { "filename" : "AppIcon-32@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "32x32" },
        { "filename" : "AppIcon-128.png",   "idiom" : "mac", "scale" : "1x", "size" : "128x128" },
        { "filename" : "AppIcon-128@2x.png","idiom" : "mac", "scale" : "2x", "size" : "128x128" },
        { "filename" : "AppIcon-256.png",   "idiom" : "mac", "scale" : "1x", "size" : "256x256" },
        { "filename" : "AppIcon-256@2x.png","idiom" : "mac", "scale" : "2x", "size" : "256x256" },
        { "filename" : "AppIcon-512.png",   "idiom" : "mac", "scale" : "1x", "size" : "512x512" },
        { "filename" : "AppIcon-1024.png",  "idiom" : "mac", "scale" : "2x", "size" : "512x512" }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    """
    try contentsJSON.write(
        to: appiconsetURL.appendingPathComponent("Contents.json"),
        atomically: true,
        encoding: .utf8
    )

    let catalogRootContents = """
    {
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    """
    let xcassetsRoot = appiconsetURL.deletingLastPathComponent()
    try catalogRootContents.write(
        to: xcassetsRoot.appendingPathComponent("Contents.json"),
        atomically: true,
        encoding: .utf8
    )
}

func populateLegacyIconset(at iconsetURL: URL, master2048: CGImage, ciContext: CIContext) throws {
    try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)
    let retinaSuffix = "@" + "2x.png"
    for pt in [16, 32, 128, 256, 512] {
        try writeLanczosOpaquePNG(
            from: master2048,
            targetPx: pt,
            to: iconsetURL.appendingPathComponent("icon_\(pt)x\(pt).png"),
            ciContext: ciContext
        )
        try writeLanczosOpaquePNG(
            from: master2048,
            targetPx: pt * 2,
            to: iconsetURL.appendingPathComponent("icon_\(pt)x\(pt)\(retinaSuffix)"),
            ciContext: ciContext
        )
    }
}

let master = try renderSupersampledMaster2048()
let ciCtx = CIContext(options: [.useSoftwareRenderer: false])

let argPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "Sources/KaresansuiApp/Resources/Assets.xcassets/AppIcon.appiconset"
let targetURL = URL(fileURLWithPath: argPath, isDirectory: true)

if targetURL.pathExtension == "iconset" {
    try populateLegacyIconset(at: targetURL, master2048: master, ciContext: ciCtx)
    print("[IconGen] Populated iconset -> \(targetURL.path)")
} else {
    try populateAppIconset(at: targetURL, master2048: master, ciContext: ciCtx)
    print("[IconGen] Populated AppIcon.appiconset (2048->1024 Lanczos, opaque sRGB) -> \(targetURL.path)")
}
