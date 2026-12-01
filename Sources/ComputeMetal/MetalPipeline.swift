import CoreGraphics
import Foundation
import ImageIO
@preconcurrency import Metal
import ShaderTypes

/// Errors surfaced during one-time Metal pipeline creation, live rendering, or 16-bit PNG export.
public enum MetalPipelineError: Error, Sendable, Equatable, CustomStringConvertible {
    case deviceUnavailable
    case commandQueueCreationFailed
    case shaderSourceMissing
    case functionNotFound(String)
    case pipelineCreationFailed(String)
    case textureAllocationFailed(Int, Int)
    case commandBufferFailed(String)
    case pngEncodingFailed(String)

    public var description: String {
        switch self {
        case .deviceUnavailable:
            return "Metal GPU device unavailable on this Mac."
        case .commandQueueCreationFailed:
            return "Unable to create MTLCommandQueue."
        case .shaderSourceMissing:
            return "Unable to locate Karesansui Metal shader resources."
        case .functionNotFound(let fn):
            return "Shader entry point '\(fn)' missing."
        case .pipelineCreationFailed(let msg):
            return "Metal render pipeline creation failed: \(msg)"
        case .textureAllocationFailed(let width, let height):
            return "Failed to allocate \(width)x\(height) RGBA16Float shared texture."
        case .commandBufferFailed(let msg):
            return "GPU command buffer execution failed: \(msg)"
        case .pngEncodingFailed(let msg):
            return "Lossless 16-bit PNG export failed: \(msg)"
        }
    }
}

private struct TileRenderSpec {
    let width: Int
    let height: Int
    let yStart: Int
    let tileHeight: Int
    let clearFirst: Bool
}

/// Startup-cached Metal render pipelines for real-time MTKView preview and tiled 16-bit PNG export.
/// Thread-safety invariant: `MTLDevice`, `MTLCommandQueue`, and immutable `MTLRenderPipelineState`
/// are thread-safe per Apple's Metal specification; `@unchecked Sendable` bridges Xcode 16 SDKs.
public struct MetalPipeline: @unchecked Sendable {
    public let device: any MTLDevice
    public let commandQueue: any MTLCommandQueue
    private let previewPipeline: any MTLRenderPipelineState
    private let exportPipeline: any MTLRenderPipelineState

    public init(device preferredDevice: (any MTLDevice)? = MTLCreateSystemDefaultDevice()) throws {
        guard let resolvedDevice = preferredDevice else {
            throw MetalPipelineError.deviceUnavailable
        }
        guard let queue = resolvedDevice.makeCommandQueue() else {
            throw MetalPipelineError.commandQueueCreationFailed
        }

        let library = try Self.loadShaderLibrarySafely(device: resolvedDevice)
        guard let vertexFn = library.makeFunction(name: "zenVertex") else {
            throw MetalPipelineError.functionNotFound("zenVertex")
        }
        guard let fragmentFn = library.makeFunction(name: "zenFragment") else {
            throw MetalPipelineError.functionNotFound("zenFragment")
        }

        let previewDesc = MTLRenderPipelineDescriptor()
        previewDesc.label = "KaresansuiPreviewBGRA8"
        previewDesc.vertexFunction = vertexFn
        previewDesc.fragmentFunction = fragmentFn
        previewDesc.colorAttachments[0].pixelFormat = .bgra8Unorm

        let exportDesc = MTLRenderPipelineDescriptor()
        exportDesc.label = "KaresansuiExportRGBA16F"
        exportDesc.vertexFunction = vertexFn
        exportDesc.fragmentFunction = fragmentFn
        exportDesc.colorAttachments[0].pixelFormat = .rgba16Float

        do {
            self.previewPipeline = try resolvedDevice.makeRenderPipelineState(descriptor: previewDesc)
            self.exportPipeline = try resolvedDevice.makeRenderPipelineState(descriptor: exportDesc)
        } catch {
            throw MetalPipelineError.pipelineCreationFailed(error.localizedDescription)
        }

        self.device = resolvedDevice
        self.commandQueue = queue
    }

