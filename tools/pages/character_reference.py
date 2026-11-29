"""Character facts from game data; trigger descriptions follow Unit and Battle."""
import html
import re

from player_reference import ROOT, constant


def character_facts():
    source = (ROOT / "prototypes/prototype_02/scripts/data/creature_db.gd").read_text(encoding="utf-8")
    rules = (ROOT / "prototypes/prototype_02/scripts/core/ruleset.gd").read_text(encoding="utf-8")
    forms = constant(source, "FORMS")
    notes = (ROOT / "docs/design/character_pngs/Character Guide.md").read_text(encoding="utf-8")
    names = {re.search(r"`([^`]+)`", heading).group(1): heading.split(" (`")[0]
             for heading in re.findall(r"^### (.+)$", notes, re.M)}
    assert set(names) == set(forms), "Character names must cover the current roster"
    networks = [("Forest", constant(rules, "FOREST_OUTCOMES")),
                ("Town", constant(rules, "TOWN_OUTCOMES")),
                ("School", constant(source, "OUTCOME_ORDER"))]
    chances = [f"{chance:.0%}" for chance in constant(source, "OUTCOME_CHANCES")]
    facts = {}
    for key, data in forms.items():
        effect, trigger = ability_description(key, data)
        facts[key] = {"name": names[key], "data": data, "effect": effect, "trigger": trigger,
                      "routes": [(island, mapping[key]) for island, mapping in networks if key in mapping]}
    return facts, names, chances


