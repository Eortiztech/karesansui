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
            return "Failed to allocate \(width)x\(height) shared Metal texture."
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

/// Startup-cached Metal render pipelines tuned for Apple Silicon M1+ 16 GB unified memory.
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

    /// Low-memory 8-bit sRGB keyframe render for multi-frame Dynamic .heic sequences on 16 GB M1 systems.
    public func renderCGImage8ForHEIC(uniforms: KSSceneUniforms) throws -> CGImage {
        let width = max(16, Int(uniforms.resolution.x.rounded()))
        let height = max(16, Int(uniforms.resolution.y.rounded()))
        let texture = try renderTilesToSharedTexture(
            uniforms: uniforms,
            width: width,
            height: height,
            pixelFormat: .bgra8Unorm,
            pipeline: previewPipeline
        )
        return try LosslessPNG16Writer.makeCGImage8FromBGRA(texture: texture, width: width, height: height)
    }

    /// Lossless 16-bit per channel render using 64-row streaming strip conversion (saves >160 MB RAM at 5K/6K).
    public func renderCGImage16(uniforms: KSSceneUniforms) throws -> CGImage {
        let width = max(16, Int(uniforms.resolution.x.rounded()))
        let height = max(16, Int(uniforms.resolution.y.rounded()))
        let texture = try renderTilesToSharedTexture(
            uniforms: uniforms,
            width: width,
            height: height,
            pixelFormat: .rgba16Float,
            pipeline: exportPipeline
        )
        let rgba16 = LosslessPNG16Writer.extractRGBA16Streaming(from: texture, width: width, height: height)
        return try LosslessPNG16Writer.makeCGImage16(rgba16: rgba16, width: width, height: height)
    }

    public func exportLossless16BitPNG(uniforms: KSSceneUniforms, to outputURL: URL) throws {
        try autoreleasepool {
            let cgImage = try renderCGImage16(uniforms: uniforms)
            let parentDir = outputURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)
            try LosslessPNG16Writer.writePNG(cgImage: cgImage, to: outputURL)
        }
    }

    private func renderTilesToSharedTexture(
        uniforms: KSSceneUniforms,
        width: Int,
        height: Int,
        pixelFormat: MTLPixelFormat,
        pipeline: any MTLRenderPipelineState
    ) throws -> any MTLTexture {
        let texDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: pixelFormat,
            width: width,
            height: height,
            mipmapped: false
        )
        texDesc.usage = [.renderTarget]
        texDesc.storageMode = .shared

        guard let texture = device.makeTexture(descriptor: texDesc) else {
            throw MetalPipelineError.textureAllocationFailed(width, height)
        }

        let tileCount = (width * height) >= 6_000_000 ? 8 : 4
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
            try encodeSingleExportTile(uniforms: uniforms, into: texture, pipeline: pipeline, spec: spec)
        }
        return texture
    }

    private func encodeSingleExportTile(
        uniforms: KSSceneUniforms,
        into texture: any MTLTexture,
        pipeline: any MTLRenderPipelineState,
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
        encoder.setRenderPipelineState(pipeline)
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
    static func extractRGBA16Streaming(from texture: any MTLTexture, width: Int, height: Int) -> Data {
        let totalUInt16s = width * height * 4
        var outData = Data(count: totalUInt16s * MemoryLayout<UInt16>.size)
        let stripRows = 64
        var stripHalf = [UInt16](repeating: 0, count: width * stripRows * 4)

        outData.withUnsafeMutableBytes { outRaw in
            guard let outBase = outRaw.bindMemory(to: UInt16.self).baseAddress else { return }
            for rowStart in stride(from: 0, to: height, by: stripRows) {
                let rowsNow = min(stripRows, height - rowStart)
                let countNow = width * rowsNow * 4
                stripHalf.withUnsafeMutableBytes { stripRaw in
                    guard let stripPtr = stripRaw.baseAddress else { return }
                    texture.getBytes(
                        stripPtr,
                        bytesPerRow: width * 8,
                        from: MTLRegionMake2D(0, rowStart, width, rowsNow),
                        mipmapLevel: 0
                    )
                }
                let dstOffset = rowStart * width * 4
                for idx in stride(from: 0, to: countNow, by: 4) {
                    outBase[dstOffset + idx] = halfBitsToUInt16(stripHalf[idx])
                    outBase[dstOffset + idx + 1] = halfBitsToUInt16(stripHalf[idx + 1])
                    outBase[dstOffset + idx + 2] = halfBitsToUInt16(stripHalf[idx + 2])
                    outBase[dstOffset + idx + 3] = 65_535
                }
            }
        }
        return outData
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

    static func makeCGImage8FromBGRA(texture: any MTLTexture, width: Int, height: Int) throws -> CGImage {
        let bytesPerRow = width * 4
        var bgraData = Data(count: bytesPerRow * height)
        bgraData.withUnsafeMutableBytes { rawPtr in
            guard let base = rawPtr.baseAddress else { return }
            texture.getBytes(
                base,
                bytesPerRow: bytesPerRow,
                from: MTLRegionMake2D(0, 0, width, height),
                mipmapLevel: 0
            )
        }
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let provider = CGDataProvider(data: bgraData as CFData) else {
            throw MetalPipelineError.pngEncodingFailed("sRGB provider creation failed.")
        }
        let bitmapInfo = CGBitmapInfo(
            rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue
        )
        guard let cgImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        ) else {
            throw MetalPipelineError.pngEncodingFailed("8-bit CGImage creation failed.")
        }
        return cgImage
    }

    static func makeCGImage16(rgba16: Data, width: Int, height: Int) throws -> CGImage {
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw MetalPipelineError.pngEncodingFailed("sRGB color space unavailable.")
        }
        let bytesPerRow = width * 4 * MemoryLayout<UInt16>.size
        guard let provider = CGDataProvider(data: rgba16 as CFData) else {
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
