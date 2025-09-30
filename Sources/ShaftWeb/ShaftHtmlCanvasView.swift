import JavaScriptKit
import Shaft
import SwiftMath

/// Native view implementation that renders to an HTML canvas element using Canvas 2D API
public class ShaftCanvasView: Shaft.NativeView {
    public init(viewID: Int, canvasElement: JSValue, onMetricsChanged: ((ShaftCanvasView) -> Void)?)
    {
        self.viewID = viewID
        self.canvasElement = canvasElement
        self.onMetricsChanged = onMetricsChanged
        setupResizeObserver()
    }

    public let viewID: Int

    private var destroyed = false

    public var devicePixelRatio: Float {
        Float(JSObject.global.window.devicePixelRatio.number!)
    }

    public var canvasElement: JSValue

    /// Callback invoked when canvas size changes
    public var onMetricsChanged: ((ShaftCanvasView) -> Void)?

    private var resizeObserver: JSValue?
    private var resizeObserverClosure: JSClosure?

    public var physicalSize: Shaft.ISize {
        if isDestroyed {
            return .zero
        }
        let width = canvasElement.width.number!
        let height = canvasElement.height.number!
        return Shaft.ISize(Int(width), Int(height))
    }

    lazy private var context = canvasElement.getContext("2d")
    lazy private var canvas = Canvas2DCanvas(context)

    public func render(_ layerTree: Shaft.LayerTree) {
        if isDestroyed {
            return
        }

        let _ = context.setTransform(1, 0, 0, 1, 0, 0)
        let _ = context.clearRect(0, 0, canvasElement.width, canvasElement.height)

        layerTree.paint(
            context: LayerPaintContext(canvas: canvas)
        )
    }

    // Text input implementation
    private var textInputElement: JSValue?

    private func ensureTextInputElement() -> JSValue {
        if let input = textInputElement {
            return input
        }

        let document = JSObject.global.document
        let input = document.createElement("input")

        // Style the input to be transparent and positioned over the canvas
        let style = input.object!.style
        style.position = "absolute"
        style.left = "0px"
        style.top = "0px"
        style.width = "1px"
        style.height = "1px"
        style.opacity = "0"
        style.border = "none"
        style.outline = "none"
        style.background = "transparent"
        style.color = "transparent"
        style.pointerEvents = "none"
        style.fontSize = "16px"  // Prevent zoom on iOS
        style.zIndex = "1000"

        // Get canvas position to position input relative to it
        let canvasRect = canvasElement.getBoundingClientRect()
        style.left = .string("\(canvasRect.left.number!)px")
        style.top = .string("\(canvasRect.top.number!)px")

        _ = input.addEventListener("input", JSClosure(inputHandler))
        _ = input.addEventListener("compositionstart", JSClosure(compositionStartHandler))
        _ = input.addEventListener("compositionupdate", JSClosure(compositionUpdateHandler))
        _ = input.addEventListener("compositionend", JSClosure(compositionEndHandler))

        // Notify when input is closed
        _ = input.addEventListener("blur", JSClosure(inputClosedHandler))

        textInputElement = input

        /// Append text input to canvas parent for better DOM structure containment
        let parentElement = canvasElement.parentElement.jsValue
        let _ = parentElement.appendChild(input)

        return input
    }

    public func startTextInput() {
        let inputElement = ensureTextInputElement()

        // Append to document and focus
        let _ = inputElement.focus()
    }

    public func stopTextInput() {
        guard textInputActive, let input = textInputElement else { return }

        // Remove from DOM
        _ = input.remove()

        // Clear references
        textInputElement = nil
    }

    private func inputHandler(input: [JSValue]) -> JSValue {
        guard let input = textInputElement else {
            return JSValue.undefined
        }

        if _isComposing {
            return JSValue.undefined
        }

        let text = String(input.value.string ?? "")
        self.onTextEditing?(
            TextEditingDeltaCommit(
                text: text
            )
        )

        input.value = ""

        return JSValue.undefined
    }

