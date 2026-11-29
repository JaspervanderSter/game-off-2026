# Prototype 02 — Design and Experiment Plan

## Status

Design draft started on 3 November 2026. The complete duel loop is confirmed for
this prototype; detailed rules remain under discussion.
This document records prototype-specific decisions; the general design notes remain
the source for the broader game direction. A proposal here is not a confirmed
requirement for either this prototype or the final game. The confirmed journey
roadmap below records the decisions made on 20 November 2026 and takes precedence
where earlier prototype scope or delegated defaults conflict with that roadmap.
These decisions are the design baseline, not temporary implementation placeholders.

Prototype 01 explores attribute swapping. Prototype 02 is intended to explore the
new auto-battler direction with single-target shapeshifting. Prototype 01's
controls, combat rules and presentation are not inherited automatically.

## Source documents

- [[Game Vision]] — concept, opponent and intended experience.
- [[Gameplay Loop]] — combat, preparation and round structure.
- [[Shapeshifting]] — random transformation network and casting rules.
- [[Economy and Progression]] — purchases, resources and progression proposals.
- [[Art Direction]] — readability and presentation preferences.
- [[Ideas to Explore]] — optional features awaiting validation.
- [[Meeting - 2026-11-02]] — origin and status of the design directions.
- [[Journey and Opponents]] — the fifteen journey opponents and the order in which they introduce the rules.

## Primary learning goal — confirmed

Does shapeshifting make the auto-battler more fun and add something interesting
to the experience?

The user expects the underlying auto-battler to be enjoyable in its own right.
That is a design expectation, not a playtest finding. Prototype 02 must establish
that foundation so the contribution of shapeshifting can be evaluated in context.
Isolated battles with fixed teams are insufficient as the prototype's final scope.

The required playable experience is the complete duel loop described in
[[Gameplay Loop]]: shop, preparation, real-time automatic combat with player
spellcasting, round resolution, then another round until one wizard has no health.
Creature purchases and gold income every round are essential parts of this base.
This confirms the loop, without automatically approving every optional feature
mentioned in the general notes.

Prototype work in this repository may be reused in later prototypes. There is no
requirement to discard the auto-battler foundation after this experiment.

## Confirmed working rules

- Each round starts with shop access. Before the first shop, choose one of three
  free creature trios. Control protects its backline, Tempo builds around the
  bard's song, and Breakthrough pressures enemy backliners. Control and
  Breakthrough each grant one extra gold at the first shop.
- Gold is granted each round. Income increases as the duel progresses to help
  accelerate its pace and eventually tip the balance. The income increment is
  +1 gold each round. The working starting value is 3 gold, giving grants of
  3, 4, 5, 6, etc.; the starting value remains tunable. Unspent gold is retained as a delegated simple default.
- Preparation uses a placement grid. During combat, creatures move in continuous
  space within the board boundaries; movement is not restricted to grid cells.
- On death, the gameplay entity is destroyed. A separate visual effect throws
  the creature's sprite or head off the board, without collisions or game logic.
- Combat is real time. No gameplay pause is planned for this prototype.
- Shapeshifting is reset between rounds. Combat transformations do not change
  the next round's creature forms, keeping casting a tactical intervention
  without lasting changes to the roster.
- Bench shapeshifting remains a secondary possibility, not a core requirement.
  Its timing and interaction with the reset rule are unresolved.
- The duel ends when either wizard has no health remaining.
- Creature merging and wizard upgrades are excluded from Prototype 02. The
  separate progression-resource economy is not needed for those upgrades here;
  the broader game's two-resource direction remains separate from this scope.

## Journey roadmap and progression — confirmed 20 November 2026

### Design status and intent

The following choices were explicitly selected in the design discussion. They
are confirmed product decisions, not throwaway prototype scaffolding. Record
subsequent changes as new decisions rather than silently treating these choices
as temporary. Implementation status is separate from design approval: an approved
encounter progression remains a requirement even before encounter rosters are
restricted in code.

The player is a wizard on a journey. The world, opponents and the wizard's
presentation should communicate increasing mastery. Early duels introduce the
mechanics through short, approachable encounters; later islands support longer,
more demanding duels. No separate experience-point system, permanent wizard
statistics or upgrade-unlock economy is specified by this decision.

### The three islands

| Order | Territory and encounters | Duel terrain | Starting hearts, each side | Pacing intent |
| --- | --- | --- | --- | --- |
| 1 | Forest: Hunter, Druid, Lumberjack, Swamp witch and Archdruid. | Existing grass tiles, `forest`. | **3** | Safe learning duels without challenge. |
| 2 | Town: Merchant, Innkeeper, Thief, Court mage and King. | Existing stone paving, `town`. | **6** | Intermediate duels. |
| 3 | School: Apprentice, Caretaker, Adept, Transmutation teacher and Archmage. | Existing violet slabs with gold inlays, `school`. | **10** | Longer, demanding late-game duels. |

**3 -> 6 -> 10 is the selected heart progression.** The earlier suggestions of
four starting hearts and the 4/6/10 alternative were not selected. Both the player
and the opponent start every duel with their island's full heart capacity. A new
duel resets hearts; it does not carry damage from the preceding encounter. The
HUD must show that capacity, rather than ten slots with the unused hearts empty.
The existing half-heart damage per surviving enemy creature remains unchanged.
Increasing capacity is intended to lengthen duels across the journey; exact
round counts are not fixed or guaranteed by this decision.

### World-map composition and connections

- The progression map is a dedicated screen built from floating islands. Preserve
  the existing procedural art, palette, shape vocabulary and animation. Do not
  generate images for the map.
- **Selected composition: the triangle (proposal 3).** Forest and town occupy the
  lower corners; the magic school sits above them. Keep clear sky between the
  complete island silhouettes, including cliffs and detached rocks.
