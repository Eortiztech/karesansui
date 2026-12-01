import AppEngine
@preconcurrency import AppKit
import ComputeMetal
@preconcurrency import MetalKit
import ShaderTypes
import SwiftUI

/// Event-driven AppKit MTKView host (0 W idle GPU on fanless M1 systems, capped Retina backing).
public struct MetalGardenView: NSViewRepresentable {
    public let pipeline: MetalPipeline?
    public let config: GardenConfig
    public let targetAspectRatio: CGFloat
    public let previewSamples: UInt32

    public init(
        pipeline: MetalPipeline?,
        config: GardenConfig,
        targetAspectRatio: CGFloat,
        previewSamples: UInt32 = 2
    ) {
        self.pipeline = pipeline
        self.config = config
        self.targetAspectRatio = targetAspectRatio
        self.previewSamples = previewSamples
    }

    public func makeCoordinator() -> RendererCoordinator {
        RendererCoordinator(
            pipeline: pipeline,
            config: config,
            aspectRatio: targetAspectRatio,
            samples: previewSamples
        )
    }

    public func makeNSView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = pipeline?.device ?? MTLCreateSystemDefaultDevice()
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = true
        view.preferredFramesPerSecond = 60
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        view.clearColor = MTLClearColor(red: 0.004, green: 0.005, blue: 0.004, alpha: 1.0)
        view.delegate = context.coordinator
        view.needsDisplay = true
        return view
    }

    public func updateNSView(_ nsView: MTKView, context: Context) {
        if nsView.device == nil, let dev = pipeline?.device {
            nsView.device = dev
        }
        let changed = context.coordinator.update(
            pipeline: pipeline,
            config: config,
            aspectRatio: targetAspectRatio,
            samples: previewSamples
        )
        if changed {
            nsView.needsDisplay = true
        }
    }

    @MainActor
    public final class RendererCoordinator: NSObject, MTKViewDelegate {
        private var pipeline: MetalPipeline?
        private var currentConfig: GardenConfig
        private var aspectRatio: CGFloat
        private var samples: UInt32

        init(
            pipeline: MetalPipeline?,
            config: GardenConfig,
            aspectRatio: CGFloat,
            samples: UInt32
        ) {
            self.pipeline = pipeline
            self.currentConfig = config
            self.aspectRatio = aspectRatio
            self.samples = samples
        }

        func update(
            pipeline newPipeline: MetalPipeline?,
            config: GardenConfig,
            aspectRatio newAspect: CGFloat,
            samples: UInt32
        ) -> Bool {
            let hadPipeline = (self.pipeline != nil)
            let hasNewPipeline = (newPipeline != nil)
            let sameState = (hadPipeline == hasNewPipeline)
                && (currentConfig == config)
                && (abs(aspectRatio - newAspect) < 0.0001)
                && (self.samples == samples)

            self.pipeline = newPipeline
            self.currentConfig = config
            self.aspectRatio = newAspect
            self.samples = samples
            return !sameState
        }

        public func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
            view.needsDisplay = true
        }

        public func draw(in view: MTKView) {
            guard view.drawableSize.width > 0, view.drawableSize.height <= 32_768,
                  view.drawableSize.height > 0 else {
                return
            }
            guard
                let activePipeline = pipeline,
                let passDesc = view.currentRenderPassDescriptor,
                let drawable = view.currentDrawable
            else {
                return
            }

            let drawW = Float(view.drawableSize.width)
            let drawH = Float(view.drawableSize.height)
            let uniforms = currentConfig.makeUniforms(
                width: drawW,
                height: drawH,
                samples: samples
            )
            activePipeline.encodePreviewFrame(
                uniforms: uniforms,
                passDescriptor: passDesc,
                drawable: drawable
            )
        }
    }
}
