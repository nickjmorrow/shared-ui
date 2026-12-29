# Juice and SharedUI

Juice (the `mcp__juice__*` tools) returns HTML mockups from a brief. A session picks a direction with the owner and builds it in SwiftUI. This page is how those directions stay inside SharedUI, so the apps remain one family.

The rule: **a picked direction lands in the package, not in the app.** New colors go into the app's theme in `looks/standard.json`, a new face into the theme's title or figure design, a new component into `Sources/SharedUI/Components`. The app then takes a release. App-local styling of a Juice pick is a lint failure waiting to happen and is not allowed.

## Start here: an app chat redesigning its app

Coinbox, Cauldron, Grimoire, Haunt, Ledger, Practice and Tend are each moving to the newest SharedUI and taking a
Juice redesign (the owner's ask, 5 Dec 2026). Each app chat does its own steps; the shared-ui chat owns the package.

1. **Move to the newest release first.** Bump `from:` to the newest tag (the README's install line names it), update
   `Package.resolved`, run `lint/sync`, and work through every "Moving from…" section in
   [adopting.md](adopting.md) between your version and the newest. Build and run `scripts/check` in the app.
2. **Brief** (step 1 below): his words plus `docs/reference/<theme>.brief.txt` unchanged, plus the theme's PNG.
3. **Directions** (step 2): `count` 2 to 4, saved to `design/juice/<letter>.html` in the app repo.
4. **Preview and one dashboard question** (step 3), with `project` set to your app's id.
5. **Send the pick to the shared-ui chat** (step 4) through the orchestrator, even when you think nothing needs a
   release: the palette check (step 5) runs there, and a new color, face or component lands in SharedUI, never in
   the app.
6. **Build** (step 7) once the release is out: roles, components and theme extras only. A one-off look in the app
   (a hex value, a hand-made chip, a fixed font size) is what the lint and the spot-check after you finish look for.

One writer at a time on this repo: app chats never commit here; they ask, and the shared-ui chat releases.

## What Juice can be given

`create_generation` takes a text `prompt` (up to 32,000 characters), up to four `images` (https URLs or data URIs) and up to five `reference_ids` (earlier generations in the account whose look to build on). It takes no CSS or HTML file. So SharedUI reaches it three ways, all generated from the package's own values by `scripts/design-reference` into [docs/reference](reference):

| File | What it is | How to hand it to Juice |
| --- | --- | --- |
| `<theme>.brief.txt` | The constraints as text: what is fixed, what is open, the theme's current values | Paste it at the end of the `prompt` |
| `<theme>.png` | The tokens and components drawn in that theme | Pass its URL in `images`: `https://raw.githubusercontent.com/nickjmorrow/shared-ui/main/docs/reference/<theme>.png` |
| `<theme>.html`, `tokens.css` | The same as HTML and CSS custom properties (`--color-accent`, `--space-l`, `--radius-card`, `.chip`, `.card`…) | For you to read and to compare a mockup against; Juice can't take it |

Themes: `almanac`, `cauldron`, `coinbox`, `forge`, `grimoire`, `haunt`, `ledger`, `midnight-sun`, `omen`, `practice`, `sprig`, `stacks`, `tend`, `hecate`.

`scripts/check` fails when these files differ from the code, so they are always current on `main`.

## The one way to do a redesign

Seven steps, each owned by one chat. **Tested** means run on 5 Dec 2026 against real files. Every step has now run
end to end once, on Sprig. A generation costs about $0.83 of the owner's Juice credit: check `get_account` first.

| # | Step | Who | Status |
|---|---|---|---|
| 1 | Brief | app chat | **tested**: Sprig's brief sent to Juice on 5 Dec 2026 (below) |
| 2 | Directions from Juice | app chat | **tested** once (one Sprig direction, `gen_kkjLBx73jyghmsaxmfzYUCmz`) |
| 3 | A preview page and one question | app chat | **tested** on Sprig's three directions (5 Dec): rendered, published, one dashboard question |
| 4 | Send the pick here | app chat → shared-ui chat | tested by hand (Almanac, 0.5.4; Sprig, 0.5.12) |
| 5 | Palette out of the mockup | shared-ui chat | **tested**: `scripts/juice-palette` on Almanac's `design/juice/a.html` (below) |
| 6 | Release | shared-ui chat | tested (0.5.4 to 0.5.8) |
| 7 | Build | app chat | **tested**: Sprig built direction A on 0.5.12 (`ae182d1`); Forge built Studio Glass on 0.5.10 (`286b657`) |

### 1. Brief

Write the request in the owner's own words (the screens, the sample content, the feel he asked for: for these apps
"polished, modern, Apple-like", never "vibe coded"), then append `docs/reference/<theme>.brief.txt` unchanged and
pass the theme's PNG as an image (`https://raw.githubusercontent.com/nickjmorrow/shared-ui/main/docs/reference/<theme>.png`).
Name only real content; Juice invents none well. Sample data only, never his.

What the brief fixes: the spacing scale, the radii, the text roles and their sizes, the color roles (one value per
role, with contrast minimums, including text on its own soft tint), 44 pt targets, the motion rule, and the
components that exist by name. What it leaves open: the palette, the title and figure faces, and new components
drawn from the same spacing, radii and roles. It asks Juice to declare the palette as `--color-<role>` on `:root`.

### 2. Directions

`create_generation` with `count` 2 to 4 for distinct directions (a generation costs about $0.83; check
`get_account` first and stop if the credit won't cover the count). `wait_for_generation`, then save each direction's
HTML with `get_generation_download_url` into the app repo at `design/juice/<letter>.html`. Later generations for the
same app pass the picked one's id in `reference_ids` and still append the brief.

### 3. Preview page and one question

Render each direction with headless Chrome: `--headless=new --hide-scrollbars --virtual-time-budget=5000
--window-size=1200,1400 --screenshot=<png> file://<html>`. Juice pages animate in (so without the time budget the
capture is half-drawn) and centre a phone-wide column with its own margins (so a 430 window clips it); crop to the
column if needed. Never a simulator and never a window brought to the front. Publish one
private page with the directions side by side, each with its letter and a two-line description, and put **one**
question on the dashboard: "Which direction for <app>?" with the default the chat recommends and the page's link in
the question. Nothing in the preview may hold his real data.

**What the first briefed generation did** (Sprig Inbox, 5 Dec 2026, about $0.90): it declared all 17
`--color-<role>` values on `:root`, and `scripts/juice-palette` read every one back with nothing to change (it kept
Sprig's light values exactly, as the brief says this app keeps the platform's grounds). It used the brief's spacing,
radii, text roles and component names, sample items only, and answered his feedback with a two-column grid of all 13
topics instead of a sideways scroller. Two misses, both now covered: it colored the topic groups with status roles
(warning, danger, info, record), so the brief now says status colors mean status only; and two-column tiles cut
"Cooking and baking" and "Games and streaming" short, which the app chat should fix when building.

### 4. Send the pick here

Before building, the app chat sends the shared-ui chat (a cross-session message, through the orchestrator):

1. The app, the generation id and the saved HTML's path.
2. The palette: nothing to write by hand; step 5 reads it. Say if an appearance is new (a dark-only app gaining light).
3. Faces: the title and figure face if they changed, with the PostScript names if not a system design. A font file
   that must be downloaded needs the owner's yes first.
4. Components that don't exist: each one's name, where it appears, its measures in tokens, and which other apps could
   use it.
5. Anything in the mockup that breaks a fixed rule (an off-scale spacing, a 9 pt label), so it is decided, not copied.

### 5. Palette out of the mockup

```bash
scripts/juice-palette ~/Projects/<app>/design/juice/a.html           # light, or the only appearance
scripts/juice-palette dark.html --map dim=muted-2                    # name a role's variable when the guess is wrong
scripts/juice-theme <theme> mockup.html     # write its --color-<role>s, :root as dark and [data-theme="light"] as light
```

`scripts/juice-theme` writes the 17 roles into an existing theme in `looks/standard.json`, both appearances at once
(`--dark-only` for one), and leaves the rest of the theme alone; swapping to another scheme is that one command, then
`scripts/reskin` and the contrast tests, which say what to nudge.

It reads the mockup's custom properties (`--color-<role>`, or common names such as `--ink`, `--muted`, `--rule`,
which it marks as guessed), checks every pair `SharedTheme.contrastPairs` checks, and proposes for each failing role
the nearest value that passes, moved toward the text color in twentieths as `RGB.readable` does. The accent is moved
until it reads on cards and fields, then the label on it is black or white, whichever reads. It lists the roles the
mockup doesn't have (decide them; the theme's current values are the default) and the other colors it declares
(candidate extras).