- Use **two continuous bridges**: forest to town, then town to the magic
  school. **Revised 21 November 2026:** a rope bridge on stone piers with
  lanterns to the town, then floating crystal steps from the keep's roof to the
  school (see [[Journey and Opponents]], "Island scenery"). Bridges keep
  landings clear of opponents and key buildings. Curved dotted trails connect discovered encounters and follow the
  bridge decks between islands. **Both complete bridges are visible from the
  start** as permanent scenery. Discovery animates only the small route points;
  it must never build, shorten, fade in or hide a bridge.
- The entire map is visible on **one screen, without scrolling**. Fit it to both
  landscape and portrait layouts. This supersedes the earlier vertically
  scrolling roadmap idea for the current design baseline. On phones the
  camera zooms in on the next opponent instead (decision log, 27 November 2026).
- Remove the upper UI banner. The map communicates through its islands, bridges,
  discovered opponent icons, the gold ring under beaten opponents and animation. No textual labels or
  textual tooltips; numbers are allowed where they express game values.
- The medieval territory must read as a **town**, with dense houses, stone
  streets, curtain walls, towers and a keep, rather than three isolated cottages.
- Opening a stage selects its island's battlefield tile family. Keep that terrain
  through preparation, combat and later rounds of the same duel.

### Progression structure and replay

**Confirmed refinement, 20 November 2026: use a linear journey.** This supersedes
the earlier two-fork route. The imported opponent design extends the route to
**fifteen full-length characters, five per island**, in this order:

`1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7 -> 8 -> 9 -> 10 -> 11 -> 12 -> 13 -> 14 -> 15`

Stages 1-5 belong to the forest, stages 6-10 to the town, and stages 11-15
to the magic school. See [[Journey and Opponents]] for their identities, openings
and the existing rule each introduces. Opponents are full characters, not the
creature forms they field. The islands are unchanged; five positions fit on each. Winning a full duel discovers only its immediate successor. A defeat
never discovers a new encounter. Completed stages remain replayable. Save progress
locally; old branching saves retain their furthest earned access by crediting the
intermediate stages that now precede it. Return to the map after each duel.

On a fresh journey, show only the first opponent. **Unknown opponents have no
representation at all**: no silhouette, mystery point, padlock, hover target or
future path. Do not depict the protagonist on the world map. Remove decorative
sorcerer figures that could expose future opponents as well. The landscape itself
remains visible, including both complete bridges; only the route footsteps and
opponents are subject to discovery.

**Revised 29 November 2026:** route points are flat stepping stones set in the
ground, pale beige with a soft shadow and a light glint, a larger and a smaller
one in turn; the leading one is gold while a route is traced. The former round
gold dots read as coins and were too large; small dark footprints came next,
then the stones were chosen among four looks (boot prints, ink dashes, stones,
diamonds). This applies to every route, the footsteps
from the cottage and the journey's replay.

After a victory, the next route is drawn **point by point**, following a curved
path through the island and across the relevant bridge. **Revised 29 November
2026:** the trace lasts with the route's number of steps (0.75 s + 0.12 s per
step, between 1.05 s and 5.4 s): a short hop between neighbours takes about a
second and a half, the long bridge crossings the longest. Every route used
to take 3.6 s, so neighbours made the player wait for a few steps. The same
day every map travel was slowed by half (playtest: a little too fast): route
traces, the replay's run, the title's camera travels (4.2 s there, 2.1 s back)
and the zoomed camera's follow (1.35 s). Play a
small **muffled footstep or soft tap** as each new point appears. The next opponent
appears at the end of the trace, then becomes selectable once its brief appearance
animation finishes. Known paths remain drawn and are not replayed on every visit.
Pause a reveal while the map is hidden and resume it on return. Catch up after a
slow frame without playing a stack of simultaneous sounds. No music is added.

The previous three-hat difficulty overlay is replaced by this journey; the hidden
hat-unlock presentation must not play behind the map. Difficulty becomes part of
progression rather than the player's only choice of destination.

Current AI tiers are Apprentice on the forest, Adept on the town and Archmage on
the school. The fifteen-opponent design in [[Journey and Opponents]] refines the
earlier animals -> humans -> sorcerers idea: opponents are full-length people,
including non-magical characters, druids and witches; creatures remain their
fielded army. Each duel uses only the rules introduced so far, for both sides.
The player receives the wand with the Druid; opponents without magic never cast.
This integration retains the confirmed triangle, island terrain, 3/6/10 hearts,
static bridges, hidden discoveries and progressive path presentation.

### Sky, sound and entry point

The map has a continuous **day -> golden mist -> dusk -> starry night -> day**
cycle based on the four selected sky palettes. Blend transitions smoothly;
clouds drift, and the moon and stars fade in and out. Keep the islands and
interaction markers legible throughout. The implemented cycle lasts 160 seconds
and pauses while the map is hidden; its duration is a presentation parameter,
not a rule that changes combat.

