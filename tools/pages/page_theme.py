"""Shared stylesheet with an embedded fallback for standalone HTML documents."""
from pathlib import Path
import hashlib
import re
from urllib.parse import unquote, urlsplit
from itch_card import render_itch_card

STYLESHEET = Path(__file__).resolve().parents[2] / "docs/assets/site.css"
REVIEWED = "29 November 2026"


def navigation(prefix=""):
    return f'''<nav class="site-nav" aria-label="Site navigation">
<a class="brand" href="{prefix}index.html">Shapeshifter Duel</a>
<a href="{prefix}how-to-play.html">Rules</a>
<a href="{prefix}design/character_pngs/Character%20Guide.html">Characters</a>
<a href="{prefix}audio.html">Audio</a>
<a class="itch-link" href="https://spacemonkeyc.itch.io/shapeshifter-duel">Play on itch.io</a>
</nav>'''


def page_script(prefix=""):
    script = STYLESHEET.with_name("site.js")
    # Inline as a fallback so downloaded, standalone guides retain navigation.
    return '<script>\n' + script.read_text(encoding="utf-8") + '\n</script>'


def stylesheet(relative_url):
    css = STYLESHEET.read_text(encoding="utf-8")
    version = hashlib.sha256(STYLESHEET.read_bytes()).hexdigest()[:12]
    return f'<style data-shared-theme="fallback">\n{css}\n</style>\n<link rel="stylesheet" href="{relative_url}?v={version}">'


def refresh_homepage():
    """Invalidate cached CSS and documents when opening them from the homepage."""
    docs = STYLESHEET.parent.parent
    homepage = docs / "index.html"
    page = homepage.read_text(encoding="utf-8")
    page = re.sub(r'<nav class="site-nav".*?</nav>', lambda _: navigation(), page, flags=re.S)
    page = re.sub(r'<!-- itch-card:start -->.*?<!-- itch-card:end -->',
                  lambda _: '<!-- itch-card:start -->' + render_itch_card() + '<!-- itch-card:end -->',
                  page, flags=re.S)
    urls = set(re.findall(r'href="([^"#?]+)(?:\?v=[a-f0-9]+)?"', page))
    for url in sorted(urls):
        if urlsplit(url).scheme:
            continue
        target = docs / unquote(url)
        if target == homepage or target.suffix not in (".html", ".css"):
            continue
        version = hashlib.sha256(target.read_bytes()).hexdigest()[:12]
        page = re.sub(r'href="' + re.escape(url) + r'(?:\?v=[a-f0-9]+)?"',
                      f'href="{url}?v={version}"', page)
    homepage.write_text(page, encoding="utf-8")


if __name__ == "__main__":
    refresh_homepage()
