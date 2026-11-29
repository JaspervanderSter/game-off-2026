"""Build a standalone illustrated HTML guide from the character pack's Markdown."""

from pathlib import Path
import base64
import html
import re
from page_theme import REVIEWED, navigation, page_script, refresh_homepage, stylesheet
from player_reference import constant

PACK = Path(__file__).resolve().parents[2] / "docs/design/character_pngs"


def inline(text):
    text = html.escape(text)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    return re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)


def build():
    source = (PACK / "Character Guide.md").read_text(encoding="utf-8")
    parts = []
    ids = []
    card_open = False
    for block in re.split(r"\n\s*\n", source.strip()):
        text = " ".join(block.splitlines())
        if text.startswith("### "):
            if card_open:
                parts.append("</article>")
            form_id = re.search(r"`([^`]+)`", text).group(1)
            ids.append(form_id)
            png = (PACK / "512/characters" / f"{form_id}.png").read_bytes()
            uri = "data:image/png;base64," + base64.b64encode(png).decode()
            display_name = re.sub(r"\s*\(`[^`]+`\)", "", text[4:])
            parts.append(f'<article id="character-{form_id}"><img src="{uri}" alt="{html.escape(display_name)}" width="512" height="512">')
            parts.append(f"<h3>{inline(display_name)}</h3>")
            parts.append(f'<a class="character-reference" href="../../how-to-play.html#creature-{form_id}">Stats &amp; school outcomes</a>')
            card_open = True
        elif text.startswith("## "):
            if card_open:
                parts.append("</article>")
                card_open = False
            section_id = text[3:].lower().replace(" ", "-")
            parts.append(f'<h2 id="{section_id}">{inline(text[3:])}</h2>')
        elif text.startswith("# "):
            parts.append(f"<h1>{inline(text[2:])}</h1>")
        else:
            parts.append(f"<p>{inline(text)}</p>")
    if card_open:
        parts.append("</article>")
    db = PACK.parents[2] / "prototypes/prototype_02/scripts/data/creature_db.gd"
    expected = set(constant(db.read_text(encoding="utf-8"), "FORMS"))
    assert len(ids) == len(expected) and set(ids) == expected, "Guide must cover each current form exactly once"
    page = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Shapeshifter Duel — Character Guide</title>
@@THEME@@</head><body class="guide-page">@@NAV@@<main>""" + "\n".join(parts) + f'<p class="review-date">Checked on {REVIEWED}. <a href="#fantasy-fighters">Fighters</a> · <a href="#animal-forms">Animals</a> · <a href="../../how-to-play.html#network">Island routes</a></p></main>' + page_script("../../") + '</body></html>'
    page = page.replace("@@THEME@@", stylesheet("../../assets/site.css"))
    page = page.replace("@@NAV@@", navigation("../../"))
    target = PACK / "Character Guide.html"
    target.write_text(page, encoding="utf-8")
    refresh_homepage()
    print(f"Built {target}: {len(ids)} illustrated character descriptions")


if __name__ == "__main__":
    build()