The menu and map have **no music**. Music belongs to duel scenes, starting with
pack selection and preparation, with the existing combat and resolution
transitions. **Revised 22 November 2026: the game opens on a title island,
left of the forest in the world map's own space.** DUEL stands on it in earth
letters with grass on every ledge, SHAPESHIFTERS is carved in gold in its
cliff, with firs, a cottage and a creature on the D that changes shape every
few seconds along its chain of most likely outcomes. The island bursts out of
the clouds in about half a second on the title jingle (`ui/title`), lands with
a jolt, then keeps moving: it floats, rocks drift under it, birds circle, smoke
rises. Once it has landed, a rope bridge unrolls from its shore towards the
forest and the island medallion, the only control, appears on the bridge near
the screen's right edge: large, breathing, gold rings rippling out of it like a
beacon, bold gold chevrons gliding towards it. It leads the camera
right along the bridge (4.2 s) while footsteps leave the cottage door,
cross the bridge and reach the hunter. Leaving the title after launch replays the journey:
every opponent and road hides, the hunter springs out (the full rise on a new
journey, a pop otherwise), then the footsteps run on along the beaten roads,
faster and faster, each beaten opponent popping up as they reach it; they run
on along the current opponent's road at the same pace and it springs out of the
ground (gold ring, shock wave, island bits) as they arrive (24 November). The
title has no waterfall (the forest's is enough); the map's ambience is silent
on the title and fades in on the way. Esc on the map leads back to the title;
the way back to the map then simply travels, without a replay.
Chosen over five rounds of proposals made in the engine (see the decision log,
22 November). The splash screen is deferred.

**Confirmed after a playtest (21 November 2026): the map has a nature
ambience that follows the sky cycle**, still without music. By day, a light
wind and birds; in the golden mist, a softer wind, fewer birds and distant wind
chimes; at dusk, the last birds and the first crickets over a darker wind; at
night, crickets, an owl and the night wind. Looping beds blend with the sky;
short calls come at random, more often in their time of day, from their island
(birds from the forest and the town, chimes from the school, the owl from the
forest). The sounds are synthesised for now (the user chose synthesis over
recordings); the per-state levels and call rates are implementation choices.

### Implementation roadmap

| Workstream | Status |
| --- | --- |
| Dedicated map, linear island progression, saving and replay | Implemented. |
| Hidden unknown opponents, four-second curved path discovery and muffled point taps | Implemented; protagonist removed from the map. |
| Triangle layout, separated floating islands and two bridges | Implemented. |
| Fortified town, island-specific battlefield tiles, full-screen layouts and icon-only interface | Implemented. |
| Four-state sky cycle, direct map entry and music limited to duels | Implemented. |
| Three / six / ten starting hearts and matching heart capacity in the HUD | Implemented with this decision. |
| Fifteen full-length opponents, fixed openings and cumulative rule introductions | Implemented from [[Journey and Opponents]]; five per unchanged island. |
| Wizard appearance milestones outside the map | Still to be defined; the protagonist is not represented on the world map. |
| Menu | A title island left of the forest; its bridge and footsteps lead to the hunter, replaying the journey to the current opponent. Splash screen deferred. |

## Roster and transformation design

The central design work is to build the creature roster, its statistics and its
transformation connections, then test whether shapeshifting has a meaningful,
enjoyable impact in the full loop.

The requested network has heroic fantasy forms pointing to three possible
Super Auto Pets-inspired creature forms each, and those forms likewise pointing
to three heroic fantasy forms each. Concrete creatures and weights are undefined.
The intent is to travel through this map with repeated casts. Three outgoing
options per form does not by itself guarantee full connectivity or that each
individual connection is reversible. The later anti-cancellation rule explicitly
forbids direct reverse connections; the revised draft is fully reachable.

### Roster size — selected on 3 November 2026

Prototype 02 should contain **12 heroic fantasy forms and 12 animal forms**.
The user selected this size to provide enough variety for the experiment.
With three outgoing options per form, this requires 72 directed transformation
connections. The following roster is an assistant proposal awaiting review;
individual candidates, abilities, statistics, prices and connections are not
approved merely by selecting the roster size.

An editable first draft is available in [[Roster and Transformation Map]], with
24 creature sheets, a complete Obsidian Canvas map and two directional views.
It proposes 72 directed links with equal 1/3 chances, not approved connections or
balance values. The initial map allows every form to reach every other form.
Shared base-statistic definitions are proposed there; creature base values remain
TBD. Temporary level scaling has a delegated starting value specified below.

### Heroic fantasy candidates

| Candidate | Proposed combat identity | Main limitation |
| --- | --- | --- |
| Pitchfork Peasant | Very cheap, weak melee body; candidate for purchasing transformation potential. | Poor standalone combat strength. |
| Shield Guardian | Slow frontline defender with high damage reduction. | Low damage and mobility. |
| Berserker | Sustained melee attacker whose attack speed increases as health falls. | Vulnerable before reaching a target and when focused. |
| Duelist | Single-target melee specialist who periodically parries a basic attack. | Limited protection against several attackers. |
| Assassin | Fragile attacker who initially seeks a distant backline target. | Poor durability in a prolonged fight. |
| Spearman | Attacks from behind the frontline with greater melee reach. | Fragile when directly engaged. |
| Archer | Mobile ranged attacker with frequent, light shots. | Weak individual hits against armour. |
| Crossbowman | Slow ranged attacker with heavy, armour-piercing shots. | Long delay between attacks. |
| Pyromancer | Fragile ranged caster dealing damage in a small area. | Less efficient against isolated targets. |
| Frost Mage | Ranged support whose attacks slow enemy movement. | Low direct damage. |
| Cleric | Periodically heals a wounded ally in range. | Low offensive contribution; needs allies to protect. |
| Bard | Increases nearby allies' attack speed through a local aura. | Weak alone; depends on formation. |

### Animal candidates

These are familiar animals in the playful spirit of Super Auto Pets. Their
proposed abilities below are original design suggestions for this prototype,
not descriptions of their abilities in Super Auto Pets. Flight is visual only
unless a later rule explicitly introduces different collision or targeting.

| Candidate | Proposed combat identity | Main limitation |
| --- | --- | --- |
| Turtle | Very slow defender that periodically withdraws into its shell, gaining protection while unable to attack. | Gives up offensive pressure while protected. |
| Rhinoceros | Charges in a straight line on initial engagement, pushing its target back. | Limited turning and slow follow-up attacks. |
| Gorilla | Slow, heavy melee blows damaging a small area in front. | Vulnerable to ranged pressure and separation. |
| Wolf | Gains attack speed while an ally is close by. | Loses effectiveness when isolated. |
| Leopard | Fast predator that prioritizes nearby wounded enemies. | Fragile; may leave a protective formation. |
| Rabbit | Very weak but fast; periodically hops away from its melee attacker. | Little damage and vulnerable to ranged attacks. |
| Snake | Applies damage over time with its bite. | Damage takes time to pay off. |
| Skunk | Short-range spray temporarily reduces enemy armour in a small area. | Needs allied damage to exploit the opening. |
| Eagle | Periodically dives onto a distant enemy, delivering one hit before normal melee combat resumes. | Vulnerable after landing; no permanent flight immunity. |
| Porcupine | Returns a small amount of damage when struck by a melee attack. | Weak against ranged attackers. |
| Deer | Supports nearby allies with a modest healing aura. | Fragile and weak offensively. |
| Peacock | Periodically displays its tail, briefly reducing the attack speed of nearby enemies. | Needs proximity to enemies despite low durability. |

### How this candidate set supports transformations

The proposal covers defence, sustained damage, burst damage, reach, area damage,
mobility, healing and support across both rosters. Overlapping roles are useful:
a transformation can preserve a broad purpose while changing how a creature
performs it. Each form should have a recognizable strength and weakness.

Do not pair rows across the two tables as transformation links. Design the network
separately. Assistant proposal: give each form one destination preserving part of
its role, one changing its role and one offering a more situational trade-off.
These are design intentions for the three choices, not fixed probabilities or
guaranteed power tiers. Check that the completed graph permits travel across
the roster rather than splitting into isolated groups.

The base-form statistics and abilities establish those differences alongside
the powerful casting rules and temporary level gains specified below. Do not assign a unique new subsystem to
every creature automatically. The proposed set avoids summons and resurrection
for now, keeping those interactions outside this candidate design.

### Shapeshifting effects — updated on 13 November 2026

- Preserve current health percentage for both target teams.
- An allied cast then heals 10% of the new maximum health, capped at full health,
  readies the basic attack, and removes negative status effects.
- An enemy cast preserves the basic-attack cooldown and all status effects. It
  stuns the target for three seconds while statuses and cooldowns continue to tick.
- Fireball and Blizzard have a visible one-second channel. Shapeshifting the
  caster during the channel cancels the ability and starts its cooldown.
  Released abilities continue independently. Blizzard deals 7.2 damage per
  second before armour.
- A status effect means a temporary modifier such as poison, slow, armour
  reduction, regeneration or an attack-speed bonus. A previous form's innate
  ability is replaced by the new form's ability; it is not retained as a bonus.
  Source-dependent auras still require an active eligible source.
- Each creature starts combat at level 1. Casting on an ally grants **+1 level**.
  Casting on an enemy resets its temporary level to **1** and preserves its
  permanent merge stars.
- Delegated tuning default: each level above 1 adds 20% of the destination form's
  base maximum health and basic attack damage (additive scaling: levels 1/2/3
  use multipliers 1.0/1.2/1.4). Other statistics do not scale initially. No level
  cap is needed for this first test. This number is adjustable, not user-selected.
- Apply the destination form and updated level before converting health and
  adding the heal. Existing positive percentage modifiers then apply normally.
- Combat form changes, earned levels and status effects reset between rounds.
  This temporary level system is unrelated to merging or wizard progression;
  both remain outside scope.

### Charges and target immunity

- Start each combat with one charge, storing at most three.
- Recharge one missing charge every three seconds, sequentially. Additional casts
  do not reset an already running recharge timer. Stop the timer at full charges.
- Three seconds is the charge recharge interval, not a global lockout between
  casts: stored charges can be spent in succession on eligible targets.
- Starting with one charge gives two at t=3 seconds and three at t=6 seconds if
  none are spent. Recharging from zero to three takes nine seconds. This resolves
  the arithmetic discrepancy in the spoken description using the selected
  starting charge and three-second interval.
- Retain three seconds of target immunity after a transformation as a delegated
  default from the existing proposal. Both wizards obey it. Invalid casts consume
  neither a charge nor recharge progress. Timers use real-time combat seconds.

### Avoiding immediate cancellation

The user does not want a wizard to easily undo the other wizard's intervention.
Beneficial status effects survive enemy casts. Form connections
must not allow a direct reversal; returning to a previous form should require a
long trip through the graph, rather than repeated back-and-forth transformations.

The revised Canvas draft uses eight alternating stages with three forms per
stage, each pointing to the three forms in the next stage. The shortest possible
return to any form is eight casts; all 24 forms remain reachable. This is a
**provisional interpretation of a long trip**, not a claim that nearly all 24
forms must be visited. A stricter meaning of 'almost a complete tour' would
require further network design. See [[Roster and Transformation Map]].

### Exploratory hypothesis: cheap creatures with transformation potential

The user suggested a weak, inexpensive pitchfork peasant as an example of a
creature that might become valuable through shapeshifting. This could create a
purchase choice between immediate strength and cheaper transformation potential.
Neither that creature nor a rule that every cast makes its form stronger is
approved yet.

The user also mentioned investing in shapeshifting capacity while thinking aloud.
This does not override the explicit exclusion of wizard upgrades. Whether fixed
casting capacity alone can support this purchase trade-off is a question to test.

## Candidate experiments — not yet selected

| Question | Hypothesis / proposed response | How to investigate | Evidence to discuss |
| --- | --- | --- | --- |
| Can randomness coexist with player control? | A small, learnable network gives players useful expectations without choosing the result. | Repeat battles with a small roster and defined weighted connections; decide what outcomes the interface reveals. | Can players explain why they chose a target and what they hoped would happen? |
| Does casting add tactical decisions? | Friendly and enemy targets offer different useful interventions. | Make both teams targetable; compare battles with and without player casts. | Do players identify useful moments to cast or save a cast? Are both target types useful? |
| Do powerful casts support the player's intention? | Healing, attack resets and allied level gains make casts impactful. | Test the selected rules, including healing/cleansing enemy targets. | Are allied casts dominant? Are enemy transformations still useful? Does persistent level gain prevent easy cancellation? |
| Does the roster create interesting purchases? | Cheap creatures with useful transformation routes can compete with immediately strong creatures. | Include contrasting costs, base strength and network routes as a proposed roster experiment. | Are both purchases useful under fixed casting limits, or does one dominate? |
| Is the battle readable enough to act? | Distinct roles, visible health and clear transformation feedback support timely decisions. | Test a small team size and simple visuals; adjust battle pace if needed. | Can players identify teams, roles and the consequence of a transformation? |
| Do stored charges create timing choices? | Up to three charges allow useful bursts and saving decisions. | Define starting charges and recharge; use three as a candidate tuning value. | Do players save charges for a reason, or simply cast whenever possible? |
| Does shapeshifting add fun to the complete loop? | Temporary combat transformations create enjoyable surprises and useful interventions within team building. | Assistant proposal: play complete duels with and without casting, keeping the underlying rules comparable. | What moments do players enjoy, want to repeat or find frustrating? Does casting improve the experience? |

These are assistant-proposed experiments, not established findings or a mandatory
test protocol. Tactical depth and readability may help explain fun, but do not
replace the primary question. Numerical success thresholds remain undefined.
Persistence is no longer a required comparison: reversion is the selected rule.

## Scope decisions

The full loop is committed. Optional features and detailed rules still need
explicit decisions, as recorded below.

| Area | Existing direction or proposal | Prototype 02 decision |
| --- | --- | --- |
| Core combat | Automatic unit combat with player shapeshifting. | Included, in real time without gameplay pause; continuous movement bounded by the board. Attack and target-selection rules pending. |
| Active spell | Single-target shapeshifting; friendly and enemy targets. | Included; exact interaction and transformation effects pending. |
| Opponent | Single-player against an AI wizard. | Included; enemy casting, preparation and spending behaviour pending. |
| Battle scale | Board and team sizes are unspecified. | Three-creature starting packs proposed; board, field and reserve capacities pending. |
| Roster and network | Weighted outcomes depend on current form. | 12 fantasy forms and 12 animal forms, with three outgoing cross-roster outcomes per form. Candidate roster proposed above; individual forms, links and probabilities pending approval. |
| Form effects | Buff allies and disrupt enemies. | Preserve health percentage. Allied casts heal, ready attacks, cleanse and grant a level. Enemy casts keep basic-attack cooldowns and statuses, reset the target to level 1 and stun it for three seconds. See detailed rules. |
| Casting limits | One starting charge, capacity three. | One charge recharges every three seconds; retain three-second target immunity as a delegated default. |
| Information and pace | Outcome inspection is unresolved. | Real-time combat, no gameplay pause; interface details pending. |
| Preparation | Place creatures before combat. | Included on a grid; dimensions and legal placement zones pending. |
| Multiple rounds | Intended for the full duel. | Included, until one wizard has no health; draws and damage formula pending. |
| Transformation persistence | General notes left this for prototyping. | Forms, temporary levels and statuses reset each round. |
| Shop and gold | Intended creature-purchase economy. | Included every round, with increasing income and special first-shop conditions; values and offers pending. |
| Wizard progression | Separate resource and spell upgrades intended for the broader game. | Excluded from Prototype 02. |
| Creature merging | Working proposal for the broader game. | Excluded from Prototype 02. |
| Bench and bench casting | Working proposal with undefined purpose. | Pending: inclusion or deferral. |
| Starting packs and power-up | Replayability proposal. | Three-creature packs proposed for round 1; contents and purchase rules pending. No starting power-up selected. |
| Presentation | Readable 2D wizard board game preferred. | Cross-roster transformations and visual-only death ejection specified; camera, assets, other effects and audio pending. |

The general notes already defer multi-target transformations and attribute
exchanges beyond the initial single-target experiment. Additional active spells
are outside that initial spell scope. Multiplayer is outside the current project
scope. Any change to these boundaries should be recorded explicitly.

## Decision log

### 3 November 2026 — first scope discussion

The user selected the complete auto-battler loop as the necessary foundation for
evaluating the fun added by shapeshifting. They selected increasing round income,
transformation resets between rounds and real-time combat without gameplay pause.
Bench casting remains secondary. Exact rules and values are not implied by these
choices; see the scope table and working rules above.

### 3 November 2026 — combat, network and progression follow-up

The user specified grid placement followed by continuous combat movement, and a
visual-only death ejection after destroying the gameplay entity. They proposed
three-creature starting packs, specified three cross-roster transformation options
per form in both directions and requested an allied buff / enemy debuff per cast.
They confirmed +1 gold to round income each round, with 3 as a working starting
grant, and explicitly excluded creature merging and wizard upgrades. Cheap
creatures with transformation potential remain an exploratory hypothesis.

### 20 November 2026 — journey opponents

**Later playtest revision:** the forest order is now Hunter, Druid, Lumberjack,
Swamp witch, Archdruid, bringing transformations before the shop. The entire
island is an easy introduction, with a dedicated passive enemy
behaviour. Its only human forms are Archer, Shield Guardian and Spearman; its
only animal forms are Rabbit, Wolf and Deer, including transformation outcomes.
The last-creature safety net added then was removed on 27 November 2026: forest
damage is lethal and the player can lose there. See [[Journey and Opponents]]
for the current openings and explicit forest practice graph. This supersedes the original forest order below.

The user decided that the journey map teaches the existing rules gradually through
fifteen opponents, five per zone (forest, town, school of magic). Opponents are
complete characters, never creatures; some are wizards, others have no magic and
never cast. No opponent adds a rule or a special power: each introduces one
existing rule, every opponent of a zone must be beaten in order, and the fifth
opens the next zone. A merchant earning bonus gold and an alchemist shapeshifting
with potions were rejected because they added mechanics; a court mage replaces
the alchemist. The opponents, the rule order and how rules not yet introduced are
withheld are recorded in [[Journey and Opponents]].

### 21 November 2026 — playtest feedback

The user played the journey and listed 22 changes, handled one at a time.

- **Map:** beaten opponents no longer carry a star; their gold ring and the
  drawn route already show the win.
- **Map:** the next opponent springs out of the ground at the end of its path
  (gold ring, jump with squash and stretch, island-themed bits, pop), chosen
  among four animated proposals. See [[Journey and Opponents]].
- **Harvest lesson:** the light follows the first harvest's coins from the
  peasant into the purse, where "+N" rises; it no longer circles the peasant.
- **Leaving a replay:** a replayed duel shows an island medallion (top left, or
  Esc) that pauses it under a check / cross confirmation and returns to the map.
- **Map and duel transition:** cloud curtains in the map's flat cloud style roll
  in from both sides, cover the screen while it changes, then part, with a soft
  whoosh (chosen over an iris, a zoom, a vortex, a rising cloud sea, a spiral and
  a bloom; a noisy textured version was rejected as off the art direction).
- **Island scenery:** each opponent has a home, a prop or both (picked one by
  one); the forest's waterfall pours out of a rooted opening in its cliff into
  mist; a rope bridge on piers to the town, crystal steps from the keep's roof
  (where the king now stands) to the school.
- **Menu:** the title forms in the map's sky from creatures running through
  their transformation chains into vector-stroke letters; the island medallion
  pans the camera down to the islands. Splash screen deferred.
- **Screen layout:** the duel screen grows with the introduced rules (board and
  wizards centred before the shop, fight button right of the bench in every
  duel); the wizard panels became medallions with hearts on fixed-spacing
  arcs; the fight button is spotlit until the very first click on it. See
  [[Journey and Opponents]]. On windows wider or taller than 16:9 (phones),
  the duel is centred and its wooden table fills the rest of the screen, with
  no black bars, so the map, the clouds and the duel all span the full width
  (29 November 2026).
- **Map ambience:** nature sounds follow the sky cycle on the map (wind and
  birds by day, chimes in the golden mist, crickets and an owl at night).
- **Map icon:** every way back to the journey map (menu button, end of a duel,
  leaving a replay) shows the same sky-blue medallion with a floating island,
  replacing the folded paper map.
- **Druid's cast lesson:** the cue no longer invites a shapeshift of the tank
  (shield guardian), which would lose its armour and keep the aggro. It picks the
  least armoured ally, the farthest from the enemies on a tie, and falls back on
  the tank only when no other ally is left. See [[Journey and Opponents]].
- **Map routes:** the routes, drawn before the opponents' spots were fixed, are
  cleaned up: evenly spaced dots (a few on short hops, no overlap), each route
  stopping at the opponents' edge, the lumberjack's road past his cabin door,
  the king's road up to his keep's gate, and the school road below the
  archmage's rune circle so it never doubles his own road. See
  [[Journey and Opponents]].
- **No error for an unmet rule:** before the swamp witch introduces the hex,
  clicking an enemy during a fight does nothing at all (no fizzle, no error
  sound); before the merchant introduces trading, right-clicking an offer to
  lock it does nothing either.
- **Merge lesson:** the thief's duel opens with three shield guardians in the
  front line (no choice of composition) and two more coins; the demonstration
  merges the three into a one-star guardian and lasts until the player's first
  star. See [[Journey and Opponents]].
- **Thief's AI:** it merged too much; it now keeps at most two creatures with a
  star, through a per-opponent AI setting rather than a special case. See
  [[Journey and Opponents]].
- **Trading lesson:** the merchant's duel no longer spotlights the reroll button
  when the stall opens, which pushed a pointless reroll and felt compulsory.
  In every duel with trading, the button glints (a band of light, no dimming,
  no sound) only while a reroll makes sense: nothing left to buy, coins for the
  reroll and a creature, and room for one. A reroll turns the stall's panels
  over on a horizontal axis, the old offer, a plain back, the new one; locked
  offers stay. See [[Journey and Opponents]].
- **Board population:** the six plain round pips under the board that counted
  the player's fielded creatures became six gems set in the board's wooden
  frame, on both sides: blue under the player's edge, red over the opponent's,
  one lit per creature on the board, with a pop and a sparkle as it lights; the
  full-board warning turns the player's rims red. Chosen among four proposals
  (pawns, pennants, gems, portraits) tried in the real duel. The merge-progress
  circles stay as they are. See [[Journey and Opponents]].
- **Sound effects:** the sounds from before 14 November (the synthesised set,
  rendered to files) are the game's sounds again; the recordings integrated
  that day for hits, placement, victory, defeat, bless, hex, click, fight start,
  purchase and missing gold were deleted from the game, as was the in-game
  comparison between the two sets (21 November).

### 22 November 2026 — the title island

The title of 21 November (creatures turning into stroked letters, one after
another) read as generic and slow. Five rounds of proposals, each playable in
the engine with the game's assets, led to the title island:
- **Round 1, four directions:** an island whose letters are earth and grass, a
  moonrise with DUEL in silhouette, a hat spitting the letters out, the wand's
  scroll stamped with the title. The user preferred them all to round 2, but the
  moonrise broke the pan to the islands (a night scene in the day sky).
- **Round 2, between the hat and the scroll:** the user found them long (letters
  appearing one by one) and soft. Kept as rules for the title: the whole title
  lands at once with impact, its last image must be composed and keep moving,
  and it gets its own jingle instead of the map's ambience.
- **Round 3, short and punchy:** the island was chosen.
- **Round 4, the island in the map's space:** to its left, with footsteps from
  its cottage to the hunter, for continuity between menu and map. Rejected: a
  bridge hanging in the sky before the island arrives; footsteps that always end
  on the hunter, even when the save is further on.
- **Round 5:** the bridge unrolls from the island once it has landed, together
  with the medallion; leaving the title replays the journey up to the current
  opponent. The waterfall was dropped. Then four light variations on the
  medallion (now on the bridge's side, where the eye goes, rather than under the
  island) and on how the opponents come back: a fast cascade, a walk with pops,
  the walk with a rising scale, all at once. **The walk was chosen**, with the
  medallion on the bridge near the screen's edge and gliding chevrons.

### 24 November 2026 — the replay's last opponent

- On relaunching a save, the fast walk stopped before the current opponent,
  whose road was then traced at the normal pace (3.6 s): fast then slow broke
  the impact. Four proposals ran in the real game, all walking the last road at
  full speed: the usual rise at once, a big jump landing with a shake, a gold
  beam from the sky, a camera punch-in. **The usual rise at once was chosen.**

### 24 November 2026 — the title's way to the map

- A player read the title as a loading screen: the medallion on the bridge did
  not look like something to press. Four proposals ran in the real game, all
  keeping the island medallion (the icon reused by every way back to the map):
  a pulsing beacon, a gold play badge on the medallion, a hand tapping it, a
  play pill stretching along the bridge. **The pulse was chosen:** the
  medallion 30 % larger, breathing, two gold rings rippling out of it, bolder
  chevrons. Its tap area grows with it.

### 27 November 2026 — the map camera on phones

- On a small phone screen the whole map, and the title's whole frame, read too
  small. On mobile devices (a mobile browser, a mobile build or a touch
  screen) the islands' camera now zooms in (x2 by default, against the
  whole-map framing) on the next opponent. It follows the replay's footsteps
  and the tip of a road being traced, eased by a smooth damp (or a lerp). The
  player may drag to pan; after 5 idle seconds the camera returns to the next
  opponent. The title frames its island and medallion more tightly (title
  fill 0.6), always keeping the medallion on screen.
