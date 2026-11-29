"""Build the complete character reference from game data and maintained names."""
from pathlib import Path
import base64
import html

from character_reference import character_facts, render_facts
from page_theme import REVIEWED, navigation, page_script, refresh_homepage, stylesheet

PACK = Path(__file__).resolve().parents[2] / 'docs/design/character_pngs'
INTRO = "Recruit fantasy fighters; discover animals through shapeshifting. Forest and Town have smaller rosters and their own transformation routes; School opens all 24 forms."
BASE = "Base stats before stars, levels, statuses and frenzy. Attack interval is in seconds; range in cells; speed in cells/second. Power damage is before armour."
TIMING = "Initial delays apply to a fresh fight; targets, stuns and movement can delay activation. Ability cooldowns carry across transformations. Rabbit and Skunk allied-entry bonuses apply from the Archdruid onwards."
SCALING = "Stars multiply health and basic damage by 1 / 1.8 / 3.24 / 5.832. Temporary levels add 20% per level above one; both bonuses multiply. Cleave, charge, fireball and burn also scale; other power values stay fixed."


def build():
    facts, names, chances = character_facts()
    parts = [f'<header class="page-heading"><h1>Character guide</h1><p class="lead">{INTRO}</p>',
             '<p class="related-links"><a href="#fantasy-fighters">Fantasy fighters</a> · <a href="#animal-forms">Animal forms</a></p>',
             f'<p>{BASE}</p><details class="reference-details"><summary>Timing &amp; scaling</summary><p>{TIMING}</p><p>{SCALING}</p></details>',
             f'<p class="review-date">Checked on {REVIEWED}.</p></header>']
    markdown = ['# Character guide', INTRO, BASE, f'**Timing:** {TIMING}', f'**Scaling:** {SCALING}']
    count = 0
    for family, heading, section in [('fantasy', 'Fantasy fighters', 'fantasy-fighters'), ('animal', 'Animal forms', 'animal-forms')]:
        parts.append(f'<h2 id="{section}">{heading}</h2>')
        markdown.append(f'## {heading}')
        for key, fact in facts.items():
            d = fact['data']
            if d['family'] != family:
                continue
            png = (PACK / '512/characters' / f'{key}.png').read_bytes()
            uri = 'data:image/png;base64,' + base64.b64encode(png).decode()
            name = html.escape(fact['name'])
            kind = 'Melee' if d['attack'] == 'melee' else 'Ranged'
            kind += f' · {d["price"]} gold' if family == 'fantasy' else ' · Animal'
            parts.append(f'<article class="character-card" id="character-{key}"><header><img src="{uri}" alt="{name}" width="512" height="512"><div><h3>{name}</h3><p class="character-kind">{kind}</p></div></header>{render_facts(key, fact, names, chances)}</article>')
            markdown.extend([f'### {fact["name"]} (`{key}`)', kind,
                f'Health {d["hp"]:g} · Damage {d["dmg"]:g} · Attack interval {d["interval"]:g}s · Range {d["range"]:g} · Speed {d["speed"]:g} · Armour {d["armour"]:g}%',
                f'**Power:** {fact["effect"]}', f'**Trigger:** {fact["trigger"]}',
                '| Island | ' + ' | '.join(chances) + ' |\n| --- | --- | --- | --- |\n' + '\n'.join(
                    '| ' + island + ' | ' + ' | '.join(names[dest] for dest in destinations) + ' |' for island, destinations in fact['routes'])])
            count += 1
    assert count == len(facts) == 24
    parts.append('<p class="related-links"><a href="../../how-to-play.html">Game rules</a> · <a href="../../index.html">Project resources</a></p>')
    page = f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Shapeshifter Duel - Character Guide</title>
{stylesheet('../../assets/site.css')}</head><body class="guide-page">{navigation('../../')}<main>{''.join(parts)}</main>{page_script()}</body></html>'''
    (PACK / 'Character Guide.html').write_text(page, encoding='utf-8')
    (PACK / 'Character Guide.md').write_text('\n\n'.join(markdown) + '\n', encoding='utf-8')
    refresh_homepage()
    print(f'Built character guide: {count} complete creature cards (HTML + Markdown)')


if __name__ == '__main__':
    build()
