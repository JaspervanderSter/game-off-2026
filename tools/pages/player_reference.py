"""Render compact pack, creature and transformation references from live data."""
import ast
import base64
import html
import io
from pathlib import Path
import re
import tokenize

ROOT = Path(__file__).resolve().parents[2]


def constant(source, name):
    match = re.search(r"^const " + name + r"(?:\s*:\s*[^=\n]+)?\s*(?::=|=)\s*", source, re.M)
    if not match:
        raise ValueError(f"Missing game constant: {name}")
    remainder = source[match.end():]
    lines = remainder.splitlines()
    literal = lines[0]
    if remainder.startswith(("[", "{")):
        depth = 0
        for token in tokenize.generate_tokens(io.StringIO(remainder).readline):
            if token.type != tokenize.OP:
                continue
            if token.string in "[{(":
                depth += 1
            elif token.string in "]})":
                depth -= 1
                if depth == 0:
                    row, column = token.end
                    literal = "\n".join(lines[:row - 1] + [lines[row - 1][:column]])
                    break
    # Opponent data references rule IDs; retain their names as plain strings.
    literal = re.sub(r"Ruleset\.([A-Z_]+)", lambda m: repr(m.group(1).lower()), literal)
    literal = re.sub(r"\b(true|false)\b", lambda m: m.group().title(), literal)
    return ast.literal_eval(literal)


def table(headers, rows, label):
    esc = html.escape
    head = "".join(f'<th scope="col">{esc(h)}</th>' for h in headers)
    body = "".join('<tr><th scope="row">' + row[0] + '</th>'
                   + ''.join(f'<td>{cell}</td>' for cell in row[1:]) + '</tr>' for row in rows)
    return f'<div class="manual-table" tabindex="0" role="region" aria-label="{esc(label)}"><table><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table></div>'