- Desktop keeps the one-screen map of "World-map composition and connections"
  (until 29 November 2026, when Windows adopted the zoomed camera too).
- On every device the player may zoom the islands, from the whole map up to
  x4: two-finger pinch on phones, mouse wheel or touchpad pinch on the Web and
  Windows, centred on the fingers or cursor. Like a pan, it lasts until the
  idle return, which restores the usual zoom.
- Every value is still being tuned on a real phone in a hidden developer panel
  (Ctrl+Shift+C or a three-finger tap): zoom scope, map zoom, follow mode and
  time, pan, pinch and wheel zoom, max zoom, idle return, title fill. The chosen values become the defaults
  in `MapCameraTuning`.

### 29 November 2026 — retry after a defeat

- A lost duel only led back to the map. The defeat screen now also offers a
  retry: the same opponent again, from the team choice, with the journey
  unchanged. The clouds cover the screen from the retry button and part on the
  board, without passing through the map. A victory still shows the island
  medallion alone.
- Four proposals ran in the real game: the fight medallion in a turning arrow,
  the opponent's portrait with an arrow badge, a heart refilling as an arrow
  winds back, a larger wand drawing a magic trail (the map button smaller).
  **The opponent's portrait was chosen:** the opponent who won idles in a
  medallion like the HUD's (red ring, gold outer ring), with a small gold badge
  whose circular arrow turns. It sits right of the island medallion, both the
  same size under the skull, and lands 0.35 s after the defeat with a small
  overshoot.
