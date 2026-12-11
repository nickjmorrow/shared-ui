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

    /// Forge's Studio Glass: near-black warm ground with a vermilion glow, cream glass cards, one vermilion for the
    /// accent and for done (a ticked row is tinted with it). Dark only. Cards, list rows and stat tiles are cream at a
    /// low opacity with a cream hairline (`glass`); `card`, `field` and `raised` are their opaque equivalents over
    /// `background`. The screen ground is a gradient with the accent glowing near the top trailing corner (`ambient`).
    /// Extras: the widget and Live Activity plate (plateInk is its ground), unchanged from the oxblood look.
    static let forge = SharedTheme(
        name: "Forge",
        dark: Swatch(
            background: RGB(0x0B0908), bar: RGB(0x12100F), card: RGB(0x161412),
            field: RGB(0x1C1A18), raised: RGB(0x262322), line: RGB(0x3D3936),
            text: RGB(0xF5EFE6), dim: RGB(0xD5CCC0), faint: RGB(0x8C8276),
            accent: RGB(0xFF4B0C), accentBright: RGB(0xFF5B21), onAccent: RGB(0x0B0908),
            done: RGB(0xFF4B0C), danger: RGB(0xFF6B8F), warning: RGB(0xDCB565), info: RGB(0x86B9D8), record: RGB(0xDCB565),
            accentPressed: RGB(0xDC440A)),
        extras: [
            "plateInk": Extra(dark: RGB(0x2A1518), isSurface: true),
            "ember": Extra(dark: RGB(0xCF6F45), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
        ],
        cardStyle: .glass,
        glass: Glass(tint: RGB(0xFFF8F0), fill: 0.045, tileFill: 0.07, border: 0.10, buttonGlow: 0.35, compactGlowScale: 0.4),
        ambient: Ambient(top: RGB(0x100D0C), bottom: RGB(0x070606), glow: 0.13, glowX: 0.82, glowY: 0.08, reach: 0.46))

    /// Coinbox's ember: indigo ink with a fire accent, gold for warnings and records, rounded money figures. Dark only.
    /// Extras: the widget's plate (plateInk is its ground; the widget's old names ember, mint, rose and dim are brass,
    /// bone, ember and plateMuted).
    static let coinbox = SharedTheme(
        name: "Coinbox",
        dark: Swatch(
            background: RGB(0x0A0B19), bar: RGB(0x0E1021), card: RGB(0x13162B),
            field: RGB(0x1A1D38), raised: RGB(0x252950), line: RGB(0x33386A),
            text: RGB(0xE8EAF8), dim: RGB(0xA6ABCF), faint: RGB(0x6F7499),
            accent: RGB(0xFF8A3D), accentBright: RGB(0xFFA55C), onAccent: RGB(0x0A0B19),
            done: RGB(0x5FE3B4), danger: RGB(0xFF5C8A), warning: RGB(0xFFD25A), info: RGB(0x67C6FF), record: RGB(0xFFD25A)),
        figureDesign: .rounded,
        extras: [
            "plateInk": Extra(dark: RGB(0x161B2E), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "ember": Extra(dark: RGB(0xCF6F45), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
        ])

    /// Ledger's Vault: warm graphite and ivory with gold leaf, serif titles. Its bars and sidebar sit darker than the
    /// content ground. Dark only, figures monospaced. accentBright and record are Ledger's yellow, warning its orange, onAccent its bar.
    /// Cards are outlined with a 1 pt line, as its Juice pick (direction A, 5 Dec 2026) draws them. Extras: the widget's
    /// plate (plateInk is its ground).
    static let ledger = SharedTheme(
        name: "Ledger",
        dark: Swatch(
            background: RGB(0x141210), bar: RGB(0x0F0D0B), card: RGB(0x1C1A17),
            field: RGB(0x221F1B), raised: RGB(0x2A2621), line: RGB(0x38322A),
            text: RGB(0xEDE5D4), dim: RGB(0xB7AD9A), faint: RGB(0x8C8371),
            accent: RGB(0xC9A55A), accentBright: RGB(0xD6BF72), onAccent: RGB(0x0F0D0B),
            done: RGB(0x8FB68A), danger: RGB(0xD47C68), warning: RGB(0xD39A5E), info: RGB(0x90A8CA), record: RGB(0xD6BF72)),
        titleDesign: .serif, figureDesign: .monospaced,
        extras: [
            "plateInk": Extra(dark: RGB(0x0F2321), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "sage": Extra(dark: RGB(0x6AA89A), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
        ],
        cardStyle: .outlined)

    /// Grimoire's Quiet Studio (its Juice pick, direction 3, 5 Dec 2026): cool graphite grounds with a clear blue
    /// accent, every value as drawn (`scripts/juice-palette` proposed no change) but dark raised, moved from the
    /// mockup's `#282F3C` to `#242A35` so it sits under the line color, as separators on it need. info is the accent, as in the mockup;
    /// record is warning. Cards are outlined in both appearances (journal days and page bodies sit in framed cards,
    /// `CardDensity.roomy`). Titles are Plus Jakarta Sans, SemiBold and Bold, which SharedUI carries (SIL OFL); Helvetica
    /// Neue if it cannot load. Extras: tag, code and the
    /// code block's ground.
    static let grimoire = SharedTheme(
        name: "Grimoire",
        dark: Swatch(
            background: RGB(0x0E1014), bar: RGB(0x13161C), card: RGB(0x171B22),
            field: RGB(0x1F242E), raised: RGB(0x242A35), line: RGB(0x262C38),
            text: RGB(0xEDF0F5), dim: RGB(0x96A0B2), faint: RGB(0x677185),
            accent: RGB(0x5FA8FF), accentBright: RGB(0x82BCFF), onAccent: RGB(0x0E1014),
            done: RGB(0x64D99B), danger: RGB(0xF27272), warning: RGB(0xF2C15A), info: RGB(0x5FA8FF), record: RGB(0xF2C15A)),
        light: Swatch(
            background: RGB(0xF4F5F7), bar: RGB(0xECEDF0), card: RGB(0xFFFFFF),
            field: RGB(0xE6E8ED), raised: RGB(0xDFE2E8), line: RGB(0xD8DCE3),
            text: RGB(0x11151C), dim: RGB(0x4C5566), faint: RGB(0x757F91),
            accent: RGB(0x185ADB), accentBright: RGB(0x2468EC), onAccent: RGB(0xFFFFFF),
            done: RGB(0x187544), danger: RGB(0xC42B2B), warning: RGB(0x946200), info: RGB(0x185ADB), record: RGB(0x946200)),
        extras: [
            "tag": Extra(dark: RGB(0xB794F4), light: RGB(0x6E3BB8)),
            "code": Extra(dark: RGB(0xF09C67), light: RGB(0xA64714)),
            "codeBackground": Extra(dark: RGB(0x1C212B), light: RGB(0xECEEF2), isSurface: true),
        ],
        titleFace: TitleFace(regular: "PlusJakartaSans-SemiBold", semibold: "PlusJakartaSans-SemiBold", bold: "PlusJakartaSans-Bold",
                             fallbackRegular: "HelveticaNeue-Medium", fallbackSemibold: "HelveticaNeue-Medium",
                             fallbackBold: "HelveticaNeue-Bold"),
        cardStyle: .outlined)

    /// Practice's Nightshade, as its Juice pick redraws it in dark (direction B, "edged cards", 5 Dec 2026; every value as
    /// drawn but raised, moved from the mockup's `#2C2544` to `#28223E` so it sits under the line color): violet-black
    /// ground with one quiet violet light; light is the same violet on lavender
    /// paper. done is its sea-glass, danger its rose, warning and record its sand, info its dusk. Extras: the step-kind
    /// tints, drawn on icons and dots, never on text.
    static let practice = SharedTheme(
        name: "Practice",
        dark: Swatch(
            background: RGB(0x0B0912), bar: RGB(0x120F1D), card: RGB(0x191528),
            field: RGB(0x241E38), raised: RGB(0x28223E), line: RGB(0x2A2440),
            text: RGB(0xEDEAF5), dim: RGB(0xA8A1C0), faint: RGB(0x7E7799),
            accent: RGB(0xA592F2), accentBright: RGB(0xB9A8FA), onAccent: RGB(0x120D24),
            done: RGB(0x76C7C0), danger: RGB(0xE87D9D), warning: RGB(0xDEC07B), info: RGB(0x8EB2EB), record: RGB(0xDEC07B)),
        light: Swatch(
            background: RGB(0xF3F1F8), bar: RGB(0xEAE7F2), card: RGB(0xDEDAEA),
            field: RGB(0xD0CBE0), raised: RGB(0xD0CBE0), line: RGB(0xC6C0D8),
            text: RGB(0x1A1628), dim: RGB(0x47405E), faint: RGB(0x625B7A),
            accent: RGB(0x5B3FC4), accentBright: RGB(0x6A4FD0), onAccent: RGB(0xFFFFFF),
            done: RGB(0x17655F), danger: RGB(0xA82556), warning: RGB(0x7A5A12), info: RGB(0x2F5596), record: RGB(0x7A5A12)),
        extras: [
            "coral": Extra(dark: RGB(0xE39A7C), light: RGB(0x9C4A26)),
            "moss": Extra(dark: RGB(0x9DC08B), light: RGB(0x3D6B2A)),
            "sand": Extra(dark: RGB(0xD9BC7A), light: RGB(0x7A5A12)),
            "dusk": Extra(dark: RGB(0x8FB0E8), light: RGB(0x2F5596)),
            "plateInk": Extra(dark: RGB(0x161B2E), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "moon": Extra(dark: RGB(0x8FB3D9), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
        ])

    /// Almanac: in dark, its tarot deck (black card stock, gold foil, warm white ink); in light, ivory paper with ink
    /// text and one vermilion accent (the Juice direction "A, ivory serif", December 2026). The dark muted text was
    /// the ink at 62%; here it is that blend as a solid. The dark field, raised, faint and status values are new: the
    /// app had none.
    /// Light differs from the mockup where the mockup can't be read: dim is `#6B6A63` (its `#86857E` is 3.7:1 on a
    /// card), faint `#8F8D86` (its `#B5B3AC` is 2.1:1), and the accent `#C23B23` (its `#E04B31` is 4.0:1 as text on
    /// a card and 4.0:1 under white ink). The mockup's vermilion survives as the `accentFill` extra, for what is
    /// drawn and not read (today's circle, the now line: put `RGB.ink` on it, which is black at 4.5:1); in dark it
    /// is the gold accent. Light cards are outlined, dark cards flat. The band (weekend columns) is a gold wash:
    /// the accent at 14% in dark, the mockup's health gold `#D9A441` at 18% in light.
    /// Titles are set in Libre Caslon Display when the app bundles it, else Baskerville. Extras: `accentFill` and
    /// the widget's plate (plateInk is its ground).
    static let almanac = SharedTheme(
        name: "Almanac",
        dark: Swatch(
            background: RGB(0x0B0A08), bar: RGB(0x0F0D0A), card: RGB(0x15130F),
            field: RGB(0x1D1A14), raised: RGB(0x262219), line: RGB(0x2A261D),
            text: RGB(0xF2EDE3), dim: RGB(0x9A9790), faint: RGB(0x6E6B64),
            accent: RGB(0xC2A453), accentBright: RGB(0xD0B56A), onAccent: RGB(0x0B0A08),
            done: RGB(0x8FB68A), danger: RGB(0xD47C68), warning: RGB(0xD39A5E), info: RGB(0x90A8CA), record: RGB(0xC2A453)),
        light: Swatch(
            background: RGB(0xFAF9F6), bar: RGB(0xEEECE7), card: RGB(0xFFFFFF),
            field: RGB(0xEFEDE8), raised: RGB(0xEEECE7), line: RGB(0xE7E5DF),
            text: RGB(0x161614), dim: RGB(0x6B6A63), faint: RGB(0x8F8D86),
            accent: RGB(0xC23B23), accentBright: RGB(0xD2442B), onAccent: RGB(0xFFFFFF),
            done: RGB(0x2C7A4B), danger: RGB(0xB3261E), warning: RGB(0x8A5A00), info: RGB(0x2F6F7C), record: RGB(0x8A6400)),
        titleDesign: .serif,
        extras: [
            "accentFill": Extra(dark: RGB(0xC2A453), light: RGB(0xE04B31), isSurface: true),
            "plateInk": Extra(dark: RGB(0x161B2E), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
        ],
        titleFace: TitleFace(regular: "LibreCaslonDisplay-Regular", bold: "LibreCaslonDisplay-Regular",
                             fallbackRegular: "Baskerville", fallbackBold: "Baskerville-SemiBold"),
        lightCardStyle: .outlined,
        band: BandTint(RGB(0xC2A453), opacity: 0.14), lightBand: BandTint(RGB(0xD9A441), opacity: 0.18))

    /// Omen: the tarot ink ground with lavender text and a gold accent. Dark only. The card, field, raised, faint and
    /// status values are new: the app had none. Extras: the temperature ramp's stops (aqua, gold, orchid) and the
    /// engraved plate the home-screen widgets share (plateInk is its ground).
    static let omen = SharedTheme(
        name: "Omen",
        dark: Swatch(
            background: RGB(0x0B0A08), bar: RGB(0x0F0E0D), card: RGB(0x151418),
            field: RGB(0x1D1C22), raised: RGB(0x27262E), line: RGB(0x3A3A3A),
            text: RGB(0xECE8F8), dim: RGB(0x9D94C8), faint: RGB(0x6F6A8A),
            accent: RGB(0xF2C94C), accentBright: RGB(0xF6D774), onAccent: RGB(0x0B0A08),
            done: RGB(0x7FD6CF), danger: RGB(0xE8788F), warning: RGB(0xF2C94C), info: RGB(0x8FB0E8), record: RGB(0xF2C94C)),
        extras: [
            "aqua": Extra(dark: RGB(0x7FD6CF)),
            "gold": Extra(dark: RGB(0xF2C94C)),
            "orchid": Extra(dark: RGB(0xD97BB0)),
            "plateInk": Extra(dark: RGB(0x33290F), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C)),
            "bone": Extra(dark: RGB(0xE8DCC0)),
            "plateMuted": Extra(dark: RGB(0x8D8A80)),
            "ember": Extra(dark: RGB(0xCF6F45)),
            "moonsilver": Extra(dark: RGB(0xB8B4D8)),
            "verdigris": Extra(dark: RGB(0x6AA89A)),
        ])

    /// Sprig: the system look with the icon's sage (dark) and teal (light) as the accent and its star gold as record.
    /// Grounds, separators and labels are the platform's own colors. Extras: the widget's plate (plateInk is its ground) and
    /// indigo, the archive swipe action's tint; and the topic groups' colors from the Juice redesign (direction A), for
    /// `FilterChip.tint(_:)` and a `Chip(color:)`: topicTech, topicIdeas, topicLife, topicMaking and topicOther.
    static let sprig = SharedTheme.system(
        name: "Sprig",
        dark: Accent(RGB(0x6AA89A), bright: RGB(0x7DB8AA), on: RGB(0x0F2321)),
        light: Accent(RGB(0x1F6F62), bright: RGB(0x257D6F), on: RGB(0xFFFFFF)),
        extras: [
            "plateInk": Extra(dark: RGB(0x0F2321), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "sage": Extra(dark: RGB(0x6AA89A), on: "plateInk"),
            "ember": Extra(dark: RGB(0xCF6F45), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
            "indigo": Extra(dark: RGB(0x7D7AFF), light: RGB(0x5856D6)),
            "topicTech": Extra(dark: RGB(0x7DB8AA), light: RGB(0x1F6F62)),
            "topicIdeas": Extra(dark: RGB(0x9491FF), light: RGB(0x4B49C8)),
            "topicLife": Extra(dark: RGB(0xE2855E), light: RGB(0xB34922)),
            "topicMaking": Extra(dark: RGB(0xD9B96A), light: RGB(0x8A6814)),
            "topicOther": Extra(dark: RGB(0x98989F), light: RGB(0x6B6B6E)),
        ],
        // The system look's controls: rounded rectangles, compact, a soft outlined accent while on, as the controls
        // sheet's second theme drew them (design/controls/a.html).
        controls: ControlLook(shape: .rounded, density: .compact, active: .outlined, resting: .filled, indicator: .chevron))

    /// Tend: the system look (platform grounds, lines and text) with its Juice pick's colors (direction C, "One clear
    /// Keep", 5 Dec 2026): a leaf green accent, and its own status colors in both appearances. Every value as drawn
    /// (`scripts/juice-palette` proposed no change).
    static let tend: SharedTheme = {
        var theme = SharedTheme.system(
            name: "Tend",
            dark: Accent(RGB(0x8EE06C), bright: RGB(0xA8F088), on: RGB(0x0B2012)),
            light: Accent(RGB(0x226B44), bright: RGB(0x2B8253), on: RGB(0xFFFFFF)))
        (theme.dark.done, theme.dark.danger, theme.dark.warning, theme.dark.info, theme.dark.record)
            = (RGB(0x32D75B), RGB(0xFF4D42), RGB(0xFFB340), RGB(0x409CFF), RGB(0xFFD60A))
        theme.light?.done = RGB(0x1E7B34)
        theme.light?.danger = RGB(0xC81E2B)
        theme.light?.warning = RGB(0xA34E00)
        theme.light?.info = RGB(0x0047CC)
        theme.light?.record = RGB(0x855B00)
        return theme
    }()

    /// Hecate: the system look with a deep violet accent (the agent-orchestration app; its own request, 6 Dec 2026).
    /// Light `#6B4FBF`, dark `#A893F0`. Extras: the Mac's look A (its Juice pick, 6 Dec 2026, drawn dark only), copied
    /// 1:1 from the drawing: the grounds and lines as surfaces, and its greys and four status colors as text. Their
    /// light values are only there to read on a light card; the Mac window draws dark.
    static let hecate = SharedTheme.system(
        name: "Hecate",
        dark: Accent(RGB(0xA893F0), bright: RGB(0xBCABF5), on: RGB(0x140B2E)),
        light: Accent(RGB(0x6B4FBF), bright: RGB(0x7C62CC), on: RGB(0xFFFFFF)),
        extras: [
            // Grounds and lines: what things sit on.
            "aWindow": Extra(dark: RGB(0x0B0E0D), isSurface: true),
            "aSidebar": Extra(dark: RGB(0x1B1D1E), isSurface: true),
            "aNewButton": Extra(dark: RGB(0x191B1B), isSurface: true),
            "aBubble": Extra(dark: RGB(0x1C1D1E), isSurface: true),
            "aInput": Extra(dark: RGB(0x1C1E1D), isSurface: true),
            "aPressed": Extra(dark: RGB(0x252827), isSurface: true),
            "aActiveRow": Extra(dark: RGB(0x000000), isSurface: true),
            "aHoverRow": Extra(dark: RGB(0xFFFFFF), isSurface: true, opacity: 0.04),
            "aTaskCard": Extra(dark: RGB(0x111312), isSurface: true),
            "aTaskCardBorder": Extra(dark: RGB(0x1E201F), isSurface: true),
            "aHeaderRule": Extra(dark: RGB(0x161817), isSurface: true),
            "aRule": Extra(dark: RGB(0x242424), isSurface: true),
            "aInputBorder": Extra(dark: RGB(0x242625), isSurface: true),
            "aInputFocus": Extra(dark: RGB(0x383B3A), isSurface: true),
            "aDenyBorder": Extra(dark: RGB(0x3A3D3C), isSurface: true),
            "aStopBorder": Extra(dark: RGB(0x2E302F), isSurface: true),
            "aStopPressed": Extra(dark: RGB(0x555857), isSurface: true),
            "aWhite": Extra(dark: RGB(0xFFFFFF), isSurface: true),
            // Text and marks, lightest to dimmest, then the status colors.
            "aInk": Extra(dark: RGB(0xEEEEEE), light: RGB(0x1A1A1A)),
            "aRowText": Extra(dark: RGB(0xC4C4C4), light: RGB(0x333333)),
            "aSecondary": Extra(dark: RGB(0x999999), light: RGB(0x595959)),
            "aLabel": Extra(dark: RGB(0x929292), light: RGB(0x5C5C5C)),
            "aHeader": Extra(dark: RGB(0x8E8E8E), light: RGB(0x5E5E5E)),
            "aCosts": Extra(dark: RGB(0x8A8A8A), light: RGB(0x606060)),
            "aPlaceholder": Extra(dark: RGB(0x858585), light: RGB(0x646464)),
            "aTime": Extra(dark: RGB(0x7B7B7B), light: RGB(0x6A6A6A)),
            "aMuted": Extra(dark: RGB(0x777777), light: RGB(0x6E6E6E)),
            "aWorking": Extra(dark: RGB(0x0098D6), light: RGB(0x0072A3)),
            "aWaiting": Extra(dark: RGB(0xD4A72C), light: RGB(0x8A6400)),
            "aDone": Extra(dark: RGB(0x00875A)),
            "aFailed": Extra(dark: RGB(0xD63039)),
        ],
        cardStyle: .outlined)

    /// Haunt: the system look with a bluish indigo accent (accentBright the softer violet of its Juice pick, Nocturne). Light is the app's indigo a shade darker (`#5C5EDB` is 4.4:1
    /// on a field); the dark value is new and lighter, because that indigo is 3.3:1 on a dark card. Extras: the list colors (sun for want, teal for
    /// been, sky for none), darker in light so they read on a card as text; sunFill, the yellow that stays yellow in
    /// light, for what is drawn and not read (a filled star, the want dot, a button's fill: 1.9:1 on a light card,
    /// because no yellow reaches 3:1 there, so never text; put `RGB.ink` on it); the seven cuisine-family hues, the
    /// app's own values in both appearances (decoration beside a symbol and a name: 2.1 to 3.1:1 on a light card);
    /// and the widget's plate.
    static let haunt = SharedTheme.system(
        name: "Haunt",
        dark: Accent(RGB(0x8E90F5), bright: RGB(0xB3B6F9), on: RGB(0x0F1030)),
        light: Accent(RGB(0x5759D6), on: RGB(0xFFFFFF)),
        extras: [
            "sun": Extra(dark: RGB(0xEDBD38), light: RGB(0x8A6400)),
            "sunFill": Extra(dark: RGB(0xEDBD38), light: RGB(0xE5A800), isSurface: true),
            "cuisineEastAsian": Extra(dark: RGB(0xE85C54), isSurface: true),
            "cuisineSoutheastAsian": Extra(dark: RGB(0xF28F33), isSurface: true),
            "cuisineSouthAsian": Extra(dark: RGB(0xE066A8), isSurface: true),
            "cuisineLatin": Extra(dark: RGB(0x70BA4D), isSurface: true),
            "cuisineAmerican": Extra(dark: RGB(0x8F9CB5), isSurface: true),
            "cuisineCoffee": Extra(dark: RGB(0xBD8C61), isSurface: true),
            "cuisineBars": Extra(dark: RGB(0xB86BE6), isSurface: true),
            "teal": Extra(dark: RGB(0x33A89E), light: RGB(0x1F7A72)),
            "sky": Extra(dark: RGB(0x4F94DB), light: RGB(0x2F6FB0)),
            "plateInk": Extra(dark: RGB(0x161B2E), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "moon": Extra(dark: RGB(0x8FB3D9), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
        ])

    /// Cauldron's fire plate: oxblood ground, cream text, brass as the one accent. Dark only. The bar, field, faint,
    /// done, warning and info values are new: the app had none. Cards are outlined with a 1 pt line, as its Juice pick
    /// (direction B, one-line rows, 5 Dec 2026) draws them. Extras: reason1 to reason6, the muted tag colors for a
    /// meal's free-text reason (dinner, breakfast and snacks from the mockup, then a slate, a mauve and a teal of the
    /// same family), drawn as soft `Chip(reason, color:)`s; the app picks one per reason by a stable hash.
    static let cauldron = SharedTheme(
        name: "Cauldron",
        dark: Swatch(
            background: RGB(0x190909), bar: RGB(0x1E0D0D), card: RGB(0x241111),
            field: RGB(0x2B1615), raised: RGB(0x321A19), line: RGB(0x462D29),
            text: RGB(0xEFE5D2), dim: RGB(0xBDAB96), faint: RGB(0x8F7A6E),
            accent: RGB(0xD9B165), accentBright: RGB(0xE3C07C), onAccent: RGB(0x250E0E),
            done: RGB(0x86D3AA), danger: RGB(0xF6838E), warning: RGB(0xE8A15C), info: RGB(0x86B9D8), record: RGB(0xD9B165)),
        extras: [
            "reason1": Extra(dark: RGB(0xD49A89)),
            "reason2": Extra(dark: RGB(0xC9B37C)),
            "reason3": Extra(dark: RGB(0x9BB89E)),
            "reason4": Extra(dark: RGB(0x9AAFC9)),
            "reason5": Extra(dark: RGB(0xC29ABB)),
            "reason6": Extra(dark: RGB(0x8DBDB6)),
        ],
        cardStyle: .outlined)

    /// Stacks: Night in dark (warm brown-blacks and parchment, no blue, for late reading) and Paper in light (daytime
    /// reading). The library pins dark; the reader pins whichever the reader chose, or uses `.midnightSun`.
    /// Secondary and faint text are a little stronger than the app's originals, and Paper's accent is darker, so they
    /// pass the contrast tests. Titles are serif. Extras: the highlight tints, the widget's marigold and plate, and the
    /// drawn covers' six bookcloths (oxblood, tobacco, moss, teal, plum, umber) with stampInk, the title stamped on them.
    static let stacks = SharedTheme(
        name: "Stacks",
        dark: Swatch(
            background: RGB(0x0F0A07), bar: RGB(0x130D08), card: RGB(0x171009),
            field: RGB(0x1D150C), raised: RGB(0x231A10), line: RGB(0x35281A),
            text: RGB(0xBEA27A), dim: RGB(0x927F5E), faint: RGB(0x6D5E4C),
            accent: RGB(0xC98A35), accentBright: RGB(0xD49A4A), onAccent: RGB(0x0F0A07),
            done: RGB(0x9DB07A), danger: RGB(0xE0806A), warning: RGB(0xD9A04E), info: RGB(0x8FA39A), record: RGB(0xC98A35)),
        light: Swatch(
            background: RGB(0xF6F1E7), bar: RGB(0xEFE8DA), card: RGB(0xEFE8DA),
            field: RGB(0xE6DCCB), raised: RGB(0xE6DCCB), line: RGB(0xD6CAB4),
            text: RGB(0x2B2A27), dim: RGB(0x656056), faint: RGB(0x8B8478),
            accent: RGB(0x7C5C0B), accentBright: RGB(0x976F18), onAccent: RGB(0xFFFFFF),
            done: RGB(0x3F6B2E), danger: RGB(0xA8432C), warning: RGB(0x8A5A00), info: RGB(0x4A5F6B), record: RGB(0x85620B)),
        titleDesign: .serif,
        extras: [
            "highlightYellow": Extra(dark: RGB(0xFFCC33), isSurface: true),
            "highlightBlue": Extra(dark: RGB(0x6EA8FF), isSurface: true),
            "highlightGreen": Extra(dark: RGB(0x7EE0A1), isSurface: true),
            "highlightPink": Extra(dark: RGB(0xFF8FB1), isSurface: true),
            "highlightPurple": Extra(dark: RGB(0xC792EA), isSurface: true),
            "marigold": Extra(dark: RGB(0xB6A255), light: RGB(0x7A6A30)),
            "plateInk": Extra(dark: RGB(0x33290F), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "ember": Extra(dark: RGB(0xCF6F45), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
            "clothOxblood": Extra(dark: RGB(0x4A1F1B), isSurface: true),
            "clothTobacco": Extra(dark: RGB(0x4A3018), isSurface: true),
            "clothMoss": Extra(dark: RGB(0x2F3A22), isSurface: true),
            "clothTeal": Extra(dark: RGB(0x1D3433), isSurface: true),
            "clothPlum": Extra(dark: RGB(0x3B2234), isSurface: true),
            "clothUmber": Extra(dark: RGB(0x3D2A1C), isSurface: true),
            "stampInk": Extra(dark: RGB(0xE6D3B3), on: "clothTobacco"),
        ])

    /// The Stacks covers' bookcloth extras, in the order the app picks from.
    static let stacksCloths = ["clothOxblood", "clothTobacco", "clothMoss", "clothTeal", "clothPlum", "clothUmber"]

    /// Daily: the host app for the article, word and poem of the day widgets. Grounds and roles are Midnight Sun's, dark
    /// and light. Extras: the widgets' engraved plate on the air tile (plateInk is its ground; bronze, as Omen and
    /// Stacks use) with brass, bone, ember, plateMuted and air's second colour, lavender (the plate-icons name;
    /// Omen calls the same value moonsilver).
    static let daily = SharedTheme(
        name: "Daily",
        dark: SharedTheme.midnightSun.dark,
        light: SharedTheme.midnightSun.light,
        extras: [
            "plateInk": Extra(dark: RGB(0x33290F), isSurface: true),
            "brass": Extra(dark: RGB(0xC9A85C), on: "plateInk"),
            "bone": Extra(dark: RGB(0xE8DCC0), on: "plateInk"),
            "ember": Extra(dark: RGB(0xCF6F45), on: "plateInk"),
            "plateMuted": Extra(dark: RGB(0x8D8A80), on: "plateInk"),
            "lavender": Extra(dark: RGB(0xB8B4D8), on: "plateInk"),
        ])

    /// The plate an element draws on a widget: its ground (the plate icons' tile) and its own colour (fire's ember,
    /// earth's sage, air's lavender, water's moon blue), the same values as the app themes' plate extras.
    static func plateValues(_ element: PlateElement) -> (ground: RGB, ink: RGB) {
        switch element {
        case .fire: (RGB(0x2A1518), RGB(0xCF6F45))
        case .earth: (RGB(0x0F2321), RGB(0x6AA89A))
        case .air: (RGB(0x33290F), RGB(0xB8B4D8))
        case .water: (RGB(0x161B2E), RGB(0x8FB3D9))
        }
    }

    /// The plates' line work, text and notes: the same on every element.
    static let plateBrass = RGB(0xC9A85C)
    static let plateBone = RGB(0xE8DCC0)
    static let plateMutedValue = RGB(0x8D8A80)

    /// Every theme above, for tests and previews.
    static let all: [SharedTheme] = [.midnightSun, .forge, .coinbox, .ledger, .grimoire, .practice, .almanac, .omen, .sprig, .tend, .haunt, .cauldron, .stacks, .hecate, .daily]
}