def ability_description(key, d):
    n = lambda field: f"{d[field]:g}"
    percent = lambda field: f"{d[field]:.0%}"
    timed = lambda condition: f'{condition} Ready after {n("cd_start")}s; {n("cd")}s cooldown.'
    if key == "peasant":
        return (f'Harvest: {d["harvest"]} / {d["harvest"] * 2} / {d["harvest"] * 4} / {d["harvest"] * 8} gold at 0 / 1 / 2 / 3 stars.',
                'Combat starts, while fielded; available from the Innkeeper.')
    if key == "guardian":
        return 'No special ability; relies on health and armour.', 'Normal basic attacks.'
    if key == "spearman":
        return 'No activated ability; its long reach lets it strike from behind the front line.', 'Normal basic attacks.'
    if key == "berserker":
        return f'Attack interval shortens as health falls, by up to {percent("power")}.', 'Passive; updates with remaining health.'
    if key == "duelist":
        return 'Parry cancels one incoming melee or ranged basic attack; other damage is unaffected.', f'Ready at combat start; {n("cd")}s recharge after a block.'
    if key == "assassin":
        return 'Initially pursues the farthest enemy; no stealth or teleport.', 'First target selection; may switch if another enemy is within reach.'
    if key == "archer":
        return 'Retreats from nearby melee enemies while reloading.', 'Passive, when a melee enemy is within 0.5 cells and the shot is not nearly ready.'
    if key == "crossbowman":
        targets = ' / '.join(map(str, d['chain_targets']))
        return (f'Armour-piercing bolts hit up to {targets} targets at 0 / 1 / 2 / 3 stars. Each bounce retains {1 - d["chain_falloff"]:.0%} damage, within {n("chain_radius")} cells; parries do not stop the chain.',
                'Every basic shot; additional targets require at least one star.')
    if key == "pyromancer":
        return (f'Basic shots splash within {n("splash_radius")} cell. Shots burn for {n("burn_dps")} damage/s over {n("burn_duration")}s. A {n("channel_duration")}s channel launches a {n("power")}-damage armour-piercing fireball.',
                f'Target in range. First channel after {n("cd_start")}s; {n("cd")}s cooldown after release. Basic shots favour less-burned targets.')
    if key == "frost_mage":
        return (f'Shots slow movement and attacks by {percent("chill_slow")} for {n("chill_duration")}s. A {n("channel_duration")}s channel creates a 3 × 3-cell blizzard: {n("storm_dps")} damage/s and chill for {n("duration")}s.',
                f'Enemies in range. First channel after {n("cd_start")}s; {n("cd")}s cooldown after release. Overlapping storms do not stack.')
    if key == "cleric":
        return (f'Heal {n("power")} health on the most wounded ally within {n("radius")} cells, including itself.',
                timed('An ally is below 95% health.'))
    if key == "bard":
        return (f'All living allies, including the Bard, gain {percent("power")} basic attack speed for {n("duration")}s; refreshes without stacking.',
                f'First beat after {n("cd_start")}s, then every {n("cd")}s. No range limit.')
    if key == "turtle":
        return (f'Shell adds {n("power")} armour points for {n("duration")}s; movement and attacks stop.',
                f'Hurt within the last second and ability ready. Ready at combat start; {n("cd")}s cooldown.')
    if key == "rhino":
        return (f'Charge deals ×{n("power")} basic damage and pushes the target back {n("knock")} cells.',
                f'Current target is more than 1.5 cells away. Ready at combat start; {n("cd")}s cooldown.')
    if key == "gorilla":
        return f'Full basic damage to enemies within {n("radius")} cells of the target.', 'Every melee attack; no separate cooldown.'
    if key == "wolf":
        return f'+{percent("power")} basic attack speed with another ally within {n("radius")} cells.', 'Passive; any allied form counts. Ends when isolated.'
    if key == "leopard":
        return f'Pursues the enemy with the lowest health percentage within {n("radius")} cells; otherwise the nearest enemy.', 'Reassesses its target every second.'
    if key == "rabbit":
        return 'Leaps behind an enemy in the deepest back row, then readies its basic attack. Allied entry into Rabbit also readies the leap.', f'Back-row target is out of reach. Ready at combat start; {n("cd")}s cooldown.'
    if key == "snake":
        return f'Bites apply poison: {n("power")} damage/s for {n("duration")}s. Further bites refresh it without stacking.', 'Each bite against a surviving target; no separate cooldown.'
    if key == "skunk":
        return (f'Spray removes {n("power")} armour points for {n("duration")}s within {n("radius")} cells. Allied entry makes enemies within {n("fear_radius")} cells flee for {n("fear_duration")}s.',
                timed('An enemy is within spray range.'))
    if key == "eagle":
        return f'Dives onto the farthest enemy for {n("power")} damage, then fights in melee.', timed('Target is more than 2 cells away.')
    if key == "porcupine":
        return f'Retaliates for {n("power")} damage against melee attackers; ranged attacks do not trigger it.', 'Each incoming melee hit; no cooldown.'
    if key == "deer":
        return f'Allies within {n("radius")} cells, including itself, regenerate {n("power")} health/s.', 'Continuous aura; no activation or cooldown.'
    if key == "peacock":
        return (f'Enemies within {n("radius")} cells have their attack interval multiplied by {n("power")} for {n("duration")}s. Movement is unchanged.',
                timed('An enemy is within display range.'))
    raise ValueError(f"Missing ability description: {key}")


def render_facts(key, fact, names, chances):
    esc = html.escape
    d = fact['data']
    stats = [('Health', f'{d["hp"]:g}'), ('Damage', f'{d["dmg"]:g}'), ('Attack interval', f'{d["interval"]:g}s'),
             ('Range', f'{d["range"]:g}'), ('Speed', f'{d["speed"]:g}'), ('Armour', f'{d["armour"]:g}%')]
    stat_html = '<dl class="character-stats">' + ''.join(f'<div><dt>{label}</dt><dd>{value}</dd></div>' for label, value in stats) + '</dl>'
    rows = ''.join(f'<tr><th scope="row">{island}</th>' + ''.join(
        f'<td><a href="#character-{dest}">{esc(names[dest])}</a></td>' for dest in destinations) + '</tr>'
        for island, destinations in fact['routes'])
    routes = '<table class="character-routes"><caption>Transforms into</caption><thead><tr><th scope="col">Island</th>' + ''.join(
        f'<th scope="col">{chance}</th>' for chance in chances) + '</tr></thead><tbody>' + rows + '</tbody></table>'
    return f'{stat_html}<p class="character-ability"><strong>Power:</strong> {esc(fact["effect"])}</p><p class="character-trigger"><strong>Trigger:</strong> {esc(fact["trigger"])}</p>{routes}'