    private func inputClosedHandler(input: [JSValue]) -> JSValue {
        self.onTextInputClosed?()
        return JSValue.undefined
    }

    private var _isComposing = false

    private func compositionStartHandler(input: [JSValue]) -> JSValue {
        _isComposing = true
        return JSValue.undefined
    }

    private func compositionUpdateHandler(args: [JSValue]) -> JSValue {
        let text = String(args[0].data.string ?? "")
        self.onTextEditing?(
            TextEditingDeltaComposing(
                text: text,
                range: .init(
                    start: .init(utf16Offset: 0), end: .init(utf16Offset: text.count),
                ),
            ),
        )

        return JSValue.undefined
    }

    private func compositionEndHandler(args: [JSValue]) -> JSValue {
        let text = String(args[0].data.string ?? "")
        self.onTextComposed?(text)
        self.onTextEditing?(
            TextEditingDeltaCommit(text: text)
        )
        _isComposing = false
        return JSValue.undefined
    }

    private var _lastEditableSize: Shaft.Size?
    private var _lastEditableTransform: Matrix4x4f?

    public func setComposingRect(_ rect: Shaft.Rect) {
        // guard let input = textInputElement else { return }

        // guard let editableTransform = _lastEditableTransform else {
        //     return
        // }

        // // Get canvas position in the viewport
        // let canvasRect = canvasElement.getBoundingClientRect()
        // let canvasLeft = canvasRect.left.number!
        // let canvasTop = canvasRect.top.number!

        // // Position input element at the composing rect location
        // let style = input.object!.style
        // style.left = .string("\(canvasLeft + Double(rect.left))px")
        // style.top = .string("\(canvasTop + Double(rect.top))px")
        // style.width = .string("\(max(1, Double(rect.width)))px")
        // style.height = .string("\(max(1, Double(rect.height)))px")
    }

    public func setEditableSizeAndTransform(_ size: Shaft.Size, _ transform: SwiftMath.Matrix4x4f) {
        guard let input = textInputElement else { return }

        let style = input.object!.style

        // Apply size
        style.width = .string("\(max(1, Double(size.width)))px")
        style.height = .string("\(max(1, Double(size.height)))px")

        // Apply CSS transform matrix
        // CSS matrix3d takes the 16 values in column-major order
        let m = transform
        style.transform =
            .string(
                "matrix3d(\(m[0,0]), \(m[0,1]), \(m[0,2]), \(m[0,3]), \(m[1,0]), \(m[1,1]), \(m[1,2]), \(m[1,3]), \(m[2,0]), \(m[2,1]), \(m[2,2]), \(m[2,3]), \(m[3,0]), \(m[3,1]), \(m[3,2]), \(m[3,3]))"
            )
    }

    public var textInputActive: Bool {
        return textInputElement != nil && JSObject.global.document.activeElement == textInputElement
    }

    public var isDestroyed: Bool { destroyed }

    func markDestroyed() {
        destroyed = true
        stopTextInput()  // Clean up text input when view is destroyed
        cleanupResizeObserver()  // Clean up resize observer
    }

    /// Sets up ResizeObserver to monitor canvas size changes
    private func setupResizeObserver() {
        let closure = JSClosure { [weak self] entries in
            print("resizeObserverClosure")

            guard let self = self else { return .undefined }

            // Check if size actually changed to avoid unnecessary callbacks
            if !self.isDestroyed {
                self.onMetricsChanged?(self)
            }

            return .undefined
        }

        resizeObserverClosure = closure

        // Create ResizeObserver instance
        let ResizeObserver = JSObject.global.ResizeObserver.function!
        resizeObserver = ResizeObserver.new(closure).jsValue

        // Start observing the canvas element
        _ = resizeObserver?.observe(canvasElement)
    }

    /// Cleans up the ResizeObserver
    private func cleanupResizeObserver() {
        if let observer = resizeObserver {
            _ = observer.disconnect()
            resizeObserver = nil
        }
        resizeObserverClosure = nil
    }

    public var onTextEditing: Shaft.TextEditingCallback?