- Playtest the same day: the order felt backwards, the way out showing before
  the retry. **The retry now takes the centre under the skull, alone, and lands
  first (0.35 s).** The island medallion comes second (0.8 s), growing in at
  the small size of the duel's top-left corner, where a replayed duel keeps the
  way back to the map. A victory keeps the island medallion centred under the
  crown.

### 29 November 2026 — island endings and the player's headwear

- The game had no ending. Direction agreed earlier with the user: once beaten,
  the archmage gives the player his hat, which becomes the player's portrait in
  the duel medallion (replacing the blue hat; playtest point 17). The user
  wants the moment to weigh: its own music, many visual effects, a build-up of
  tension rather than a one-frame swap, then an image worthy of an ending.
- Four proposals ran in the real game, each from the archmage's last heart
  breaking, each with its own synthesised cue that peaks as the hat lands:
  1. **The bow:** he steps out of his medallion onto the board, bows to the
     player, lifts his hat, which rises and gathers sparks; a held breath; it
     flies onto the player's medallion, in place (6.8 s). Confetti, rays.
  2. **The stars:** night falls; his hat flies into the sky and becomes a
     constellation that sky stars stream into; it collapses into a star that
     falls onto the player's medallion, raised to the centre (6.2 s). Stardust
     and shooting stars; the constellation re-forms faintly above.
  3. **The metamorphosis:** the hat leaves his portrait and spins over the
     board; the player's creatures orbit it, shapeshifting faster and faster;
     the vortex swallows the medallion and bursts (5.4 s): the blue hat has
     become the archmage's, the creatures are thrown home and the medallion
     returns to its place in the duel screen.
  4. **The guard of honour:** the medallion rises to the centre; the fourteen
     beaten opponents rise from the ground around it, the archmage at the top;
     a march, spotlights and a pillar of light; he throws his hat high and it
     falls into the light (7.0 s); fireworks and cheering.
