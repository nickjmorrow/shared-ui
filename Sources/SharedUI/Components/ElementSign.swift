import SwiftUI

/// An element's sign, as the look draws it: SF Symbols (triangle, diamond, star, moon), or the winter forms, drawn:
/// fire's ember, earth's evergreen sprig, air's snowflake, water's ice crystal (the same shapes as the winter plate
/// icons' top markers).
public struct ElementSign: View {
    let element: PlateElement
    let size: CGFloat
    @Environment(\.sharedLook) private var look

    public init(_ element: PlateElement, size: CGFloat) {
        self.element = element
        self.size = size
    }

    public var body: some View {
        if look.plate.signs == .winter {
            let shape = WinterSign(element: element)
            Group {
                if element == .fire {
                    shape.fill(.foreground)
                } else {
                    shape.stroke(.foreground, style: StrokeStyle(lineWidth: max(1, size * 0.1), lineCap: .round, lineJoin: .round))
                }
            }
            .frame(width: size, height: size)
        } else {
            Image(systemName: element.symbol).font(.drawing(size: size, weight: .semibold))
        }
    }
}

/// The winter signs in a unit square, the same points as plates.py's winter markers (a 12-unit box there).
public struct WinterSign: Shape {
    public let element: PlateElement
    public init(element: PlateElement) { self.element = element }

    public func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let o = CGPoint(x: rect.midX - s / 2, y: rect.midY - s / 2)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.x + x * s, y: o.y + y * s) }
        func polar(_ r: CGFloat, _ degrees: CGFloat) -> CGPoint {
            let a = degrees * .pi / 180
            return p(0.5 + r * cos(a), 0.5 - r * sin(a))
        }
        var path = Path()
        switch element {
        case .fire: // an ember: a small flame with a tongue on its left
            path.move(to: p(0.5, 0.03))
            path.addCurve(to: p(0.84, 0.63), control1: p(0.62, 0.22), control2: p(0.84, 0.36))
            path.addCurve(to: p(0.5, 0.97), control1: p(0.84, 0.85), control2: p(0.68, 0.97))
            path.addCurve(to: p(0.16, 0.63), control1: p(0.32, 0.97), control2: p(0.16, 0.85))
            path.addCurve(to: p(0.3, 0.36), control1: p(0.16, 0.5), control2: p(0.24, 0.42))
            path.addCurve(to: p(0.44, 0.56), control1: p(0.32, 0.5), control2: p(0.38, 0.56))
            path.addCurve(to: p(0.5, 0.03), control1: p(0.42, 0.38), control2: p(0.44, 0.2))
            path.closeSubpath()
        case .earth: // an evergreen sprig: a stem with three pairs of needles, wider toward the base
            path.move(to: p(0.5, 0.04))
            path.addLine(to: p(0.5, 0.97))
            for (y, w) in [(0.3, 0.24), (0.52, 0.32), (0.74, 0.4)] as [(CGFloat, CGFloat)] {
                path.move(to: p(0.5 - w, y - 0.14))
                path.addLine(to: p(0.5, y))
                path.addLine(to: p(0.5 + w, y - 0.14))
            }
        case .air: // a snowflake: six spokes, each with a pair of branches
            for k in 0..<6 {
                let a = (90 + CGFloat(k) * 60) * .pi / 180
                let (bx, by) = (0.5 + 0.27 * cos(a), 0.5 - 0.27 * sin(a))
                path.move(to: p(0.5, 0.5))
                path.addLine(to: p(0.5 + 0.46 * cos(a), 0.5 - 0.46 * sin(a)))
                for turn in [50, -50] as [CGFloat] {
                    let b = a + turn * .pi / 180
                    path.move(to: p(bx, by))
                    path.addLine(to: p(bx + 0.14 * cos(b), by - 0.14 * sin(b)))
                }
            }
        case .water: // an ice crystal: a hexagonal plate with a smaller hexagon inside
            for r in [0.46, 0.2] as [CGFloat] {
                path.move(to: polar(r, 90))
                for k in 1...6 { path.addLine(to: polar(r, 90 + CGFloat(k) * 60)) }
                path.closeSubpath()
            }
            for k in 0..<3 {
                let a = 90 + CGFloat(k) * 60
                path.move(to: polar(0.2, a)); path.addLine(to: polar(0.46, a))
                path.move(to: polar(0.2, a + 180)); path.addLine(to: polar(0.46, a + 180))
            }
        }
        return path
    }
}
