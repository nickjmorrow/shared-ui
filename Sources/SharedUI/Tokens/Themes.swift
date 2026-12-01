/// The app themes. Every color value in the apps lives in this file; change a theme here, not in an app.
/// Contrast for each one is checked by `ThemeContrastTests`.
public extension SharedTheme {
    /// Midnight Sun: navy with a sunshine accent. Dark values from dotfiles/themes/midnight-sun/palette.json,
    /// light values from Grimoire's midnight-sun-light.json.
    static let midnightSun = SharedTheme(
        name: "Midnight Sun",
        dark: Swatch(
            background: RGB(0x0B1120), bar: RGB(0x0F172A), card: RGB(0x131D33),
            field: RGB(0x18233D), raised: RGB(0x22304F), line: RGB(0x2E3F63),
            text: RGB(0xE3E8F2), dim: RGB(0x9AA8C2), faint: RGB(0x6B7A96),
            accent: RGB(0xFFCC33), accentBright: RGB(0xFFD95C), onAccent: RGB(0x0B1120),
            done: RGB(0x7EE0A1), danger: RGB(0xFF6B6B), warning: RGB(0xFFA94D), info: RGB(0x6EA8FF), record: RGB(0xFFD95C)),
        light: Swatch(
            background: RGB(0xF3F5F9), bar: RGB(0xE9EDF5), card: RGB(0xFFFFFF),
            field: RGB(0xE9EDF5), raised: RGB(0xE6EAF2), line: RGB(0xD3D9E6),
            text: RGB(0x131B2E), dim: RGB(0x4A5670), faint: RGB(0x6B7A96),
            accent: RGB(0x8A5D00), accentBright: RGB(0xA06C00), onAccent: RGB(0xFFFFFF),
            done: RGB(0x1D7A45), danger: RGB(0xC23030), warning: RGB(0x9C4A00), info: RGB(0x1F5FC4), record: RGB(0x8A5D00)))

    /// Forge's plate: oxblood ground, vermilion accent, brass for records and warnings, patina for done. Dark only.
    static let forge = SharedTheme(
        name: "Forge",
        dark: Swatch(
            background: RGB(0x140A0C), bar: RGB(0x1A0D10), card: RGB(0x221216),
            field: RGB(0x2E191E), raised: RGB(0x42242B), line: RGB(0x57323A),
            text: RGB(0xF1E7D3), dim: RGB(0xC4AB9C), faint: RGB(0x8C706A),
            accent: RGB(0xE8794A), accentBright: RGB(0xF08C55), onAccent: RGB(0x140A0C),
            done: RGB(0x86D3AA), danger: RGB(0xFF6B8F), warning: RGB(0xDCB565), info: RGB(0x86B9D8), record: RGB(0xDCB565)))

    /// Coinbox's ember: indigo ink with a fire accent, gold for warnings and records, rounded money figures. Dark only.
    static let coinbox = SharedTheme(
        name: "Coinbox",
        dark: Swatch(
            background: RGB(0x0A0B19), bar: RGB(0x0E1021), card: RGB(0x13162B),
            field: RGB(0x1A1D38), raised: RGB(0x252950), line: RGB(0x33386A),
            text: RGB(0xE8EAF8), dim: RGB(0xA6ABCF), faint: RGB(0x6F7499),
            accent: RGB(0xFF8A3D), accentBright: RGB(0xFFA55C), onAccent: RGB(0x0A0B19),
            done: RGB(0x5FE3B4), danger: RGB(0xFF5C8A), warning: RGB(0xFFD25A), info: RGB(0x67C6FF), record: RGB(0xFFD25A)),
        figureDesign: .rounded)

    /// Ledger's Vault: warm graphite and ivory with gold leaf, serif titles. Its bars and sidebar sit darker than the
    /// content ground. Dark only, figures monospaced. accentBright and record are Ledger's yellow, warning its orange, onAccent its bar.
    static let ledger = SharedTheme(
        name: "Ledger",
        dark: Swatch(
            background: RGB(0x141210), bar: RGB(0x0F0D0B), card: RGB(0x1C1A17),
            field: RGB(0x221F1B), raised: RGB(0x2A2621), line: RGB(0x38322A),
            text: RGB(0xEDE5D4), dim: RGB(0xB7AD9A), faint: RGB(0x8C8371),
            accent: RGB(0xC9A55A), accentBright: RGB(0xD6BF72), onAccent: RGB(0x0F0D0B),
            done: RGB(0x8FB68A), danger: RGB(0xD47C68), warning: RGB(0xD39A5E), info: RGB(0x90A8CA), record: RGB(0xD6BF72)),
        titleDesign: .serif, figureDesign: .monospaced)

    /// Every theme above, for tests and previews.
    static let all: [SharedTheme] = [.midnightSun, .forge, .coinbox, .ledger]
}
