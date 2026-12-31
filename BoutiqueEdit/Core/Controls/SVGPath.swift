import SwiftUI

/// Reads the path data (`d` attribute) of an SVG path into a SwiftUI `Path`.
/// Supported commands: M, L, H, V, C, Q, Z (absolute and relative), which is all the icon graphics need.
enum SVGPath {
    static func parse(_ data: String) -> Path {
        let tokens = tokenize(data)
        var path = Path()
        var index = 0
        var command: Character = "M"
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero

        func number() -> CGFloat {
            defer { index += 1 }
            guard index < tokens.count, let value = Double(tokens[index]) else { return 0 }
            return CGFloat(value)
        }

        while index < tokens.count {
            if let first = tokens[index].first, first.isLetter {
                command = first
                index += 1
            }
            let relative = command.isLowercase
            let origin = relative ? current : .zero
            switch command.uppercased() {
            case "M":
                current = CGPoint(x: origin.x + number(), y: origin.y + number())
                subpathStart = current
                path.move(to: current)
                command = relative ? "l" : "L"   // further pairs after M are line segments
            case "L":
                current = CGPoint(x: origin.x + number(), y: origin.y + number())
                path.addLine(to: current)
            case "H":
                current = CGPoint(x: origin.x + number(), y: current.y)
                path.addLine(to: current)
            case "V":
                current = CGPoint(x: current.x, y: origin.y + number())
                path.addLine(to: current)
            case "C":
                let control1 = CGPoint(x: origin.x + number(), y: origin.y + number())
                let control2 = CGPoint(x: origin.x + number(), y: origin.y + number())
                current = CGPoint(x: origin.x + number(), y: origin.y + number())
                path.addCurve(to: current, control1: control1, control2: control2)
            case "Q":
                let control = CGPoint(x: origin.x + number(), y: origin.y + number())
                current = CGPoint(x: origin.x + number(), y: origin.y + number())
                path.addQuadCurve(to: current, control: control)
            case "Z":
                path.closeSubpath()
                current = subpathStart
            default:
                index += 1   // unknown command: skip
            }
        }
        return path
    }

    /// Splits the data into commands (single letters) and numbers.
    private static func tokenize(_ data: String) -> [String] {
        var tokens: [String] = []
        var number = ""
        func flush() {
            if !number.isEmpty {
                tokens.append(number)
                number = ""
            }
        }
        for character in data {
            if character.isLetter {
                flush()
                tokens.append(String(character))
            } else if character == "-" {
                flush()
                number = "-"
            } else if character == "," || character.isWhitespace {
                flush()
            } else {
                number.append(character)
            }
        }
        flush()
        return tokens
    }
}