    public var onTextComposed: Shaft.TextComposedCallback?

    public var onTextInputClosed: Shaft.VoidCallback?

    public var title: String {
        get { "" }
        set {}
    }
}

/// Canvas implementation that delegates drawing operations to HTML Canvas 2D rendering context
class Canvas2DCanvas: Canvas {
    func rotate(_ radians: Float) {
        let _ = renderingContext2D.rotate(Double(radians))
    }

    public init(_ renderingContext2D: JSValue) {
        self.renderingContext2D = renderingContext2D
        let _ = JSObject.global.console.log(renderingContext2D)
    }

    public var renderingContext2D: JSValue

    private var saveCount = 0

    func applyPaint(_ paint: Shaft.Paint) {
        renderingContext2D.strokeStyle = .string(paint.color.toCSS())
        renderingContext2D.fillStyle = .string(paint.color.toCSS())
        renderingContext2D.lineWidth = .number(Double(paint.strokeWidth))
        renderingContext2D.filter = .string(paint.maskFilter?.toCSS() ?? "")
    }

    func getSaveCount() -> Int {
        saveCount
    }

    func save() {
        saveCount += 1
        let _ = renderingContext2D.save()
    }

    func saveLayer(_ bounds: Shaft.Rect, paint: Shaft.Paint?) {
        saveCount += 1
        save()
    }

    func restore() {
        saveCount -= 1
        let _ = renderingContext2D.restore()
        cachedLastCssFont = nil
    }

    func translate(_ dx: Float, _ dy: Float) {
        let _ = renderingContext2D.translate(dx, dy)
    }

    func scale(_ sx: Float, _ sy: Float) {
        let _ = renderingContext2D.scale(sx, sy)
    }

    func transform(_ transform: SwiftMath.Matrix4x4f) {
        let _ = renderingContext2D.transform(
            transform[0, 0],
            transform[1, 0],
            transform[0, 1],
            transform[1, 1],
            transform[0, 3],
            transform[1, 3]
        )
    }

    func clipRect(_ rect: Shaft.Rect, _ clipOp: Shaft.ClipOp, _ doAntiAlias: Bool) {
        let _ = renderingContext2D.beginPath()
        let _ = renderingContext2D.rect(rect.left, rect.top, rect.width, rect.height)
        let _ = renderingContext2D.clip()
    }

    func clipRRect(_ rrect: Shaft.RRect, _ doAntiAlias: Bool) {
        // let _ = renderingContext2D.beginPath()
        // let _ = renderingContext2D.clip()
        mark("not implemented")
    }

    func drawLine(_ p0: Shaft.Offset, _ p1: Shaft.Offset, _ paint: Shaft.Paint) {
        applyPaint(paint)

        let _ = renderingContext2D.beginPath()
        let _ = renderingContext2D.moveTo(p0.dx, p0.dy)
        let _ = renderingContext2D.lineTo(p1.dx, p1.dy)
        let _ = renderingContext2D.stroke()
    }

    func drawRect(_ rect: Shaft.Rect, _ paint: Shaft.Paint) {
        applyPaint(paint)

        if paint.style == .fill {
            let _ = renderingContext2D.fillRect(rect.left, rect.top, rect.width, rect.height)
        } else {
            let _ = renderingContext2D.strokeRect(rect.left, rect.top, rect.width, rect.height)
        }
    }