Tested on Almanac's direction A (`almanac/design/juice/a.html`, made before the brief asked for role names):

| Role | Mockup | `juice-palette` proposes | Shipped in 0.5.4 (by hand) |
|---|---|---|---|
| dim | `#86857E` (3.5:1 on the ground) | `#6C6B65` | `#6B6A63` |
| faint | `#B5B3AC` (2.1:1 on a card) | `#95948E` | `#8F8D86` |
| accent | `#E04B31` (4.0:1 on a card) | `#BA412B`, white label | `#C23B23`, white label |
| the other surfaces and text | | unchanged | unchanged |

The script is a proposal. The values go into the theme in `looks/standard.json`, and the Swift contrast tests decide.

### 6. Release

A SharedUI release with the theme's values (a value moved for contrast is listed with its before and after), the
faces, and any new component (with a laid-out test and its contrast pairs). A section in [adopting.md](adopting.md)
says what the app uses and what local code it replaces; `docs/reference/<theme>.*` is regenerated so the next brief
starts from the picked look. Anything declined (a component only one screen needs) is listed with the reason. Then
the shared-ui chat tells the orchestrator, who tells the app chat.

### 7. Build

The app bumps SharedUI, runs `lint/sync`, and builds the screens from roles and components only. App-local styling
of a pick is not allowed: the lint rules fail most of it, and the rest is review.