    public func encodePreviewFrame(
        uniforms: KSSceneUniforms,
        passDescriptor: MTLRenderPassDescriptor,
        drawable: any MTLDrawable
    ) {
        guard
            let commandBuffer = commandQueue.makeCommandBuffer(),
            let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDescriptor)
        else {
            return
        }

        var localUniforms = uniforms
        encoder.setRenderPipelineState(previewPipeline)
        encoder.setFragmentBytes(
            &localUniforms,
            length: MemoryLayout<KSSceneUniforms>.stride,
            index: Int(KS_BUFFER_INDEX_UNIFORMS.rawValue)
        )
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    public func renderCGImage16(uniforms: KSSceneUniforms) throws -> CGImage {
        let width = max(16, Int(uniforms.resolution.x.rounded()))
        let height = max(16, Int(uniforms.resolution.y.rounded()))
        let texture = try renderTilesToSharedTexture(uniforms: uniforms, width: width, height: height)
        let rgba16 = LosslessPNG16Writer.extractRGBA16(from: texture, width: width, height: height)
        return try LosslessPNG16Writer.makeCGImage16(rgba16: rgba16, width: width, height: height)
    }

    public func exportLossless16BitPNG(uniforms: KSSceneUniforms, to outputURL: URL) throws {
        let cgImage = try renderCGImage16(uniforms: uniforms)
        let parentDir = outputURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)
        try LosslessPNG16Writer.writePNG(cgImage: cgImage, to: outputURL)
    }

    private func renderTilesToSharedTexture(
        uniforms: KSSceneUniforms,
        width: Int,
        height: Int
    ) throws -> any MTLTexture {
        let texDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba16Float,
            width: width,
            height: height,
            mipmapped: false
        )
        texDesc.usage = [.renderTarget, .shaderRead]
        texDesc.storageMode = .shared

        guard let texture = device.makeTexture(descriptor: texDesc) else {
            throw MetalPipelineError.textureAllocationFailed(width, height)
        }

        let tileCount = (width * height) >= 8_000_000 ? 8 : 4
        let rowsPerTile = (height + tileCount - 1) / tileCount

        for tileIdx in 0..<tileCount {
            let yStart = tileIdx * rowsPerTile
            if yStart >= height { break }
            let spec = TileRenderSpec(
                width: width,
                height: height,
                yStart: yStart,
                tileHeight: min(rowsPerTile, height - yStart),
                clearFirst: tileIdx == 0
            )
            try encodeSingleExportTile(uniforms: uniforms, into: texture, spec: spec)
        }
        return texture
    }

    private func encodeSingleExportTile(
        uniforms: KSSceneUniforms,
        into texture: any MTLTexture,
        spec: TileRenderSpec
    ) throws {
        let passDesc = MTLRenderPassDescriptor()
        passDesc.colorAttachments[0].texture = texture
        passDesc.colorAttachments[0].loadAction = spec.clearFirst ? .clear : .load
        passDesc.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        passDesc.colorAttachments[0].storeAction = .store

        guard
            let commandBuffer = commandQueue.makeCommandBuffer(),
            let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDesc)
        else {
            throw MetalPipelineError.commandBufferFailed("Unable to allocate tile command encoder.")
        }

        var localUniforms = uniforms
        encoder.setRenderPipelineState(exportPipeline)
        encoder.setViewport(MTLViewport(
            originX: 0,
            originY: 0,
            width: Double(spec.width),
            height: Double(spec.height),
            znear: 0.0,
            zfar: 1.0
        ))
        encoder.setScissorRect(
            MTLScissorRect(x: 0, y: spec.yStart, width: spec.width, height: spec.tileHeight)
        )
        encoder.setFragmentBytes(
            &localUniforms,
            length: MemoryLayout<KSSceneUniforms>.stride,
            index: Int(KS_BUFFER_INDEX_UNIFORMS.rawValue)
        )
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        if let gpuErr = commandBuffer.error {
            throw MetalPipelineError.commandBufferFailed(gpuErr.localizedDescription)
        }
    }

    /// Crash-proof embedded Metal shader compilation:
    /// Compiles directly from `EmbeddedShaderSource.metalSource` via `device.makeLibrary(source:options: nil)`
    /// inside a `do/catch` block so missing `.metallib` or SwiftPM `Bundle.module` paths can never crash.
    private static func loadShaderLibrarySafely(device: any MTLDevice) throws -> any MTLLibrary {
        do {
            return try device.makeLibrary(source: EmbeddedShaderSource.metalSource, options: nil)
        } catch {
            fputs("[Karesansui Metal] Embedded shader compilation error: \(error)\n", stderr)
            throw MetalPipelineError.pipelineCreationFailed(error.localizedDescription)
        }
    }
}

