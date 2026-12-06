import SharedUI
import SwiftUI
import UIKit

/// Draws one form scenario on an iPhone, reads where the system's row separators land (and, for a popover row, how
/// its sheet is presented) and writes the result as JSON to PROBE_OUT, with a PNG beside it. Run by
/// scripts/form-probe; it exists because a Swift package's tests have no window scene, so a real Form never draws
/// there. Sample data only.
@main
struct FormProbeApp: App {
    var body: some Scene {
        WindowGroup { Probe() }
    }
}

let scenario = ProcessInfo.processInfo.environment["PROBE_SCENARIO"] ?? "plainFirst"
let output = ProcessInfo.processInfo.environment["PROBE_OUT"] ?? NSTemporaryDirectory() + "probe"

/// Ledger's label row: a text field, a small value-only dropdown with a color, a trash button.
struct ControlRow: View {
    @State private var name: String
    @State private var color = "Teal"
    let guide: Bool
    init(_ name: String, guide: Bool = false) {
        _name = State(initialValue: name)
        self.guide = guide
    }

    var body: some View {
        let row = HStack(spacing: Space.s) {
            TextField("Name", text: $name)
            Dropdown("Colour", selection: $color, options: ["Teal", "Amber"]) { $0 }
                .optionColor { $0 == "Teal" ? .teal : .orange }
                .dropdownStyle(.valueOnly).controlSize(.small)
            Button(role: .destructive) {} label: { Image(systemName: "trash") }.buttonStyle(.borderless)
        }
        if guide { row.separatorAtRowStart() } else { row }
    }
}

struct Probe: View {
    @State private var open = scenario.hasPrefix("popover")

    var body: some View {
        Form {
            switch scenario {
            case "controlsFirst":
                Section("Labels") {
                    ControlRow("Bug")
                    ControlRow("Feature")
                    ControlRow("Docs")
                    Text("Plain")
                }
            case "controlsFirstGuide":
                Section("Labels") {
                    ControlRow("Bug", guide: true)
                    ControlRow("Feature", guide: true)
                    ControlRow("Docs", guide: true)
                    Text("Plain")
                }
            case "ledger":
                // Ledger's Settings: a Sync section of fields, then the label rows and the add row.
                Section("Sync") {
                    TextField("Hub URL", text: .constant("http://hub-host:8455"))
                    SecureField("Token", text: .constant("sample"))
                }
                Section("Labels") {
                    ControlRow("Bug", guide: true)
                    ControlRow("Feature", guide: true)
                    ControlRow("Docs", guide: true)
                    HStack {
                        TextField("New label", text: .constant(""))
                        Button("Add") {}
                    }
                }
            case "popoverList":
                Section {
                    PopoverRow("Parent", value: nil, isPresented: $open) {
                        OptionList("Parent issue", selection: .constant("MOR-1"), sections: [OptionSection(options: ["MOR-1", "MOR-2", "MOR-3"])],
                                   searchPrompt: "Search issues") { $0 }
                    }
                }
            case "popoverTall":
                Section {
                    PopoverRow("Due date", value: nil, isPresented: $open) {
                        VStack(spacing: Space.m) { ForEach(1...40, id: \.self) { Text("Day \($0)") } }.padding()
                    }
                }
            case "popover":
                Section {
                    PopoverRow("Due date", value: "Tomorrow", isPresented: $open) {
                        VStack(spacing: Space.s) {
                            Button("Today") {}
                            Button("Tomorrow") {}
                            Button("Next week") {}
                        }
                        .padding()
                    }
                }
            default:
                Section("Labels") {
                    Text("Plain one")
                    Text("Plain two")
                    ControlRow("Bug")
                    ControlRow("Feature")
                    Text("Plain three")
                }
            }
        }
        .formStyle(.grouped)
        .rowsInList()
        .modifier(LedgerGround(on: scenario == "ledger"))
        .sharedTheme(.stacks)
        .environment(\.colorScheme, .light)
        .task {
            try? await Task.sleep(for: .seconds(2))
            report()
            exit(0)
        }
    }

    @MainActor
    func report() {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let window = scene.windows.first else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        // The whole screen, sheets included: draw every window of the scene.
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            for w in scene.windows { w.drawHierarchy(in: w.frame, afterScreenUpdates: true) }
        }
        var result: [String: Any] = ["scenario": scenario, "screen": [window.bounds.width, window.bounds.height]]
        if let cg = image.cgImage {
            result["separators"] = Separators.lines(in: cg, scale: 3).map { ["y": $0.y, "x0": $0.x0, "x1": $0.x1] }
        }
        if let presented = window.rootViewController?.presentedViewController {
            let sheet = presented.sheetPresentationController
            result["presented"] = [
                "style": presented.modalPresentationStyle.rawValue,
                "detents": sheet?.detents.map(\.identifier.rawValue) ?? [],
                "grabber": sheet?.prefersGrabberVisible ?? false,
                "frame": [presented.view.frame.minY, presented.view.frame.height],
            ]
        }
        try? image.pngData()?.write(to: URL(fileURLWithPath: output + ".png"))
        if let data = try? JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: output + ".json"))
        }
    }
}

/// Ledger's form ground: the theme's bar color in place of the system's.
struct LedgerGround: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        if on { content.scrollContentBackground(.hidden).background(ThemeColor.bar, ignoresSafeAreaEdges: .all) } else { content }
    }
}

/// Horizontal runs of one light grey at least 40 pt long: the separators. Text and controls never make one.
enum Separators {
    struct Line { let y, x0, x1: Double }

    static func lines(in image: CGImage, scale: Double) -> [Line] {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        func isRule(_ x: Int, _ y: Int) -> Bool {
            let i = (y * width + x) * 4
            let r = Int(pixels[i]), g = Int(pixels[i + 1]), b = Int(pixels[i + 2])
            return abs(r - g) < 10 && abs(g - b) < 12 && r > 150 && r < 236
        }
        var found: [Line] = []
        var y = 0
        while y < height {
            var best = (0, 0), start = -1
            for x in 0...width {
                if x < width, isRule(x, y) {
                    if start < 0 { start = x }
                } else if start >= 0 {
                    if x - start > best.1 - best.0 { best = (start, x) }
                    start = -1
                }
            }
            if Double(best.1 - best.0) > 40 * scale {
                found.append(Line(y: Double(y) / scale, x0: Double(best.0) / scale, x1: Double(best.1) / scale))
                y += Int(scale)
            }
            y += 1
        }
        return found
    }
}
