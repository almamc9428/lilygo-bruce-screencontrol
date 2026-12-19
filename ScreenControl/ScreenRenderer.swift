import UIKit

/// Draws Bruce screen commands into a UIImage at the device's real resolution.
enum ScreenRenderer {
    static func render(_ commands: [BruceDrawCommand], fallbackSize: CGSize) -> UIImage {
        var size = fallbackSize
        if let info = commands.first(where: { $0.kind == .screenInfo }), info[0] > 0, info[1] > 0 {
            size = CGSize(width: info[0], height: info[1])
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { rc in
            let ctx = rc.cgContext
            UIColor.black.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            for c in commands { draw(c, in: ctx, size: size) }
        }
    }

    private static func color(_ v: Int) -> UIColor {
        let c = BruceProtocol.rgb(v)
        return UIColor(red: c.r, green: c.g, blue: c.b, alpha: 1)
    }

    private static func draw(_ c: BruceDrawCommand, in ctx: CGContext, size: CGSize) {
        let f = { (i: Int) in CGFloat(c[i]) }
        ctx.setLineWidth(1)
        switch c.kind {
        case .screenInfo, .drawImage:
            return // images live on the SD card and can't be shown remotely

        case .fillScreen:
            color(c[0]).setFill(); ctx.fill(CGRect(origin: .zero, size: size))

        case .drawRect:
            color(c[4]).setStroke(); ctx.stroke(CGRect(x: f(0) + 0.5, y: f(1) + 0.5, width: f(2) - 1, height: f(3) - 1))
        case .fillRect:
            color(c[4]).setFill(); ctx.fill(CGRect(x: f(0), y: f(1), width: f(2), height: f(3)))

        case .drawRoundRect, .fillRoundRect:
            let r = CGRect(x: f(0), y: f(1), width: f(2), height: f(3))
            let radius = max(0, min(f(4), r.width / 2, r.height / 2))
            if c.kind == .fillRoundRect {
                color(c[5]).setFill(); UIBezierPath(roundedRect: r, cornerRadius: radius).fill()
            } else {
                color(c[5]).setStroke()
                UIBezierPath(roundedRect: r.insetBy(dx: 0.5, dy: 0.5), cornerRadius: radius).stroke()
            }

        case .drawCircle, .fillCircle:
            let rr = f(2) + (c.kind == .fillCircle ? 0.5 : 0)
            let r = CGRect(x: f(0) + 0.5 - rr, y: f(1) + 0.5 - rr, width: rr * 2, height: rr * 2)
            if c.kind == .fillCircle { color(c[3]).setFill(); ctx.fillEllipse(in: r) }
            else { color(c[3]).setStroke(); ctx.strokeEllipse(in: r) }

        case .drawTriangle, .fillTriangle:
            let p = UIBezierPath()
            p.move(to: CGPoint(x: f(0), y: f(1)))
            p.addLine(to: CGPoint(x: f(2), y: f(3)))
            p.addLine(to: CGPoint(x: f(4), y: f(5)))
            p.close()
            if c.kind == .fillTriangle { color(c[6]).setFill(); p.fill() } else { color(c[6]).setStroke(); p.stroke() }

        case .drawEllipse, .fillEllipse:
            let rx = abs(f(2)), ry = abs(f(3))
            let r = CGRect(x: f(0) - rx, y: f(1) - ry, width: rx * 2, height: ry * 2)
            if c.kind == .fillEllipse { color(c[4]).setFill(); ctx.fillEllipse(in: r) }
            else { color(c[4]).setStroke(); ctx.strokeEllipse(in: r) }

        case .drawLine:
            color(c[4]).setStroke()
            ctx.move(to: CGPoint(x: f(0) + 0.5, y: f(1) + 0.5))
            ctx.addLine(to: CGPoint(x: f(2) + 0.5, y: f(3) + 0.5))
            ctx.strokePath()

        case .drawArc:
            // x, y, r, ir, startAngle, endAngle, fg, bg
            color(c[6]).setStroke()
            ctx.setLineWidth(max(1, f(2) - f(3)))
            let sa = (f(4) + 90) * .pi / 180, ea = (f(5) + 90) * .pi / 180
            let p = UIBezierPath(arcCenter: CGPoint(x: f(0), y: f(1)), radius: (f(2) + f(3)) / 2,
                                 startAngle: sa, endAngle: ea, clockwise: true)
            p.lineWidth = max(1, f(2) - f(3))
            p.stroke()

        case .drawWideLine:
            color(c[5]).setStroke()
            ctx.setLineWidth(max(1, f(4)))
            ctx.move(to: CGPoint(x: f(0), y: f(1)))
            ctx.addLine(to: CGPoint(x: f(2), y: f(3)))
            ctx.strokePath()

        case .drawCentreString, .drawRightString, .drawString, .print:
            drawText(c, in: ctx)

        case .drawPixel:
            color(c[2]).setFill(); ctx.fill(CGRect(x: f(0), y: f(1), width: 1, height: 1))
        case .drawFastVLine:
            color(c[3]).setFill(); ctx.fill(CGRect(x: f(0), y: f(1), width: 1, height: f(2)))
        case .drawFastHLine:
            color(c[3]).setFill(); ctx.fill(CGRect(x: f(0), y: f(1), width: f(2), height: 1))
        }
    }

    private static func drawText(_ c: BruceDrawCommand, in ctx: CGContext) {
        let text = c.text
        guard !text.isEmpty else { return }
        let size = CGFloat(max(1, c[2]))
        let charW = 6 * size, charH = 8 * size
        let w = CGFloat(text.count) * charW
        var x = CGFloat(c[0])
        if c.kind == .drawCentreString { x -= w / 2 }
        if c.kind == .drawRightString { x -= w }
        let y = CGFloat(c[1])

        if c[4] != c[3] { color(c[4]).setFill(); ctx.fill(CGRect(x: x, y: y, width: w, height: charH)) }

        let font = UIFont(name: "Menlo-Bold", size: charH) ?? .monospacedSystemFont(ofSize: charH, weight: .bold)
        let attr = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color(c[3])])
        let natural = attr.size()
        ctx.saveGState()
        ctx.translateBy(x: x, y: y - (natural.height - charH) / 2)
        if natural.width > 0 { ctx.scaleBy(x: w / natural.width, y: 1) }   // squeeze to Bruce's 6px font width
        attr.draw(at: .zero)
        ctx.restoreGState()
    }
}