- **Decided: every island ends, not only the journey.** The first victory over
  each island's last opponent plays an ending in which that opponent hands over
  its headwear, which replaces the player's: the archdruid's druid hat after the
  forest, the king's crown after the town, the archmage's hat after the school.
  The endings grow from island to island: the forest plays a **short bow**
  (about 3 s to the landing, no build-up, no confetti), the town the **full
  bow** (proposal 1), the school the **guard of honour** (proposal 4). In the
  guard of honour, the archdruid and the king appear with their headwear, as on
  the map.
- The archdruid had antlers and no hat; he now wears a druid hat, chosen among
  four drawn proposals (antlers through a bark hat; a hat of leaves with an
  acorn; a moss hat with a mushroom; a twig circlet): **a bark hat with a bent
  tip, a moss band, leaves and a glowing gem, his antlers through it.**
- The player always wears the latest headwear won, in every later duel,
  replays included; it follows the saved progress. A replayed island boss ends
  on the usual victory. Each ending ends on the island medallion, which leads
  back to the map.
- The boss still wore the headwear it had just handed over when the player
  came back to the map, which jarred. On that first return only, it stands
  bare on the map; it wears its headwear again once the next duel starts.
- Rejected: the stars and the metamorphosis; the same bow for the forest and
  the town; the crown stacked on the druid hat; headwear depending on the
  island being played; a chooser between won headwear.

