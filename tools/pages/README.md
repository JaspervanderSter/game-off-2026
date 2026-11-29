# GitHub Pages authoring

Published pages live under `docs/`. This directory holds their Python builders
and the source captures used by the artist brief. Commit these sources together
with any regenerated HTML. No hosting or deployment change is needed.

Use **Shapeshifter Duel** (singular) as the displayed game title, matching the
itch.io listing and cover. Existing executable and archive filenames retain
their canonical names.

## Shared visual theme

`docs/assets/site.css` defines the colours, typography, panels and responsive
layouts for the homepage, artist brief and character guide. Page-specific layout
rules use the `home-page`, `brief-page` and `guide-page` body classes.
Player and audio pages use `document-page`, with `tuning-guide` for the tutorial.

All pages load this stylesheet. The two builders also embed a fallback copy via
`page_theme.py`, preserving standalone sharing of the generated HTML. Rebuild
both documents after editing the shared CSS so their offline copies stay current.
Also run the resource builder below when the theme changes.
Stylesheet URLs and homepage links include a content-based version to avoid
reusing stale cached pages. Both builders refresh these links automatically.
After a manual homepage edit, run `python tools/pages/page_theme.py` to refresh
them without rebuilding the documents.

## Build the artist brief

To refresh all game screenshots, portraits, videos and posters from the current
default artwork, use Godot 4.7, Python/Pillow and FFmpeg:

```powershell
python tools/pages/refresh_game_media.py --godot "C:/path/to/godot_console.exe"
```

This exports the current characters, records a reproducible live-game sequence,
encodes the four clips and their exact opening-frame posters, then rebuilds the
artist brief, character guide and resource pages. The recording uses the real
combat, casting and defeat presentation with a scripted demonstration roster.
Raw movie files and isolated user data stay in a system temporary directory;
only website-ready media are copied to `assets/artist_brief/`. The script does
not change the player's saved style, deck or difficulty progress. Its Godot
capture source is `prototypes/prototype_02/tools/capture_site_media.gd`.

From the repository root, with Python, Pillow and Windows' Segoe UI font:

```powershell
python -m pip install Pillow
python tools/pages/build_artist_brief.py
```

This rebuilds `docs/design/Artist Brief.html` and the labelled `roster.png`.
`assets/artist_brief/` contains the original token atlas, preparation screenshot,
four gameplay recordings and their opening-frame posters. Keep these inputs:
they cannot all be regenerated from the character PNG exporter. The HTML links to
separate, versioned media under `docs/assets/artist-brief/`. The complete text
loads first; images and video posters are requested after its first paint, and
videos use `preload="none"` so they download only when played. Keep the HTML and
the `docs/assets/` directory together for offline sharing; the HTML alone no
longer contains its media. `docs/design/Artist Brief.md` is the
companion design note; its text and the HTML template are maintained separately.

## Build the character guide

First regenerate the ignored reference PNGs with Godot and a rendering device:

```powershell
& $Godot --path prototypes/prototype_02 --minimized --script res://tools/export_character_pngs.gd
python tools/pages/build_character_guide.py
```

Set `$Godot` to your Godot executable. Do not use `--headless` for PNG export.
The exporter stays inside the Godot project because it loads the game's drawing
code and data through `res://`. It produces 144 reference PNGs under
`docs/design/character_pngs/64/` and `512/`; these are generated files, not new
artwork to version. The builder reads `Character Guide.md` in that directory and
embeds the 24 large character illustrations in `Character Guide.html`.
`character_reference.py` reads current stats, ability values and each island's
transformation probabilities. Trigger descriptions follow `Unit` and `Battle`;
review them after behaviour changes. The builder regenerates the Markdown body
with the same facts; maintain display names in its creature headings.

See `docs/design/character_pngs/README.md` for reference sizes and ZIP packaging.
The resources homepage, `docs/index.html`, is maintained directly.

## Build the player and audio pages

The player guide starts with a short first duel, then keeps detailed references
in native disclosures. Contents open on desktop and stay folded on mobile.
`player_reference.py` reads creature, opponent, ruleset and upgrade constants to
embed each island's teams and routes, journey unlocks, upgrade prices and base
statistics. Short role summaries remain maintained in that builder.
The guide's screenshot and 24 small creature illustrations are embedded for
standalone reading. There is no duplicate game card in its body.

```powershell
python tools/pages/build_resources.py
python tools/pages/check_pages.py
```

This generates `docs/how-to-play.html`, `docs/audio.html`,
`docs/tuning-fork-guide.html` and `docs/tuning-fork.html`. The first three read the English HTML fragments under
`content/`; the complete guide embeds the preparation screenshot. The tutorial
reuses `tools/tuning_fork/guide/Getting started.html`, adapting the website framing
and the event-selection step for collaborators working on existing sounds.
Keep the original tutorial as the source for the five-step workflow.

The review date in `page_theme.py` records an actual editorial check, not each
build's date. Update it only after reviewing the content. `docs/assets/site.js`
is embedded by the builders for standalone use; it opens folded references when
following direct creature links. The character guide contains its own full stats,
ability triggers and island outcomes, with no separate stats link.
The art page keeps the original November exploration request folded and labelled
as historical context, separately from refreshed artwork and recordings.

All four pages use `page_theme.py`, embed the shared theme for standalone use,
and refresh the homepage's versioned local links. The game's itch.io page is the
public entry point for both Windows downloads; do not hardcode temporary CDN
download URLs. Verify all seven website pages and the local cross-links after changes.

The homepage and audio page use `itch_card.py` for their itch game
card. The official cover is saved as `assets/itch-cover.png` from the game's
itch.io page and embedded in the HTML. The homepage's marked card block is
refreshed automatically. The card links directly to itch.io and stays readable
without a third-party iframe, which was rate-limited during verification.
Update the source cover if the itch listing changes. Card and button styles
belong in the shared CSS.
