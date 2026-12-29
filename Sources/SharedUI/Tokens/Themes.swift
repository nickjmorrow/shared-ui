/// The app themes. Their values live in the look files (`looks/standard.json` is today's look; `scripts/reskin`
/// resolves each into `Resources/Looks`), so a new look reskins every app at once; change a value there, not here or in
/// an app. Each theme below is the one with that key in `SharedLook.current`. Contrast for each one, in every look, is
/// checked by `ThemeContrastTests`.
public extension SharedTheme {
    /// Midnight Sun: navy with a sunshine accent. Dark values from dotfiles/themes/midnight-sun/palette.json,
    /// light values from Grimoire's midnight-sun-light.json.
    static var midnightSun: SharedTheme { SharedLook.current.theme("midnightSun") }

    /// Forge's Studio Glass: near-black warm ground with a vermilion glow, cream glass cards, one vermilion for the
    /// accent and for done (a ticked row is tinted with it). Dark only. Cards, list rows and stat tiles are cream at a
    /// low opacity with a cream hairline (`glass`); `card`, `field` and `raised` are their opaque equivalents over
    /// `background`. The screen ground is a gradient with the accent glowing near the top trailing corner (`ambient`).
    /// Extras: the widget and Live Activity plate (plateInk is its ground), unchanged from the oxblood look.
    static var forge: SharedTheme { SharedLook.current.theme("forge") }

    /// Coinbox's ember: indigo ink with a fire accent, gold for warnings and records, rounded money figures. Dark only.
    /// Extras: the widget's plate (plateInk is its ground; the widget's old names ember, mint, rose and dim are brass,
    /// bone, ember and plateMuted).
    static var coinbox: SharedTheme { SharedLook.current.theme("coinbox") }

    /// Ledger's Vault: warm graphite and ivory with gold leaf, serif titles. Its bars and sidebar sit darker than the
    /// content ground. Dark only, figures monospaced. accentBright and record are Ledger's yellow, warning its orange, onAccent its bar.
    /// Cards are outlined with a 1 pt line, as its Juice pick (direction A, 5 Dec 2026) draws them. Extras: the widget's
    /// plate (plateInk is its ground).
    static var ledger: SharedTheme { SharedLook.current.theme("ledger") }

    /// Grimoire's Quiet Studio (its Juice pick, direction 3, 5 Dec 2026): cool graphite grounds with a clear blue
    /// accent, every value as drawn (`scripts/juice-palette` proposed no change) but dark raised, moved from the
    /// mockup's `#282F3C` to `#242A35` so it sits under the line color, as separators on it need. info is the accent, as in the mockup;
    /// record is warning. Cards are outlined in both appearances (journal days and page bodies sit in framed cards,
    /// `CardDensity.roomy`). Titles are Plus Jakarta Sans, SemiBold and Bold, which SharedUI carries (SIL OFL); Helvetica
    /// Neue if it cannot load. Extras: tag, code and the
    /// code block's ground.
    static var grimoire: SharedTheme { SharedLook.current.theme("grimoire") }

    /// Practice's Nightshade, as its Juice pick redraws it in dark (direction B, "edged cards", 5 Dec 2026; every value as
    /// drawn but raised, moved from the mockup's `#2C2544` to `#28223E` so it sits under the line color): violet-black
    /// ground with one quiet violet light; light is the same violet on lavender
    /// paper. done is its sea-glass, danger its rose, warning and record its sand, info its dusk. Extras: the step-kind
    /// tints, drawn on icons and dots, never on text.
    static var practice: SharedTheme { SharedLook.current.theme("practice") }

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
    static var almanac: SharedTheme { SharedLook.current.theme("almanac") }

    /// Omen: the tarot ink ground with lavender text and a gold accent. Dark only. The card, field, raised, faint and
    /// status values are new: the app had none. Extras: the temperature ramp's stops (aqua, gold, orchid) and the
    /// engraved plate the home-screen widgets share (plateInk is its ground).
    static var omen: SharedTheme { SharedLook.current.theme("omen") }

    /// Sprig: the system look with the icon's sage (dark) and teal (light) as the accent and its star gold as record.
    /// Grounds, separators and labels are the platform's own colors. Extras: the widget's plate (plateInk is its ground) and
    /// indigo, the archive swipe action's tint; and the topic groups' colors from the Juice redesign (direction A), for
    /// `FilterChip.tint(_:)` and a `Chip(color:)`: topicTech, topicIdeas, topicLife, topicMaking and topicOther.
    static var sprig: SharedTheme { SharedLook.current.theme("sprig") }

    /// Tend: the system look (platform grounds, lines and text) with its Juice pick's colors (direction C, "One clear
    /// Keep", 5 Dec 2026): a leaf green accent, and its own status colors in both appearances. Every value as drawn
    /// (`scripts/juice-palette` proposed no change).
    static var tend: SharedTheme { SharedLook.current.theme("tend") }