### 29 November 2026 — inspection card and the strip under the board

- The magnifier's inspection opened its card at a fixed place whatever was
  tapped. It now opens where the tap or click lands, like a hover card.
- The enlarged layout had moved the fight's charge crystals to the right of the
  board, and the bench shrank and docked at the bottom. The user preferred the
  crystals under the board. **Decided:** when the fight starts, the bench sinks
  off the bottom of the screen and the crystals rise into its place; both the
  bench and the crystals are centred on the board's width. The benched
  creatures can no longer be inspected during the fight.
- The druid's duel (wand without shop) keeps a strip under its board for the
  crystals, so its board is slightly smaller than the hunter's.

### 29 November 2026 — choice cards light together on touch screens

- One of the three starting compositions sometimes started lit, especially on
  mobile WebGL. Cause: hover follows the pointer position, and the click or tap
  that opened the choice (often on a difficulty card at the same spot) left it
  over one card; on a touch screen it stays there until the next tap.
- **Decided:** on a touch screen, every choice card (compositions and unlocked
  difficulties) shows its hover look at once, because the effect is pleasing
  and no card should look recommended. With a mouse, hover only answers once
  the pointer has moved since the cards appeared. On touch, the opponent panel
  no longer previews a difficulty's hat.

### 29 November 2026 — the zoomed map camera on Windows too

