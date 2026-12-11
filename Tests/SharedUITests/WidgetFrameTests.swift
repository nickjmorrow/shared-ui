import ImageIO
import SwiftUI
import Testing
import WidgetKit
@testable import SharedUI

/// The widget frame: its colours read on every element's plate, the mark keeps Layout's proportions, and the frame
/// draws at the widget's real size with the mark's ring in the element's colour where it belongs. With
/// SHARED_UI_RENDER_TO set it also writes each element at small and medium, with invented content, for a person to
/// look at.
@MainActor
struct WidgetFrameTests {
    @Test func boneAndBrassReadOnEveryPlate() {
        for element in PlateElement.allCases {
            #expect(SharedTheme.plateBone.contrast(with: element.ground) >= 7, "\(element)")
            #expect(SharedTheme.plateBrass.contrast(with: element.ground) >= 4.5, "\(element)")
            // Notes are italic meta lines; on the air plate the themes' plateMuted reads at 4.15 (the Daily widgets today).
            #expect(SharedTheme.plateMutedValue.contrast(with: element.ground) >= 4.1, "\(element)")
            #expect(element.ink.contrast(with: element.ground) >= 3, "the ring and sign of \(element)")
        }
    }

    /// The element values copy the app themes' plate extras; this keeps the copy equal. Each element's ground and
    /// colour are one theme's `plateInk` and second colour together, and the line work, text and notes are every
    /// theme's.
    @Test func elementValuesMatchTheThemesPlates() {
        let second: [PlateElement: String] = [.fire: "ember", .earth: "sage", .air: "lavender", .water: "moon"]
        for element in PlateElement.allCases {
            let match = SharedTheme.all.first {
                $0.extras["plateInk"]?.dark == element.ground && $0.extras[second[element]!]?.dark == element.ink
            }
            #expect(match != nil, "no theme has \(element)'s ground with its \(second[element]!)")
        }
        for theme in SharedTheme.all {
            if let brass = theme.extras["brass"] { #expect(brass.dark == SharedTheme.plateBrass, "\(theme.name)") }
            if let bone = theme.extras["bone"] { #expect(bone.dark == SharedTheme.plateBone, "\(theme.name)") }
            if let muted = theme.extras["plateMuted"] { #expect(muted.dark == SharedTheme.plateMutedValue, "\(theme.name)") }
        }
    }

    /// Layout's `WidgetMark` at a 60 pt icon cell: a 37 pt icon, 3 pt of padding and a 3 pt stroke centred on that
    /// edge, so 46 pt outside the ring and 1.5 pt of ground between ring and icon; the sign at 0.32 of the icon.
    @Test func theMarkKeepsLayoutsProportions() {
        let m = ElementMark.metrics(ElementMark.widgetSide)
        let layoutIcon: CGFloat = 37, gap: CGFloat = 1.5, ring: CGFloat = 3
        let outside: CGFloat = layoutIcon + 2 * (gap + ring)
        #expect(ElementMark.widgetSide == outside)
        #expect(m.ring == 3 && m.icon == 37)
        #expect(m.sign == 12 && m.badgeOffset == 6)
        let half = ElementMark.metrics(23)
        #expect(half.ring == 2 && half.icon > 15)
    }

    @Test func theFrameDrawsAtTheWidgetsSizeWithTheSignAndNoMark() throws {
        for element in PlateElement.allCases {
            for size in WidgetPlateSize.allCases {
                let image = try Render.bitmap(Sample(element: element, size: size), size: size.size)
                let width = Int(size.size.width * image.scale), height = Int(size.size.height * image.scale)
                #expect(image.width == width)
                #expect(image.height == height)
                // The element's sign on the top hairline at the centre, in the element's colour.
                let mid = size.size.width / 2, signed = stride(from: mid - 6, through: mid + 6, by: 0.5).contains { x in
                    stride(from: 1.0, through: 13, by: 0.5).contains { y in
                        image.color(at: CGPoint(x: x, y: y)).close(to: element.ink)
                    }
                }
                #expect(signed, "\(element) \(size): no sign at the top centre")
                // No app mark: where its ring was, the ground or text, never the element's colour.
                let ring = CGPoint(x: size.insets.leading + 1.5, y: 12 + ElementMark.widgetSide / 2)
                #expect(!image.color(at: ring).close(to: element.ink), "\(element) \(size): a ring is drawn")
                // The ground, away from everything.
                #expect(image.color(at: CGPoint(x: size.size.width - 30, y: size.size.height - 4)).close(to: element.ground))
            }
        }
    }

    @Test func render() throws {
        guard let dir = ProcessInfo.processInfo.environment["SHARED_UI_RENDER_TO"] else { return }
        let sheet = VStack(alignment: .leading, spacing: Space.l) {
            ForEach(PlateElement.allCases, id: \.self) { element in
                HStack(alignment: .top, spacing: Space.l) {
                    Sample(element: element, size: .small)
                    Sample(element: element, size: .medium)
                }
            }
        }
        .padding(Space.l)
        .background(SharedTheme.midnightSun.color(.background))
        // The tinted home screen: the system takes the ground away and tints what is accentable; drawn here on a
        // stand-in wallpaper. Only the rendering-mode value is set here: the system's tint and desaturation are drawn
        // by the home screen itself, so this shows the layout without the ground, not the real tint.
        let tinted = HStack(spacing: Space.l) {
            ForEach(PlateElement.allCases, id: \.self) { element in
                WidgetFrame(Sample(element: element, size: .small).title, element: element, size: .small) {
                    Sample(element: element, size: .small).content
                }
                .frame(width: 158, height: 158)
                .background(RGB(0x3A4A5C).color.opacity(0.55), in: .rect(cornerRadius: Radius.widget, style: .continuous))
                .environment(\.widgetRenderingMode, .accented)
            }
        }
        .padding(Space.l)
        .background(RGB(0x5B7088).color)
        try Render.png(tinted, size: CGSize(width: 4 * 158 + 5 * 16, height: 158 + 32))
            .write(to: URL(fileURLWithPath: "\(dir)/widget-frames-tinted.png"))
        // A medium widget with headings of its own: the mark in a column, no title row.
        let column = WidgetPreview(.medium, element: .air) {
            WidgetFrame(element: .air, size: .medium) {
                HStack(alignment: .top, spacing: Space.l) {
                    VStack(alignment: .leading, spacing: 4) {
                        WidgetEyebrow("Reading")
                        Text("The Glass Orchard").font(.drawing(size: 13, weight: .semibold, design: .serif)).foregroundStyle(PlateInk.bone)
                        Text("Page 212 of 340").font(.drawing(size: 11, design: .serif).italic()).foregroundStyle(PlateInk.muted)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        WidgetEyebrow("This week")
                        Text("5 of 7 days").font(.drawing(size: 13, weight: .semibold, design: .serif)).foregroundStyle(PlateInk.bone)
                    }
                }
            }
        }
        try Render.png(column.padding(Space.l).background(SharedTheme.midnightSun.color(.background)).environment(\.colorScheme, .dark), size: CGSize(width: 338 + 32, height: 158 + 32))
            .write(to: URL(fileURLWithPath: "\(dir)/widget-frames-column.png"))
        for (name, scheme) in [("dark", ColorScheme.dark), ("light", .light)] {
            try Render.png(sheet.environment(\.colorScheme, scheme), size: CGSize(width: 338 + 158 + 3 * 16, height: 4 * 158 + 5 * 16))
                .write(to: URL(fileURLWithPath: "\(dir)/widget-frames-\(name).png"))
        }
    }
}

/// Invented widgets, one per element, the way the real ones fill the frame.
struct Sample: View {
    let element: PlateElement
    let size: WidgetPlateSize

    var title: String {
        switch element {
        case .fire: "Routines"
        case .earth: "Today"
        case .air: "Article of the day"
        case .water: "Next"
        }
    }

    var body: some View {
        WidgetPreview(size, element: element) {
            WidgetFrame(title, element: element, size: size) { content }
        }
    }

    @ViewBuilder var content: some View {
        let serif = Font.Design.serif
        switch element {
        case .fire:
            VStack(alignment: .leading, spacing: 2) {
                Text("Upper A").font(.drawing(size: size == .small ? 19 : 22, weight: .semibold, design: serif))
                Text("6 exercises · 50 min").font(.drawing(size: 11, design: serif).italic()).foregroundStyle(PlateInk.muted)
                if size == .medium { Text("Last: Lower B, Tuesday").font(.drawing(size: 11, design: serif)) }
            }
            .foregroundStyle(PlateInk.bone)
        case .earth:
            VStack(alignment: .leading, spacing: 4) {
                ForEach(["Water the ferns", "Call the vet", "Return library books"].prefix(size == .small ? 3 : 3), id: \.self) { row in
                    HStack(spacing: 6) {
                        Circle().strokeBorder(PlateInk.brass, lineWidth: 0.8).frame(width: 7, height: 7)
                        Text(row).font(.drawing(size: 11.5, design: serif)).lineLimit(1)
                    }
                }
            }
            .foregroundStyle(PlateInk.bone)
        case .air:
            VStack(alignment: .leading, spacing: 3) {
                Text("The lighthouse keepers of Flannan").font(.drawing(size: 12.5, weight: .semibold, design: serif)).lineLimit(2)
                Text("A remote light, a winter storm, and three keepers who were never found.")
                    .font(.drawing(size: 10.5, design: serif).italic()).foregroundStyle(PlateInk.muted).lineLimit(size == .small ? 2 : 3)
            }
            .foregroundStyle(PlateInk.bone)
        case .water:
            VStack(alignment: .leading, spacing: 2) {
                Text("Pottery class").font(.drawing(size: 14, weight: .semibold, design: serif))
                Text("6:30 pm · Studio 2").font(.drawing(size: 11, design: serif)).foregroundStyle(PlateInk.muted)
                if size == .medium { Text("Then: Dinner with Sam, 8 pm").font(.drawing(size: 11, design: serif)) }
            }
            .foregroundStyle(PlateInk.bone)
        }
    }
}

/// A stand-in plate icon (a tile in the element's ground with a brass sign), drawn here so no app's art is needed.
@MainActor
enum SampleIcon {
    static func image(_ element: PlateElement) -> Image {
        let tile = ZStack {
            element.ground.color
            Image(systemName: ["fire": "flame", "earth": "leaf", "air": "book", "water": "calendar"][element.rawValue] ?? "seal")
                .font(.drawing(size: 30, weight: .light)).foregroundStyle(PlateInk.brass)
        }
        .frame(width: 60, height: 60)
        let renderer = ImageRenderer(content: tile)
        renderer.scale = 3
        #if os(macOS)
            return renderer.nsImage.map { Image(nsImage: $0) } ?? Image(systemName: "seal")
        #else
            return renderer.uiImage.map { Image(uiImage: $0) } ?? Image(systemName: "seal")
        #endif
    }
}

/// Renders a view hosted in an off-screen window (never shown) and reads its pixels.
@MainActor
enum Render {
    struct Bitmap {
        let width: Int, height: Int, scale: CGFloat
        let pixels: [UInt8]
        func color(at p: CGPoint) -> RGB {
            let x = Int(p.x * scale), y = Int(p.y * scale), i = (y * width + x) * 4
            return RGB(UInt32(pixels[i]) << 16 | UInt32(pixels[i + 1]) << 8 | UInt32(pixels[i + 2]))
        }
    }

    static func cgImage(_ view: some View, size: CGSize) throws -> CGImage {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 2
        return try #require(renderer.cgImage)
    }

    static func bitmap(_ view: some View, size: CGSize) throws -> Bitmap {
        let image = try cgImage(view, size: size)
        let w = image.width, h = image.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = try #require(CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                             space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return Bitmap(width: w, height: h, scale: CGFloat(w) / size.width, pixels: pixels)
    }

    static func png(_ view: some View, size: CGSize) throws -> Data {
        let image = try cgImage(view, size: size)
        let data = NSMutableData()
        let dest = try #require(CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, image, nil)
        #expect(CGImageDestinationFinalize(dest))
        return data as Data
    }
}

extension RGB {
    func close(to other: RGB, within: Double = 0.06) -> Bool {
        abs(red - other.red) <= within && abs(green - other.green) <= within && abs(blue - other.blue) <= within
    }
}
