import Foundation

/// One drawing command from Bruce's screen log (the same data the Bruce WebUI uses).
/// Packet layout: 0xAA, size, functionId, then big-endian 16-bit values, text at the end.
struct BruceDrawCommand: Equatable {
    enum Kind: UInt8 {
        case fillScreen = 0, drawRect, fillRect, drawRoundRect, fillRoundRect
        case drawCircle, fillCircle, drawTriangle, fillTriangle, drawEllipse, fillEllipse
        case drawLine, drawArc, drawWideLine
        case drawCentreString, drawRightString, drawString, print
        case drawImage, drawPixel, drawFastVLine, drawFastHLine
        case screenInfo = 99
    }

    let kind: Kind
    var values: [Int]      // numbers in the order Bruce sends them
    var text: String = ""

    subscript(_ i: Int) -> Int { i < values.count ? values[i] : 0 }
}

enum BruceProtocol {
    /// How many 16-bit numbers each command carries (text commands carry text after them).
    static func numberCount(for kind: BruceDrawCommand.Kind) -> Int {
        switch kind {
        case .fillScreen: return 1
        case .drawRect, .fillRect: return 5
        case .drawRoundRect, .fillRoundRect: return 6
        case .drawCircle, .fillCircle: return 4
        case .drawTriangle, .fillTriangle: return 7
        case .drawEllipse, .fillEllipse: return 5
        case .drawLine: return 5
        case .drawArc: return 8
        case .drawWideLine: return 7
        case .drawCentreString, .drawRightString, .drawString, .print: return 5
        case .drawImage: return 0
        case .drawPixel: return 3
        case .drawFastVLine, .drawFastHLine: return 4
        case .screenInfo: return 2   // + 1 byte rotation
        }
    }

    static func parse(_ data: [UInt8]) -> [BruceDrawCommand] {
        var out: [BruceDrawCommand] = []
        var o = 0
        while o + 3 <= data.count {
            guard data[o] == 0xAA else { o += 1; continue }
            let size = Int(data[o + 1])
            guard size >= 3, o + size <= data.count else { break }
            if let kind = BruceDrawCommand.Kind(rawValue: data[o + 2]) {
                let packet = Array(data[o..<(o + size)])
                out.append(decode(kind, packet))
            }
            o += size
        }
        return out
    }

    private static func decode(_ kind: BruceDrawCommand.Kind, _ p: [UInt8]) -> BruceDrawCommand {
        var values: [Int] = []
        var i = 3
        for _ in 0..<numberCount(for: kind) {
            guard i + 1 < p.count else { break }
            let raw = (Int(p[i]) << 8) | Int(p[i + 1])
            values.append(raw >= 0x8000 ? raw - 0x10000 : raw)
            i += 2
        }
        var cmd = BruceDrawCommand(kind: kind, values: values)
        switch kind {
        case .drawCentreString, .drawRightString, .drawString, .print:
            if i < p.count {
                cmd.text = String(decoding: p[i...], as: UTF8.self).replacingOccurrences(of: "\n", with: "")
            }
        case .screenInfo:
            if i < p.count { cmd.values.append(Int(p[i])) }
        default: break
        }
        return cmd
    }

    /// RGB565 -> 0...1 components
    static func rgb(_ c: Int) -> (r: Double, g: Double, b: Double) {
        let v = c & 0xFFFF
        return (Double((v >> 11) & 31) / 31, Double((v >> 5) & 63) / 63, Double(v & 31) / 31)
    }
}