    func drawRRect(_ rrect: Shaft.RRect, _ paint: Shaft.Paint) {
        applyPaint(paint)

        let _ = renderingContext2D.beginPath()
        let _ = renderingContext2D.moveTo(rrect.left + rrect.tlRadiusX, rrect.top)
        let _ = renderingContext2D.lineTo(rrect.right - rrect.trRadiusX, rrect.top)
        let _ = renderingContext2D.arcTo(
            rrect.right,
            rrect.top,
            rrect.right,
            rrect.top + rrect.trRadiusY,
            rrect.trRadiusX
        )
        let _ = renderingContext2D.lineTo(rrect.right, rrect.bottom - rrect.brRadiusY)
        let _ = renderingContext2D.arcTo(
            rrect.right,
            rrect.bottom,
            rrect.right - rrect.brRadiusX,
            rrect.bottom,
            rrect.brRadiusY
        )
        let _ = renderingContext2D.lineTo(rrect.left + rrect.blRadiusX, rrect.bottom)
        let _ = renderingContext2D.arcTo(
            rrect.left,
            rrect.bottom,
            rrect.left,
            rrect.bottom - rrect.blRadiusY,
            rrect.blRadiusX
        )
        let _ = renderingContext2D.lineTo(rrect.left, rrect.top + rrect.tlRadiusY)
        let _ = renderingContext2D.arcTo(
            rrect.left,
            rrect.top,
            rrect.left + rrect.tlRadiusX,
            rrect.top,
            rrect.tlRadiusY
        )

        if paint.style == .fill {
            let _ = renderingContext2D.fill()
        } else {
            let _ = renderingContext2D.stroke()
        }

    }

    func drawDRRect(_ outer: Shaft.RRect, _ inner: Shaft.RRect, _ paint: Shaft.Paint) {
        applyPaint(paint)

        let _ = renderingContext2D.beginPath()

        // Draw outer rounded rectangle (clockwise)
        let _ = renderingContext2D.moveTo(outer.left + outer.tlRadiusX, outer.top)
        let _ = renderingContext2D.lineTo(outer.right - outer.trRadiusX, outer.top)
        let _ = renderingContext2D.arcTo(
            outer.right,
            outer.top,
            outer.right,
            outer.top + outer.trRadiusY,
            outer.trRadiusX
        )
        let _ = renderingContext2D.lineTo(outer.right, outer.bottom - outer.brRadiusY)
        let _ = renderingContext2D.arcTo(
            outer.right,
            outer.bottom,
            outer.right - outer.brRadiusX,
            outer.bottom,
            outer.brRadiusY
        )
        let _ = renderingContext2D.lineTo(outer.left + outer.blRadiusX, outer.bottom)
        let _ = renderingContext2D.arcTo(
            outer.left,
            outer.bottom,
            outer.left,
            outer.bottom - outer.blRadiusY,
            outer.blRadiusX
        )
        let _ = renderingContext2D.lineTo(outer.left, outer.top + outer.tlRadiusY)
        let _ = renderingContext2D.arcTo(
            outer.left,
            outer.top,
            outer.left + outer.tlRadiusX,
            outer.top,
            outer.tlRadiusY
        )
        let _ = renderingContext2D.closePath()

        // Draw inner rounded rectangle (counter-clockwise to create hole)
        let _ = renderingContext2D.moveTo(inner.left + inner.tlRadiusX, inner.top)
        let _ = renderingContext2D.arcTo(
            inner.left,
            inner.top,
            inner.left,
            inner.top + inner.tlRadiusY,
            inner.tlRadiusX
        )
        let _ = renderingContext2D.lineTo(inner.left, inner.bottom - inner.blRadiusY)
        let _ = renderingContext2D.arcTo(
            inner.left,
            inner.bottom,
            inner.left + inner.blRadiusX,
            inner.bottom,
            inner.blRadiusY
        )
        let _ = renderingContext2D.lineTo(inner.right - inner.brRadiusX, inner.bottom)
        let _ = renderingContext2D.arcTo(
            inner.right,
            inner.bottom,
            inner.right,
            inner.bottom - inner.brRadiusY,
            inner.brRadiusX
        )
        let _ = renderingContext2D.lineTo(inner.right, inner.top + inner.trRadiusY)
        let _ = renderingContext2D.arcTo(
            inner.right,
            inner.top,
            inner.right - inner.trRadiusX,
            inner.top,
            inner.trRadiusY
        )
        let _ = renderingContext2D.closePath()

        if paint.style == .fill {
            // Use evenodd fill rule to create the hole effect
            let _ = renderingContext2D.fill("evenodd")
        } else {
            let _ = renderingContext2D.stroke()
        }
    }