private enum LosslessPNG16Writer {
    static func extractRGBA16(from texture: any MTLTexture, width: Int, height: Int) -> [UInt16] {
        let channelCount = width * height * 4
        var halfBuffer = [UInt16](repeating: 0, count: channelCount)
        halfBuffer.withUnsafeMutableBytes { rawPtr in
            guard let baseAddress = rawPtr.baseAddress else { return }
            texture.getBytes(
                baseAddress,
                bytesPerRow: width * 8,
                from: MTLRegionMake2D(0, 0, width, height),
                mipmapLevel: 0
            )
        }

        var rgba16 = [UInt16](repeating: 65_535, count: channelCount)
        for idx in stride(from: 0, to: channelCount, by: 4) {
            rgba16[idx] = halfBitsToUInt16(halfBuffer[idx])
            rgba16[idx + 1] = halfBitsToUInt16(halfBuffer[idx + 1])
            rgba16[idx + 2] = halfBitsToUInt16(halfBuffer[idx + 2])
            rgba16[idx + 3] = 65_535
        }
        return rgba16
    }

    @inline(__always)
    static func halfBitsToUInt16(_ bits: UInt16) -> UInt16 {
        #if arch(arm64)
        let val = Float(Float16(bitPattern: bits))
        #else
        let val = Float(bits) / 65_535.0
        #endif
        if val.isNaN || val <= 0.0 { return 0 }
        if val >= 1.0 { return 65_535 }
        return UInt16(val * 65_535.0 + 0.5)
    }

    static func makeCGImage16(rgba16: [UInt16], width: Int, height: Int) throws -> CGImage {
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw MetalPipelineError.pngEncodingFailed("sRGB color space unavailable.")
        }
        let bytesPerRow = width * 4 * MemoryLayout<UInt16>.size
        let data = rgba16.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData) else {
            throw MetalPipelineError.pngEncodingFailed("CGDataProvider creation failed.")
        }

        let bitmapInfo = CGBitmapInfo(
            rawValue: CGBitmapInfo.byteOrder16Little.rawValue | CGImageAlphaInfo.noneSkipLast.rawValue
        )
        guard let cgImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 16,
            bitsPerPixel: 64,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        ) else {
            throw MetalPipelineError.pngEncodingFailed("CGImage creation failed.")
        }
        return cgImage
    }

    static func writePNG(cgImage: CGImage, to outputURL: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            "public.png" as CFString,
            1,
            nil
        ) else {
            throw MetalPipelineError.pngEncodingFailed("CGImageDestination creation failed.")
        }

        let props: [CFString: Any] = [
            kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGInterlaceType: 0]
        ]
        CGImageDestinationAddImage(destination, cgImage, props as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw MetalPipelineError.pngEncodingFailed("CGImageDestinationFinalize failed.")
        }
    }
}
