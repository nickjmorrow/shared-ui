# Juice and SharedUI

Juice (the `mcp__juice__*` tools) returns HTML mockups from a brief. A session picks a direction with the owner and builds it in SwiftUI. This page is how those directions stay inside SharedUI, so the apps remain one family.

The rule: **a picked direction lands in the package, not in the app.** New colors go into the app's theme in `Themes.swift`, a new face into the theme's title or figure design, a new component into `Sources/SharedUI/Components`. The app then takes a release. App-local styling of a Juice pick is a lint failure waiting to happen and is not allowed.

## What Juice can be given

`create_generation` takes a text `prompt` (up to 32,000 characters), up to four `images` (https URLs or data URIs) and up to five `reference_ids` (earlier generations in the account whose look to build on). It takes no CSS or HTML file. So SharedUI reaches it three ways, all generated from the package's own values by `scripts/design-reference` into [docs/reference](reference):

| File | What it is | How to hand it to Juice |
| --- | --- | --- |
| `<theme>.brief.txt` | The constraints as text: what is fixed, what is open, the theme's current values | Paste it at the end of the `prompt` |
| `<theme>.png` | The tokens and components drawn in that theme | Pass its URL in `images`: `https://raw.githubusercontent.com/nickjmorrow/shared-ui/main/docs/reference/<theme>.png` |
| `<theme>.html`, `tokens.css` | The same as HTML and CSS custom properties (`--color-accent`, `--space-l`, `--radius-card`, `.chip`, `.card`…) | For you to read and to compare a mockup against; Juice can't take it |

Themes: `almanac`, `cauldron`, `coinbox`, `forge`, `grimoire`, `haunt`, `ledger`, `midnight-sun`, `omen`, `practice`, `sprig`, `stacks`, `tend`.

`scripts/check` fails when these files differ from the code, so they are always current on `main`.

## 1. Brief Juice from SharedUI

Write the request in the owner's own words (the screens, the sample content, the feel he asked for), then append the app's `docs/reference/<theme>.brief.txt` unchanged and pass the theme's PNG as an image.

What the brief fixes: the spacing scale, the radii, the text roles and their sizes, the color roles (one value per role, with contrast minimums), 44 pt targets, the motion rule, and the components that exist by name (primary and secondary button, Chip, FilterChip, Card, inset surface, list rows, SectionLabel, EmptyState).

What it leaves open: the palette (a value per role, and extra named colors), the title and figure faces, and new components, drawn from the same spacing, radii and roles.

It also asks Juice to declare the palette as `--color-<role>` custom properties, so a pick's values can be read straight out of the HTML.

Once a direction is picked, later generations for the same app pass its generation id in `reference_ids` and still append the brief.

## 2. Send the pick to SharedUI

After the pick, and before building it, the session sends the shared-ui owner (the session that owns `~/Projects/shared-ui`; a cross-session message, or an issue in the repo):

1. The app and the mockup: the generation id and the downloaded HTML's path.
2. **Palette changes:** each `--color-<role>` (and each extra) whose value differs from `docs/reference/<theme>.html`, for dark and light. Say if an appearance is new (a dark-only app gaining light).
3. **Faces:** the title and figure face if they changed, with the font's PostScript names if it is not a system design.
4. **Components that don't exist:** each one's name, where it appears in the mockup, its measures in tokens, and which other apps could use it.
5. Anything in the mockup that breaks a fixed rule (an off-scale spacing, a 9 pt label), so it is decided, not copied.

## 3. What comes back

- A SharedUI release with the theme's new values (contrast-tested; a value that fails is adjusted and the change is reported), the faces, and any new component.
- A row for the app in [adopting.md](adopting.md) under that release: what to use and what local code it replaces.
- The regenerated `docs/reference/<theme>.*`, so the next brief starts from the picked look.
- Anything declined (a component only one screen needs stays in the app, built from tokens), with the reason.

The app then bumps SharedUI, runs `lint/sync`, and builds the screens from roles and components only.

## First case: Almanac, direction A

"A, ivory serif" (`design/juice/a.html` in the Almanac repo) was picked and partly built on SharedUI 0.5.1 before this page existed. Where each part of it lives as of SharedUI 0.5.4:

| In the direction | In SharedUI 0.5.4 |
| --- | --- |
| The ivory palette | `.almanac`'s light swatch; dim, faint and the accent are darker than the mockup so they can be read, and the mockup's vermilion is the `accentFill` extra for fills |
| Libre Caslon Display titles | `.almanac`'s title face, with Baskerville wherever the font isn't bundled |
| White cards with a hairline and a faint shadow | `.almanac`'s `lightCardStyle: .outlined`: every `Card` and `.cardSurface(…)` draws it |
| Weekend columns | `ThemeOverlay.band` (a gold wash from 0.5.5) |
| An event card with its color as the leading edge | `.cardSurface(.compact, edge: color)` |
| The forecast chip's weather colors | `Chip(…).multicolorSymbol()` |
| "End series" | `Button(role: .destructive)` with `.buttonStyle(.secondary)` |
| Black primary and add buttons | Declined: the primary button is the accent in every theme |
| Year view, repeating-events manager, weekend date math | Domain views: they stay in the app |

The exact values and what Almanac changes are in [adopting.md](adopting.md) under 0.5.4.
