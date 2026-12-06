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
        WindowGroup {
            if scenario == "ledgerSettings" { LedgerSettingsProbe() } else if scenario == "bareTwoSections" { BareTwoSections() } else { Probe() }
        }
    }
}

/// Switches for bisecting the Ledger settings scenario: PROBE_VARIANT="nosheet,noguide,…".
let variant = Set((ProcessInfo.processInfo.environment["PROBE_VARIANT"] ?? "").split(separator: ",").map(String.init))
let dark = ProcessInfo.processInfo.environment["PROBE_SCHEME"] == "dark"

/// Ledger's iPhone Settings as it ships (ComposerViews.swift): a sheet with a navigation stack around a grouped
/// form of a Sync section, the Labels section (label rows from a ForEach, then the add row) and a Status section,
/// in the Ledger theme. Sample labels.
struct LedgerSettingsProbe: View {
    @State private var open = !variant.contains("nosheet")
    var body: some View {
        Group {
            if variant.contains("nosheet") {
                LedgerSettings()
            } else {
                Color.clear.sheet(isPresented: $open) {
                    NavigationStack { LedgerSettings().navigationTitle("Settings").navigationBarTitleDisplayMode(.inline) }
                        .themedSheet(detents: [.large])
                }
            }
        }
        .unless(variant.contains("notheme")) { $0.sharedTheme(.ledger) }
        .preferredColorScheme(dark ? .dark : .light)
        .task {
            try? await Task.sleep(for: .seconds(2.5))
            Probe.report()
            exit(0)
        }
    }
}

/// No Shared UI at all: two sections of plain text rows in a grouped form, to tell the system's drawing from ours.
struct BareTwoSections: View {
    var body: some View {
        Form {
            Section("First") {
                if variant.contains("tf") { TextField("One", text: .constant("One")); TextField("Two", text: .constant("")) } else { Text("One"); Text("Two") }
                if variant.contains("btn") { HStack { Button("Save") {} } } else if variant.contains("bare") { Button("Save") {} } else { Text("Three") }
            }
            Section("Second") {
                if variant.contains("tf2") { TextField("Four", text: .constant("Four")) } else { Text("Four") }
                Text("Five"); Text("Six")
            }
            if variant.contains("three") { Section("Third") { Text("Seven"); Text("Eight") } }
        }
        .formStyle(.grouped)
        .preferredColorScheme(dark ? .dark : .light)
        .task {
            try? await Task.sleep(for: .seconds(2.5))
            Probe.report()
            exit(0)
        }
    }
}

struct SampleLabel: Identifiable { let id: String; let name: String; let color: String }

struct LedgerSettings: View {
    @State private var labels = [SampleLabel(id: "1", name: "Errands", color: "Gold"), SampleLabel(id: "2", name: "Home", color: "Teal"),
                                 SampleLabel(id: "3", name: "Outdoors", color: "Blue")]
    @State private var url = ""
    @State private var newName = ""
    var body: some View {
        Form {
            if !variant.contains("nosync") {
                Section("Sync") {
                    TextField("Hub URL", text: $url, prompt: Text("http://hub-host:8455"))
                    SecureField("Token", text: .constant(""))
                    TextField("Host header (only when connecting by IP)", text: .constant(""))
                    HStack { Button("Save") {} }
                }
            }
            Section("Labels") {
                ForEach(labels) { l in LedgerLabelRow(label: l) }
                if !variant.contains("noadd") {
                    HStack {
                        TextField("New label", text: $newName)
                        Button("Add") {}
                    }
                }
            }
            if !variant.contains("nostatus") {
                Section("Status") {
                    LabeledContent("Last sync", value: "never")
                    Button("Sync now") {}
                }
            }
        }
        .unless(!variant.contains("minh")) { $0.environment(\.defaultMinListRowHeight, 44) }
        .unless(variant.contains("nolist")) { $0.rowsInList() }
        .formStyle(.grouped)
        .unless(variant.contains("nobg")) { $0.scrollContentBackground(.hidden).background(ThemeColor.bar, ignoresSafeAreaEdges: .all) }
    }
}

