import AppEngine
@preconcurrency import AppKit
import ComputeMetal
@preconcurrency import MetalKit
import ShaderTypes
import SwiftUI

/// Responsive 60/120fps AppKit MTKView host with aspect-ratio-accurate uniforms & gentle melodic note pulse.
public struct MetalGardenView: NSViewRepresentable {
    public let pipeline: MetalPipeline?
    public let config: GardenConfig
    public let targetAspectRatio: CGFloat
    public let previewSamples: UInt32
    public let notePulse: Float

    public init(
        pipeline: MetalPipeline?,
        config: GardenConfig,
        targetAspectRatio: CGFloat,
        previewSamples: UInt32 = 2,
        notePulse: Float = 0.0
    ) {
        self.pipeline = pipeline
        self.config = config
        self.targetAspectRatio = targetAspectRatio
        self.previewSamples = previewSamples
        self.notePulse = notePulse
    }

    public func makeCoordinator() -> RendererCoordinator {
        RendererCoordinator(
            pipeline: pipeline,
            config: config,
            aspectRatio: targetAspectRatio,
            samples: previewSamples,
            notePulse: notePulse
        )
    }

    public func makeNSView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = pipeline?.device ?? MTLCreateSystemDefaultDevice()
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = true
        view.preferredFramesPerSecond = 120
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
            samples: previewSamples,
            notePulse: notePulse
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
        private var notePulse: Float

        init(
            pipeline: MetalPipeline?,
            config: GardenConfig,
            aspectRatio: CGFloat,
            samples: UInt32,
            notePulse: Float
        ) {
            self.pipeline = pipeline
            self.currentConfig = config
            self.aspectRatio = aspectRatio
            self.samples = samples
            self.notePulse = notePulse
        }

        func update(
            pipeline newPipeline: MetalPipeline?,
            config: GardenConfig,
            aspectRatio newAspect: CGFloat,
            samples: UInt32,
            notePulse newPulse: Float
        ) -> Bool {
            let hadPipeline = (self.pipeline != nil)
            let hasNewPipeline = (newPipeline != nil)
            let sameState = (hadPipeline == hasNewPipeline)
                && (currentConfig == config)
                && (abs(aspectRatio - newAspect) < 0.0001)
                && (self.samples == samples)
                && (abs(self.notePulse - newPulse) < 0.004)

            self.pipeline = newPipeline
            self.currentConfig = config
            self.aspectRatio = newAspect
            self.samples = samples
            self.notePulse = newPulse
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
                samples: samples,
                notePulse: notePulse
            )
            activePipeline.encodePreviewFrame(
                uniforms: uniforms,
                passDescriptor: passDesc,
                drawable: drawable
            )
        }
    }
}