    func drawCircle(_ center: Shaft.Offset, _ radius: Float, _ paint: Shaft.Paint) {
        applyPaint(paint)
        let _ = renderingContext2D.beginPath()
        let _ = renderingContext2D.arc(center.dx, center.dy, radius, 0, 2 * Double.pi)
        let _ = renderingContext2D.stroke()
    }

    func drawPath(_ path: any Shaft.Path, _ paint: Shaft.Paint) {
        mark("not implemented")
    }

    func drawImage(_ image: any Shaft.NativeImage, _ offset: Shaft.Offset, _ paint: Shaft.Paint) {
        // let _ = renderingContext2D.drawImage(image, offset.dx, offset.dy)
    }

    func drawImageRect(
        _ image: any Shaft.NativeImage,
        _ src: Shaft.Rect,
        _ dst: Shaft.Rect,
        _ paint: Shaft.Paint
    ) {
        mark("not implemented")
    }

    func drawImageNine(
        _ image: any Shaft.NativeImage,
        _ center: Shaft.Rect,
        _ dst: Shaft.Rect,
        _ paint: Shaft.Paint
    ) {
        mark("not implemented")
    }

    func drawParagraph(_ paragraph: any Shaft.Paragraph, _ offset: Shaft.Offset) {
        guard let paragraph = paragraph as? CanvasParagraph else {
            return
        }

        paragraph.paint(self, offset)
    }

    func drawTextBlob(_ blob: any Shaft.TextBlob, _ offset: Shaft.Offset, _ paint: Shaft.Paint) {
        mark("not implemented")
    }

    func clear(color: Shaft.Color) {
        let canvas = renderingContext2D.canvas.object!
        let _ = renderingContext2D.clearRect(0, 0, canvas.width, canvas.height)
    }

    private var cachedLastCssFont: String?

    func setCssFont(_ cssFont: String, textDirection: Shaft.TextDirection) {
        let ctx = renderingContext2D
        ctx.direction = .string(textDirection == .ltr ? "ltr" : "rtl")

        if cssFont != cachedLastCssFont {
            ctx.font = .string(cssFont)
            cachedLastCssFont = cssFont
        }
    }

    /// Draws text to the canvas starting at coordinate ([x], [y]).
    ///
    /// The text is drawn starting at coordinates ([x], [y]). It uses the current
    /// font set by the most recent call to [setCssFont].
    func drawText(
        _ text: String,
        _ x: Float,
        _ y: Float,
        style: Shaft.PaintingStyle? = nil,
        shadows: [Shaft.Shadow]? = nil
    ) {
        let ctx = renderingContext2D

        if let shadows = shadows {
            let _ = ctx.save()
            for shadow in shadows {
                ctx.shadowColor = .string(shadow.color.toCSS())
                ctx.shadowBlur = .number(Double(shadow.blurRadius))
                ctx.shadowOffsetX = .number(Double(shadow.offset.dx))
                ctx.shadowOffsetY = .number(Double(shadow.offset.dy))

                if style == .stroke {
                    let _ = ctx.strokeText(text, x, y)
                } else {
                    let _ = ctx.fillText(text, x, y)
                }
            }
            let _ = ctx.restore()
        }

        if style == .stroke {
            let _ = ctx.strokeText(text, x, y)
        } else {
            let _ = ctx.fillText(text, x, y)
        }
    }
}

extension Shaft.Color {
    func toCSS() -> String {
        "rgba(\(red), \(green), \(blue), \(Double(alpha) / 255))"
    }
}

extension Shaft.MaskFilter {
    func toCSS() -> String {
        return "blur(\(sigma * 2)px)"
    }
}

private struct TextEditingDeltaReplace: Shaft.TextEditingDelta {
    public init(value: Shaft.TextEditingValue) {
        self.value = value
    }

    public let value: Shaft.TextEditingValue

    public func apply(to value: Shaft.TextEditingValue) -> Shaft.TextEditingValue {
        return self.value
    }
}