extension View {
    /// `change` applied unless a variant switches it off.
    @ViewBuilder func unless(_ off: Bool, _ change: (Self) -> some View) -> some View {
        if off { self } else { change(self) }
    }
}

struct LedgerLabelRow: View {
    let label: SampleLabel
    @State private var name: String
    @State private var color: String
    init(label: SampleLabel) {
        self.label = label
        _name = State(initialValue: label.name)
        _color = State(initialValue: label.color)
    }

    var body: some View {
        let row = HStack(spacing: Space.s) {
            TextField("Name", text: $name)
            if !variant.contains("nodropdown") {
                Dropdown("Colour", selection: $color, options: ["Gold", "Teal", "Blue"]) { $0 }
                    .optionColor { ["Gold": Color.yellow, "Teal": .teal, "Blue": .blue][$0] }
                    .dropdownStyle(.valueOnly).controlSize(.small)
            }
            if !variant.contains("notrash") {
                Button(role: .destructive) {} label: { Image(systemName: "trash") }.buttonStyle(.borderless)
            }
        }
        let guided = row.unless(variant.contains("noguide")) { $0.separatorAtRowStart() }
        guided
            .unless(!variant.contains("rowbg")) { $0.listRowBackground(Rectangle().fill(ThemeColor.card)) }
            .unless(!variant.contains("bleed")) { $0.listRowBackground(Rectangle().fill(ThemeColor.card).padding(.vertical, -1)) }
            .unless(!variant.contains("notop")) { $0.listRowSeparator(.hidden, edges: .top) }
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
            Probe.report()
            exit(0)
        }
    }

    @MainActor
    static func report() {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let window = scene.windows.first else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        // The whole screen, sheets included: draw every window of the scene.
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            for w in scene.windows { w.drawHierarchy(in: w.frame, afterScreenUpdates: true) }
        }
        var result: [String: Any] = ["scenario": scenario, "variant": variant.sorted(), "dark": dark,
                                     "screen": [window.bounds.width, window.bounds.height]]
        if let cg = image.cgImage {
            result["separators"] = Separators.lines(in: cg, scale: 3, dark: dark).map { ["y": $0.y, "x0": $0.x0, "x1": $0.x1] }
            result["marginLines"] = Separators.marginLines(in: cg, scale: 3)
        }
        if let presented = window.rootViewController?.presentedViewController {
            // Only the frame: SwiftUI keeps a sheet's detents and grabber out of UIKit's properties, which read as
            // empty and false even when both show. Look at the PNG for those.
            result["presented"] = [
                "style": presented.modalPresentationStyle.rawValue,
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

    /// Lines inside a card's left margin (x 20–28 pt, between the card's edge and where separators start): a row of
    /// pixels that matches across the margin but differs from the cell 2 pt above and below, which match each other.
    /// A normal separator never reaches here; a full-width line does.
    static func marginLines(in image: CGImage, scale: Double) -> [Double] {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        func lum(_ xPt: Double, _ y: Int) -> Int {
            let x = Int(xPt * scale)
            let i = (y * width + x) * 4
            return (Int(pixels[i]) + Int(pixels[i + 1]) + Int(pixels[i + 2])) / 3
        }
        let gap = Int(2 * scale)
        var found: [Double] = []
        var y = gap
        while y < height - gap {
            let here = [20.0, 24, 28].map { lum($0, y) }
            let above = lum(24, y - gap), below = lum(24, y + gap)
            if here.max()! - here.min()! < 3, abs(above - below) < 3, abs(here[1] - above) > 5 {
                found.append(Double(y) / scale)
                y += gap
            }
            y += 1
        }
        return found
    }

    static func lines(in image: CGImage, scale: Double, dark: Bool = false) -> [Line] {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        func isRule(_ x: Int, _ y: Int) -> Bool {
            let i = (y * width + x) * 4
            let r = Int(pixels[i]), g = Int(pixels[i + 1]), b = Int(pixels[i + 2])
            // Light: a grey between the white cell and text. Dark: a grey a little lighter than the dark cell.
            return abs(r - g) < 10 && abs(g - b) < 12 && (dark ? r > 52 && r < 110 : r > 150 && r < 236)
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
