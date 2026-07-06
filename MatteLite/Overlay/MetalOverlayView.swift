import AppKit
import QuartzCore

/// An `NSView` backed by a `CAMetalLayer` that hosts the matte renderer.
/// Redraws only on meaningful events (size/scale change, parameter update).
final class MetalOverlayView: NSView {
    private let renderer: MetalRenderer

    private var metalLayer: CAMetalLayer {
        // Safe: `makeBackingLayer()` always returns a CAMetalLayer.
        layer as! CAMetalLayer
    }

    init(renderer: MetalRenderer) {
        self.renderer = renderer
        super.init(frame: .zero)
        wantsLayer = true
        // The layer is fully Metal-driven; AppKit should never redraw it itself.
        layerContentsRedrawPolicy = .never
    }

    required init?(coder: NSCoder) { nil }

    override func makeBackingLayer() -> CALayer {
        let layer = CAMetalLayer()
        layer.device = renderer.device
        layer.pixelFormat = .bgra8Unorm
        layer.isOpaque = false
        layer.framebufferOnly = true
        layer.presentsWithTransaction = false
        // The overlay is static between parameter changes (no animation), so we
        // don't need triple buffering. Cap the drawable pool at the minimum to
        // roughly halve the fullscreen GPU memory this layer holds.
        layer.maximumDrawableCount = 2
        return layer
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateDrawableSize()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateDrawableSize()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateDrawableSize()
    }

    /// Keep the drawable in sync with the view's physical pixel size, then redraw.
    private func updateDrawableSize() {
        let scale = window?.backingScaleFactor ?? layer?.contentsScale ?? 2.0
        metalLayer.contentsScale = scale

        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        guard size.width > 0, size.height > 0 else { return }

        if metalLayer.drawableSize != size {
            metalLayer.drawableSize = size
        }
        render()
    }

    /// Push new parameters and redraw a single frame.
    func update(parameters: RenderParameters) {
        renderer.parameters = parameters
        render()
    }

    func render() {
        renderer.render(in: metalLayer)
    }
}
