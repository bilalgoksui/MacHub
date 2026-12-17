import SwiftUI

/// Hand-drawn line icons (24×24 grid, stroke 1.6, round caps). No SF Symbols.
enum AppIcon {
    case clipboard, windows, mouse, notch, vault, mixer, sensors
}

struct LineIcon: View {
    let icon: AppIcon
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        Canvas { context, canvas in
            let scale = canvas.width / 24
            context.scaleBy(x: scale, y: scale)
            // 1.6pt on screen, whatever the icon size.
            let style = StrokeStyle(lineWidth: 1.6 / scale, lineCap: .round, lineJoin: .round)
            for part in parts {
                if part.occludes {
                    context.fill(part.path, with: .color(Theme.tile))
                }
                context.stroke(part.path, with: .color(color), style: style)
            }
        }
        .frame(width: size, height: size)
    }

    private struct Part {
        let path: Path
        var occludes = false
    }

    private static func line(_ points: [CGPoint]) -> Path {
        var path = Path()
        path.addLines(points)
        return path
    }

    private static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous)
    }

    private var parts: [Part] {
        typealias P = CGPoint
        switch icon {
        case .clipboard:
            // Board open at the top where the clip sits, clip, three text lines.
            var board = Path()
            board.move(to: P(x: 9, y: 5))
            board.addArc(tangent1End: P(x: 5, y: 5), tangent2End: P(x: 5, y: 21), radius: 2.5)
            board.addArc(tangent1End: P(x: 5, y: 21), tangent2End: P(x: 19, y: 21), radius: 2.5)
            board.addArc(tangent1End: P(x: 19, y: 21), tangent2End: P(x: 19, y: 5), radius: 2.5)
            board.addArc(tangent1End: P(x: 19, y: 5), tangent2End: P(x: 15, y: 5), radius: 2.5)
            board.addLine(to: P(x: 15, y: 5))
            return [
                Part(path: board),
                Part(path: Self.rect(9, 3, 6, 4, 1.3)),
                Part(path: Self.line([P(x: 8.5, y: 11), P(x: 15.5, y: 11)])),
                Part(path: Self.line([P(x: 8.5, y: 14.5), P(x: 15.5, y: 14.5)])),
                Part(path: Self.line([P(x: 8.5, y: 18), P(x: 12.5, y: 18)])),
            ]

        case .windows:
            // Two overlapping windows; the front one hides the back one.
            return [
                Part(path: Self.rect(2.5, 4, 13.5, 10.5, 2)),
                Part(path: Self.rect(8, 9.5, 13.5, 10.5, 2), occludes: true),
                Part(path: Self.line([P(x: 8, y: 12.8), P(x: 21.5, y: 12.8)])),
            ]

        case .mouse:
            // Mouse with a wheel, ‹ › arrows on both sides.
            return [
                Part(path: Self.rect(8.5, 4, 7, 16, 3.5)),
                Part(path: Self.line([P(x: 12, y: 7.3), P(x: 12, y: 9.8)])),
                Part(path: Self.line([P(x: 5.2, y: 9.6), P(x: 2.8, y: 12), P(x: 5.2, y: 14.4)])),
                Part(path: Self.line([P(x: 18.8, y: 9.6), P(x: 21.2, y: 12), P(x: 18.8, y: 14.4)])),
            ]

        case .notch:
            // Screen with a notch cut into the top edge, three music bars.
            var screen = Path()
            screen.move(to: P(x: 9, y: 4.5))
            screen.addArc(tangent1End: P(x: 2.5, y: 4.5), tangent2End: P(x: 2.5, y: 19.5), radius: 2.5)
            screen.addArc(tangent1End: P(x: 2.5, y: 19.5), tangent2End: P(x: 21.5, y: 19.5), radius: 2.5)
            screen.addArc(tangent1End: P(x: 21.5, y: 19.5), tangent2End: P(x: 21.5, y: 4.5), radius: 2.5)
            screen.addArc(tangent1End: P(x: 21.5, y: 4.5), tangent2End: P(x: 15, y: 4.5), radius: 2.5)
            screen.addLine(to: P(x: 15, y: 4.5))
            screen.addArc(tangent1End: P(x: 15, y: 7.5), tangent2End: P(x: 9, y: 7.5), radius: 1.3)
            screen.addArc(tangent1End: P(x: 9, y: 7.5), tangent2End: P(x: 9, y: 4.5), radius: 1.3)
            screen.closeSubpath()
            return [
                Part(path: screen),
                Part(path: Self.line([P(x: 9, y: 16.5), P(x: 9, y: 13.5)])),
                Part(path: Self.line([P(x: 12, y: 16.5), P(x: 12, y: 11)])),
                Part(path: Self.line([P(x: 15, y: 16.5), P(x: 15, y: 12.5)])),
            ]

        case .vault:
            // Safe door with a dial and two little feet.
            return [
                Part(path: Self.rect(3.5, 3.5, 17, 15, 2.5)),
                Part(path: Path(ellipseIn: CGRect(x: 8.5, y: 7.5, width: 7, height: 7))),
                Part(path: Self.line([P(x: 12, y: 11), P(x: 12, y: 9.2)])),
                Part(path: Self.line([P(x: 7, y: 18.5), P(x: 7, y: 20.5)])),
                Part(path: Self.line([P(x: 17, y: 18.5), P(x: 17, y: 20.5)])),
            ]

        case .mixer:
            // Three faders, each knob at a different height and hiding its track.
            return [
                Part(path: Self.line([P(x: 6, y: 4), P(x: 6, y: 20)])),
                Part(path: Self.line([P(x: 12, y: 4), P(x: 12, y: 20)])),
                Part(path: Self.line([P(x: 18, y: 4), P(x: 18, y: 20)])),
                Part(path: Path(ellipseIn: CGRect(x: 4, y: 12, width: 4, height: 4)), occludes: true),
                Part(path: Path(ellipseIn: CGRect(x: 10, y: 6, width: 4, height: 4)), occludes: true),
                Part(path: Path(ellipseIn: CGRect(x: 16, y: 14, width: 4, height: 4)), occludes: true),
            ]

        case .sensors:
            // Thermometer: stem with a bulb, the mercury line, two scale ticks.
            var body = Path()
            body.move(to: P(x: 9.5, y: 14.2))
            body.addLine(to: P(x: 9.5, y: 5.5))
            body.addArc(center: P(x: 12, y: 5.5), radius: 2.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            body.addLine(to: P(x: 14.5, y: 14.2))
            body.addArc(center: P(x: 12, y: 17), radius: 3.8, startAngle: .degrees(-48), endAngle: .degrees(228), clockwise: false)
            return [
                Part(path: body),
                Part(path: Self.line([P(x: 12, y: 15.5), P(x: 12, y: 9)])),
                Part(path: Self.line([P(x: 17, y: 7), P(x: 19, y: 7)])),
                Part(path: Self.line([P(x: 17, y: 10.5), P(x: 19, y: 10.5)])),
            ]
        }
    }
}