- Used to the zoomed islands' camera on Android and in WebGL, the user asked
  for it in the Windows build as well. **Its scope now defaults to every
  device** (`MapCameraTuning` scope "Always"): the zoom on the next opponent,
  the follow, the pan, the idle return and the tighter title apply on desktop
  too. The hidden panel (Ctrl+Shift+C) can still set "Mobile only" or "Off".

## Playtest plan and completion criteria

The expected audience includes jam players trying other participants' games, as
well as the two developers playing, exchanging feedback and iterating together.
No development time budget has been supplied. The prototype must support a
complete playable duel; a polished jam release is not automatically implied.

Detailed playtest procedure remains open. For each selected question, define the playable
setup, the variant to compare if needed, observations to collect and what result
would lead us to retain, change or discard the proposal.

Completing implementation and validating a design hypothesis are separate outcomes.
A playable prototype may reveal that a proposal should be changed or rejected.

## Delegated simple defaults for production

The user authorized choosing the simplest generic rules for the remaining loop,
without further design approval. These are adjustable implementation defaults,
not claims that the user personally selected each value.

| Area | Initial default |
| --- | --- |
| Board | 8 x 6 placement cells, with each team preparing in its own 8 x 3 half. Continuous movement during combat. |
| Capacity | Up to 6 fielded creatures and 6 reserves per team. No movement between board and reserve during combat. |
| Starting pack | Choose one free pack of three creatures; then receive the first 3-gold grant and access the normal shop. Pack contents selected from the candidate roster during implementation. |
| Shop | Three random fantasy creature offers; each offer can be bought once. Free refresh at each round's start; no manual reroll initially. Animals are transformation outcomes only. |
| Prices and sales | Initial prices: 1/2/3 gold according to baseline creature strength, assigned with numerical stats. Sell during shopping/preparation for purchase price; keep unspent gold. |
| Combat roster | All owned creatures return for preparation, including those killed, at full health in their purchased form and level 1. |
| Targeting | Nearest living enemy, retained until dead or unreachable. Creature-specific candidate behaviours override only when implemented explicitly. |
| Movement | Direct steering plus local separation, confined to an obstacle-free board; target hitboxes and soft body separation. No terrain/pathfinding subsystem initially. |
| Wizard health | 10 starting HP each; the loser takes 1 damage per surviving enemy creature, independent of temporary levels. |
| Draws and timeout | Mutual elimination or a 60-second timeout is a draw with no wizard damage. Evaluate after resolving the current simulation tick. |
| Enemy wizard | Same health, capacity, income and casting rules; simple affordable purchases and fixed placement priorities. Cast on a random eligible target when a charge is available. |
| Controls and information | Drag to place in preparation; explicit start-combat button; right-click to cast. Show health, temporary levels, charges, immunity and the three possible outcomes with their chances on hover, without pausing. |
| Bench casting | Deferred; combat casts target living fielded units only. |
| Ability cooldowns | Keep their remaining time across form changes; new forms cannot obtain an immediate ability cast merely by entering the form. Basic attack readiness is the explicit exception. Initial ability cadence is assigned with creature data. |

Implementation can now begin using these defaults. Candidate abilities, numerical
base statistics, prices and pack compositions are data-authoring tasks during
production; they need not block the shared combat foundation. All 24 forms remain
in scope. Validate the candidate set while implementing it rather than silently
reducing the roster.

### 3 November 2026 — powerful spell follow-up

The user selected a strong initial spell, health-percentage preservation plus a
10% heal, basic attack reset, retained positive effects, possible cleansing,
allied level gains and preservation of enemy levels. Their final level increment
was +1. They rejected easy cancellation of opposing casts and requested long
form-return routes. They selected one starting charge, capacity three and a
three-second recharge, and delegated the simplest choices for remaining rules.
The concrete defaults and the eight-stage network above are assistant choices
under that delegation. No Godot implementation is made by these design updates.

### 3 November 2026 — implementation scoping

Before the first implementation in `prototypes/prototype_02`, the user selected:
procedural shapes and icons with as little on-screen text as possible (stated as
a rule for every prototype), a top-down board, synthesized sound effects and
English for the rare interface text; all 24 candidate abilities; short combats of
about 20-30 seconds; visible homing projectiles; outcomes and chances on hover;
three thematic starting packs; a simple casting heuristic and role-balanced
purchases for the AI; a no-spell comparison mode, x2 combat speed and automated
tests. Numerical statistics, ability parameters and pack contents are assistant
values documented in the prototype's README; they are not approved balance.
