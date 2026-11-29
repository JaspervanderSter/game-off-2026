"""Check generated site links, assets, shared theme and live player references."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit
import hashlib
import re

from page_theme import STYLESHEET
from player_reference import render_reference
from character_reference import character_facts, render_facts
from itch_card import render_itch_card

DOCS = STYLESHEET.parent.parent


class Page(HTMLParser):
    def __init__(self, source):
        super().__init__()
        self.ids = set()
        self.duplicates = []
        self.urls = []
        self.words = []
        self.skip = 0
        self.feed(source)

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if attrs.get("id"):
            if attrs["id"] in self.ids:
                self.duplicates.append(attrs["id"])
            self.ids.add(attrs["id"])
        for key in ["href", "src", "poster", "data-src", "data-poster"]:
            if attrs.get(key):
                self.urls.append(attrs[key])
        if tag in ["style", "script"]:
            self.skip += 1

    def handle_endtag(self, tag):
        if tag in ["style", "script"]:
            self.skip -= 1

    def handle_data(self, text):
        if not self.skip:
            self.words.extend(text.split())


def check():
    pages = {p.resolve(): (p.read_text(encoding="utf-8"), None) for p in DOCS.rglob("*.html")}
    pages = {p: (source, Page(source)) for p, (source, _) in pages.items()}
    errors = []
    version = hashlib.sha256(STYLESHEET.read_bytes()).hexdigest()[:12]
    css = STYLESHEET.read_text(encoding="utf-8")
    for path, (source, page) in pages.items():
        name = path.relative_to(DOCS)
        print(f"{name}: {len(page.words)} words")
        if "@@" in source:
            errors.append(f"{name}: unresolved template marker")
        if page.duplicates:
            errors.append(f"{name}: duplicate IDs {page.duplicates}")
        if not re.search(r'assets/site\.css\?v=' + version, source):
            errors.append(f"{name}: stale or missing shared stylesheet")
        if path.name != "index.html" and css not in source:
            errors.append(f"{name}: stale standalone theme")
        for url in page.urls:
            parsed = urlsplit(url)
            if parsed.scheme or parsed.netloc:
                continue
            target = (path.parent / unquote(parsed.path)).resolve() if parsed.path else path
            if not target.is_relative_to(DOCS) or not target.exists():
                errors.append(f"{name}: missing local target {url}")
            elif parsed.fragment and target in pages and unquote(parsed.fragment) not in pages[target][1].ids:
                errors.append(f"{name}: missing anchor {url}")
    player_guide = (DOCS / "how-to-play.html").read_text(encoding="utf-8")
    for marker, reference in render_reference().items():
        if reference not in player_guide:
            errors.append(f"Player guide: stale generated reference {marker}; rebuild resources")
    character_guide = (DOCS / "design/character_pngs/Character Guide.html").read_text(encoding="utf-8")
    facts, names, chances = character_facts()
    for key, fact in facts.items():
        if render_facts(key, fact, names, chances) not in character_guide:
            errors.append(f"Character guide: stale stats, ability or island routes for {key}")
    if 'Stats &amp; school outcomes' in character_guide:
        errors.append("Character guide: obsolete external stats link")
    if render_itch_card() not in (DOCS / "index.html").read_text(encoding="utf-8"):
        errors.append("Homepage: stale cover; rebuild the resources")
    for path, (_, page) in pages.items():
        if re.search(r'\bAI\b', ' '.join(page.words)):
            errors.append(f"{path.name}: unwanted AI wording in public text")
        if re.search(r'\bshapeshifters\s+duel\b', ' '.join(page.words), re.I):
            errors.append(f"{path.name}: inconsistent game title; use Shapeshifter Duel")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Verified {len(pages)} pages: local links, media paths, shared theme and game data.")


if __name__ == "__main__":
    check()