    /// Hecate: the system look with a deep violet accent (the agent-orchestration app; its own request, 6 Dec 2026).
    /// Light `#6B4FBF`, dark `#A893F0`. Extras: the Mac's look A (its Juice pick, 6 Dec 2026, drawn dark only), copied
    /// 1:1 from the drawing: the grounds and lines as surfaces, and its greys and four status colors as text. Their
    /// light values are only there to read on a light card; the Mac window draws dark.
    static var hecate: SharedTheme { SharedLook.current.theme("hecate") }

    /// Haunt: the system look with a bluish indigo accent (accentBright the softer violet of its Juice pick, Nocturne). Light is the app's indigo a shade darker (`#5C5EDB` is 4.4:1
    /// on a field); the dark value is new and lighter, because that indigo is 3.3:1 on a dark card. Extras: the list colors (sun for want, teal for
    /// been, sky for none), darker in light so they read on a card as text; sunFill, the yellow that stays yellow in
    /// light, for what is drawn and not read (a filled star, the want dot, a button's fill: 1.9:1 on a light card,
    /// because no yellow reaches 3:1 there, so never text; put `RGB.ink` on it); the seven cuisine-family hues, the
    /// app's own values in both appearances (decoration beside a symbol and a name: 2.1 to 3.1:1 on a light card);
    /// and the widget's plate.
    static var haunt: SharedTheme { SharedLook.current.theme("haunt") }

    /// Lore: the system look with the vermilion of its plate icon as the accent (the research library's Mac app,
    /// 16 Dec 2026). Dark `#E08A62` with a deep plum label on it, light `#A8492A` with white. No extras.
    static var lore: SharedTheme { SharedLook.current.theme("lore") }

    /// Lantern (the lights app): its Juice pick, scheme B "Obsidian & warm brass" (28 Dec 2026). Violet-black grounds
    /// with a warm brass accent in dark, warm paper with a deep bronze in light; cards outlined with a 1 pt line in
    /// both. No extras. The palette is written by `scripts/juice-theme lantern <mockup.html>`, so another scheme is one
    /// command away; then the contrast tests say what to nudge. Nudged from the drawing: dark raised `#2A2431` (drawn
    /// `#2D2735`, above the line); light accent `#84613C` (`#8A653E`, 4.2:1 on a field), accentBright `#8F6C49`
    /// (`#A37B50`, white on it 3.8:1) and warning `#AC500A` (`#B45309`, 4.46:1 on the background).
    static var lantern: SharedTheme { SharedLook.current.theme("lantern") }

    /// Cauldron's fire plate: oxblood ground, cream text, brass as the one accent. Dark only. The bar, field, faint,
    /// done, warning and info values are new: the app had none. Cards are outlined with a 1 pt line, as its Juice pick
    /// (direction B, one-line rows, 5 Dec 2026) draws them. Extras: reason1 to reason6, the muted tag colors for a
    /// meal's free-text reason (dinner, breakfast and snacks from the mockup, then a slate, a mauve and a teal of the
    /// same family), drawn as soft `Chip(reason, color:)`s; the app picks one per reason by a stable hash.
    static var cauldron: SharedTheme { SharedLook.current.theme("cauldron") }

    /// Stacks: Night in dark (warm brown-blacks and parchment, no blue, for late reading) and Paper in light (daytime
    /// reading). The library pins dark; the reader pins whichever the reader chose, or uses `.midnightSun`.
    /// Secondary and faint text are a little stronger than the app's originals, and Paper's accent is darker, so they
    /// pass the contrast tests. Titles are serif. Extras: the highlight tints, the widget's marigold and plate, and the
    /// drawn covers' six bookcloths (oxblood, tobacco, moss, teal, plum, umber) with stampInk, the title stamped on them.
    static var stacks: SharedTheme { SharedLook.current.theme("stacks") }

    /// The Stacks covers' bookcloth extras, in the order the app picks from.
    static let stacksCloths = ["clothOxblood", "clothTobacco", "clothMoss", "clothTeal", "clothPlum", "clothUmber"]

    /// Daily: the host app for the article, word and poem of the day widgets. Grounds and roles are Midnight Sun's, dark
    /// and light. Extras: the widgets' engraved plate on the air tile (plateInk is its ground; bronze, as Omen and
    /// Stacks use) with brass, bone, ember, plateMuted and air's second colour, lavender (the plate-icons name;
    /// Omen calls the same value moonsilver).
    static var daily: SharedTheme { SharedLook.current.theme("daily") }

    /// The plate an element draws on a widget, in the current look: its ground (the plate icons' tile) and its own
    /// colour (fire's ember, earth's sage, air's lavender, water's moon blue), the same values as the app themes' plate
    /// extras.
    static func plateValues(_ element: PlateElement) -> (ground: RGB, ink: RGB) {
        let own = SharedLook.current.plate.element(element)
        return (own.ground, own.ink)
    }

    /// The plates' line work, text and notes in the current look.
    static var plateBrass: RGB { SharedLook.current.plate.line }
    static var plateBone: RGB { SharedLook.current.plate.text }
    static var plateMutedValue: RGB { SharedLook.current.plate.muted }

    /// Every theme above, for tests and previews.
    static var all: [SharedTheme] { SharedLook.current.order.map(SharedLook.current.theme) }
}