## Redesigns (5 Dec 2026)

| App | Direction | Where it stands |
|---|---|---|
| Almanac | A, ivory serif | In the theme since 0.5.4 (values above), band 0.5.5, Libre Caslon Display carried by SharedUI since 0.5.11 (his yes, 5 Dec). Almanac on 0.5.11; titles seen in the Mac app and the iPhone simulator |
| Forge | "Studio Glass" (his pick) | In the theme since 0.5.9: palette, glass cards, list rows and tiles, the ambient ground, glowing primary buttons (what changed from the mockup is in docs/adopting.md). Built in Forge on 0.5.10 (`286b657`), seen in its iPhone simulator |
| Sprig | A, topic chips colored by group (`gen_FUvUg1erZsBIyz9F_i6iqPJR`; his pick, 5 Dec, over B and C) | Palette unchanged (`scripts/juice-palette` changed nothing). The group colors are the `topic…` extras and `FilterChip.tint(_:)` draws them, since 0.5.12. Built in Sprig (`ae182d1`) |
| Grimoire | 3, Quiet Studio (`gen_4GR3x1jXMKbSvdFh0NkI763R`) | The theme in 0.5.13 (as drawn but for dark raised), outlined cards, `.cardSurface(.roomy)`, `.editHighlight`. Plus Jakarta Sans titles carried by SharedUI since 0.5.16 (his yes, 5 Dec), with web fonts in `docs/reference/fonts` |
| Ledger | A, vault compact rows (`gen_e1r2pRE3Uue3-upWp8pyakzU`) | Palette unchanged; cards outlined from 0.5.14 |
| Cauldron | B, one-line rows | Palette unchanged; outlined cards and `reason1`–`reason6` tag colors in 0.5.17 |
| Haunt | A, Nocturne (`gen_PkrK5TlfvroO_HG3L4liAauH`) | Palette unchanged but `accentBright` `#B3B6F9` (0.5.17); its month grid stays in the app |
| Lantern | B, "Obsidian & warm brass" (`gen_yBRVoxbrcNi-b33xAZk29QDy`; the default on his open question, 28 Dec) | `.lantern` in 0.15.1, written by `scripts/juice-theme`; four values nudged for contrast (dark raised; light accent, accentBright, warning: see `Themes.swift`). Outlined cards in both |
| Coinbox | C, readable rows | Palette unchanged; `ProgressLine(tone:)` in 0.5.17 |
| Practice | B, edged cards (`gen_KroJTo-kMBUEURoX2AI4izeY`) | Dark redrawn in 0.5.18 (as drawn but for raised); light unchanged |
| Tend | C, One clear Keep (`gen_h5glJwzeB4nv6QlXxCw5GRZY`) | Accent and status colors in 0.5.18, as drawn | Each app chat runs the steps above |
| Stacks | A, in its existing theme | Its components are 0.5.7 (SegmentedPill, Scrubber, ProgressLine, UndoToast); 0.5.8 makes the pill's thumb hold at large text sizes |
| All apps (component overhaul, 6 Dec) | Sheet A (`gen_mCj5Esj8RtmC-4LcJzRB23Zb`) with B's grouped stepper and date rows; both in `design/juice/` | 0.6.0: rows, fields, notices, icon buttons, badge, ring, sheet chrome (see adopting.md). The two sheets agreed with every existing piece, so only the hand-built gaps are new |

## First case: Almanac, direction A

"A, ivory serif" (`design/juice/a.html` in the Almanac repo) was picked and partly built on SharedUI 0.5.1 before this page existed. Where each part of it lives as of SharedUI 0.5.4:

| In the direction | In SharedUI 0.5.4 |
| --- | --- |
| The ivory palette | `.almanac`'s light swatch; dim, faint and the accent are darker than the mockup so they can be read, and the mockup's vermilion is the `accentFill` extra for fills |
| Libre Caslon Display titles | `.almanac`'s title face; SharedUI carries the font since 0.5.11, Baskerville if it can't load |
| White cards with a hairline and a faint shadow | `.almanac`'s `lightCardStyle: .outlined`: every `Card` and `.cardSurface(…)` draws it |
| Weekend columns | `ThemeOverlay.band` (a gold wash from 0.5.5) |
| An event card with its color as the leading edge | `.cardSurface(.compact, edge: color)` |
| The forecast chip's weather colors | `Chip(…).multicolorSymbol()` |
| "End series" | `Button(role: .destructive)` with `.buttonStyle(.secondary)` |
| Black primary and add buttons | Declined: the primary button is the accent in every theme |
| Year view, repeating-events manager, weekend date math | Domain views: they stay in the app |

The exact values and what Almanac changes are in [adopting.md](adopting.md) under 0.5.4.