def render_reference():
    source = (ROOT / "prototypes/prototype_02/scripts/data/creature_db.gd").read_text(encoding="utf-8")
    forms, packs, stages, outcomes = [constant(source, n) for n in ("FORMS", "PACKS", "STAGES", "OUTCOME_ORDER")]
    rules_source = (ROOT / "prototypes/prototype_02/scripts/core/rules.gd").read_text(encoding="utf-8")
    roster_source = (ROOT / "prototypes/prototype_02/scripts/core/ruleset.gd").read_text(encoding="utf-8")
    opponents_source = (ROOT / "prototypes/prototype_02/scripts/data/opponent_db.gd").read_text(encoding="utf-8")
    opponents = constant(opponents_source, "OPPONENTS")
    notes = (ROOT / "docs/design/character_pngs/Character Guide.md").read_text(encoding="utf-8")
    names = {re.search(r"`([^`]+)`", heading).group(1): heading.split(" (`")[0]
             for heading in re.findall(r"^### (.+)$", notes, re.M)}
    roles = {
        "peasant": "Economy: generates gold at combat start when fielded.",
        "guardian": "Front line: high health and armour; low damage.",
        "berserker": "Melee: attacks faster as health falls.",
        "duelist": "Melee: parries one basic attack, then recharges for 4 seconds.",
        "assassin": "Melee: initially pursues a distant enemy; no teleport or stealth.",
        "spearman": "Reach: attacks from behind the front line.",
        "archer": "Ranged: retreats from nearby melee enemies while reloading.",
        "crossbowman": "Ranged: armour-piercing bolts; chains to more targets with stars.",
        "pyromancer": "Ranged: splash shots and burns; channels a heavy fireball.",
        "frost_mage": "Ranged: chills targets; channels a 3 × 3-cell blizzard.",
        "cleric": "Healing: restores 22 health to the most wounded nearby ally every 3.5 seconds.",
        "bard": "Support: beats grant all allies +35% attack speed for 3 seconds.",
        "turtle": "Defence: +50 armour for 2 seconds; stops moving and attacking during shell.",
        "rhino": "Front line: charges for double basic damage and knocks its target back.",
        "gorilla": "Area damage: melee attacks hit enemies around the target.",
        "wolf": "Melee: +40% attack speed while another ally is within 2 cells.",
        "leopard": "Melee: hunts nearby enemies with the lowest health percentage.",
        "rabbit": "Melee: leaps behind the enemy back line; allied entry readies the leap.",
        "snake": "Poison: bites apply 7 damage/second for 4 seconds; repeated bites refresh it.",
        "skunk": "Support: spray removes 30 armour for 4 seconds; allied entry fears nearby enemies.",
        "eagle": "Melee: dives onto a distant enemy for 30 damage.",
        "porcupine": "Retaliation: deals 5 damage back after a melee hit lands.",
        "deer": "Healing: nearby allies, including itself, regenerate 5 health/second.",
        "peacock": "Support: multiplies nearby enemies’ attack interval by 1.8 for 4 seconds.",
    }
    assert set(names) == set(forms) == set(outcomes) == set(roles)
    esc = html.escape
    link = lambda key: f'<a href="#creature-{key}">{esc(names[key])}</a>'
    packs_html = ""
    for island, island_packs in [("Forest", constant(opponents_source, "LEARNING_PACKS")),
                                 ("Town", constant(opponents_source, "TOWN_PACKS")), ("Magic School", packs)]:
        rows = []
        for pack in island_packs:
            contents = ", ".join(link(k) + (f' ×{pack["forms"].count(k)}' if pack["forms"].count(k) > 1 else "") for k in dict.fromkeys(pack["forms"]))
            rows.append([esc(pack["name"]), contents, str(pack["bonus_gold"])])
        packs_html += f'<h3>{island}</h3>' + table(["Team", "Creatures", "Bonus gold"], rows, f"{island} starting teams")
    rule_names = {"": "Team placement", "wand": "Allied transformations", "shop": "Buying & selling",
                  "hex": "Enemy hexes", "animal_bonus": "Allied entry effects", "trade": "Rerolls & locks",
                  "harvest": "Peasant harvest", "merge": "Merging", "casters": "Fire & frost mages",
                  "frenzy": "Frenzy", "upgrade_recharge": "Recharge upgrade", "upgrade_hex": "Hex upgrade",
                  "upgrade_charges": "Starting charges upgrade", "upgrade_heal": "Healing upgrade"}
    journey_rows = []
    zone_size = constant(opponents_source, "ZONE_SIZE")
    for i, opponent in enumerate(opponents):
        island = ["Forest", "Town", "Magic School"][i // zone_size]
        addition = rule_names[opponent["rule"]] if opponent["rule"] else ("Team placement" if i == 0 else "Final duel")
        journey_rows.append([esc(opponent["name"]), island, esc(addition)])
    journey_html = table(["Opponent", "Island", "Introduces"], journey_rows, "Journey progression")
    costs = constant(rules_source, "WAND_UPGRADE_COSTS")
    upgrades = [
        ("recharge", "Recharge", f'{constant(rules_source, "RECHARGE_TIME"):g} → {constant(rules_source, "UPGRADED_RECHARGE_TIME"):g} seconds'),
        ("charges", "Starting charges", f'{constant(rules_source, "START_CHARGES")} → 2 → {constant(rules_source, "MAX_CHARGES")}'),
        ("heal", "Allied healing", f'{constant(rules_source, "SHIFT_HEAL"):.0%} → {constant(rules_source, "UPGRADED_SHIFT_HEAL"):.0%} of new max health'),
        ("hex", "Enemy stun", f'{constant(rules_source, "ENEMY_SHIFT_STUN"):g} → {constant(rules_source, "UPGRADED_ENEMY_SHIFT_STUN"):g} seconds'),
    ]
    upgrades_html = table(["Upgrade", "Effect", "Gold per level"],
                          [[name, esc(effect), " / ".join(map(str, costs[key]))] for key, name, effect in upgrades], "Wand upgrades")
    routes = {}
    for island in ["FOREST", "TOWN"]:
        mapping = constant(roster_source, island + "_OUTCOMES")
        routes[f"@@{island}_ROUTES@@"] = table(["Form", "55%", "30%", "15%"],
            [[link(key)] + [link(dest) for dest in destinations] for key, destinations in mapping.items()], f"{island.title()} transformations")
    stages_html = '<ol class="manual-stages">' + "".join('<li>' + ", ".join(link(k) for k in group) + '</li>' for group in stages) + '</ol>'
    cards = []
    for key, data in forms.items():
        image = ROOT / f"docs/design/character_pngs/64/characters/{key}.png"
        uri = "data:image/png;base64," + base64.b64encode(image.read_bytes()).decode()
        stats = f'HP {data["hp"]} · Damage {data["dmg"]} · Interval {data["interval"]}s<br>Range {data["range"]} · Speed {data["speed"]} · Armour {data["armour"]}%'
        if data["family"] == "fantasy":
            stats += f' · {data["price"]} gold'
        route = "; ".join(f'{link(dest)} {chance}%' for dest, chance in zip(outcomes[key], [55, 30, 15]))
        cards.append(f'<article class="panel text-panel manual-creature" id="creature-{key}"><header><img src="{uri}" alt="{esc(names[key])}" width="64" height="64"><h3>{esc(names[key])}</h3></header><p>{esc(roles[key])}</p><p class="manual-base-stats">{stats}</p><p>{route}.</p></article>')
    return {"@@PACKS@@": packs_html, "@@STAGES@@": stages_html, "@@CREATURES@@": "\n".join(cards),
            "@@JOURNEY@@": journey_html, "@@UPGRADES@@": upgrades_html, **routes}
