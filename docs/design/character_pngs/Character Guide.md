# Character guide

Recruit fantasy fighters; discover animals through shapeshifting. Forest and Town have smaller rosters and their own transformation routes; School opens all 24 forms.

Base stats before stars, levels, statuses and frenzy. Attack interval is in seconds; range in cells; speed in cells/second. Power damage is before armour.

**Timing:** Initial delays apply to a fresh fight; targets, stuns and movement can delay activation. Ability cooldowns carry across transformations. Rabbit and Skunk allied-entry bonuses apply from the Archdruid onwards.

**Scaling:** Stars multiply health and basic damage by 1 / 1.8 / 3.24 / 5.832. Temporary levels add 20% per level above one; both bonuses multiply. Cleave, charge, fireball and burn also scale; other power values stay fixed.

## Fantasy fighters

### Pitchfork Peasant (`peasant`)

Melee · 1 gold

Health 85 · Damage 6 · Attack interval 1s · Range 0.3 · Speed 1.6 · Armour 0%

**Power:** Harvest: 1 / 2 / 4 / 8 gold at 0 / 1 / 2 / 3 stars.

**Trigger:** Combat starts, while fielded; available from the Innkeeper.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Rabbit | Turtle | Deer |
| School | Rabbit | Turtle | Deer |

### Shield Guardian (`guardian`)

Melee · 2 gold

Health 220 · Damage 7 · Attack interval 1.3s · Range 0.3 · Speed 1.1 · Armour 40%

**Power:** No special ability; relies on health and armour.

**Trigger:** Normal basic attacks.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Forest | Deer | Wolf | Rabbit |
| Town | Deer | Turtle | Wolf |
| School | Turtle | Deer | Rabbit |

### Berserker (`berserker`)

Melee · 2 gold

Health 155 · Damage 10 · Attack interval 1.1s · Range 0.3 · Speed 1.7 · Armour 10%

**Power:** Attack interval shortens as health falls, by up to 55%.

**Trigger:** Passive; updates with remaining health.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Gorilla | Wolf | Porcupine |

### Duelist (`duelist`)

Melee · 2 gold

Health 135 · Damage 12 · Attack interval 0.9s · Range 0.3 · Speed 1.8 · Armour 10%

**Power:** Parry cancels one incoming melee or ranged basic attack; other damage is unaffected.

**Trigger:** Ready at combat start; 4s recharge after a block.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Wolf | Gorilla | Porcupine |

### Assassin (`assassin`)

Melee · 2 gold

Health 105 · Damage 20 · Attack interval 1.1s · Range 0.3 · Speed 2.6 · Armour 0%

**Power:** Initially pursues the farthest enemy; no stealth or teleport.

**Trigger:** First target selection; may switch if another enemy is within reach.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Wolf | Rabbit | Porcupine |
| School | Eagle | Snake | Peacock |

### Spearman (`spearman`)

Melee · 1 gold

Health 110 · Damage 9 · Attack interval 1.1s · Range 1.3 · Speed 1.5 · Armour 10%

**Power:** No activated ability; its long reach lets it strike from behind the front line.

**Trigger:** Normal basic attacks.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Forest | Wolf | Rabbit | Deer |
| Town | Wolf | Porcupine | Rabbit |
| School | Rhinoceros | Leopard | Skunk |

### Archer (`archer`)

Ranged · 1 gold

Health 85 · Damage 7 · Attack interval 0.8s · Range 4.5 · Speed 1.8 · Armour 0%

**Power:** Retreats from nearby melee enemies while reloading.

**Trigger:** Passive, when a melee enemy is within 0.5 cells and the shot is not nearly ready.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Forest | Rabbit | Wolf | Deer |
| Town | Rabbit | Wolf | Peacock |
| School | Snake | Eagle | Peacock |

### Crossbowman (`crossbowman`)

Ranged · 3 gold

Health 105 · Damage 31.2 · Attack interval 2.2s · Range 5 · Speed 1.2 · Armour 0%

**Power:** Armour-piercing bolts hit up to 1 / 3 / 5 / 5 targets at 0 / 1 / 2 / 3 stars. Each bounce retains 70% damage, within 5 cells; parries do not stop the chain.

**Trigger:** Every basic shot; additional targets require at least one star.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Leopard | Rhinoceros | Skunk |

### Pyromancer (`pyromancer`)

Ranged · 3 gold

Health 90 · Damage 12 · Attack interval 1.7s · Range 4 · Speed 1.3 · Armour 0%

**Power:** Basic shots splash within 1 cell. Shots burn for 5 damage/s over 4s. A 1s channel launches a 120-damage armour-piercing fireball.

**Trigger:** Target in range. First channel after 6s; 15s cooldown after release. Basic shots favour less-burned targets.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Porcupine | Peacock | Wolf |
| School | Skunk | Leopard | Rhinoceros |

### Frost Mage (`frost_mage`)

Ranged · 2 gold

Health 115 · Damage 7 · Attack interval 1.3s · Range 4 · Speed 1.3 · Armour 0%

**Power:** Shots slow movement and attacks by 50% for 1s. A 1s channel creates a 3 × 3-cell blizzard: 7.2 damage/s and chill for 3s.

**Trigger:** Enemies in range. First channel after 2s; 9s cooldown after release. Overlapping storms do not stack.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Turtle | Porcupine | Peacock |
| School | Peacock | Snake | Eagle |

### Cleric (`cleric`)

Ranged · 2 gold

Health 110 · Damage 5 · Attack interval 1.4s · Range 3 · Speed 1.4 · Armour 10%

**Power:** Heal 22 health on the most wounded ally within 3.5 cells, including itself.

**Trigger:** An ally is below 95% health. Ready after 2s; 3.5s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Deer | Peacock | Turtle |
| School | Deer | Turtle | Rabbit |

### Bard (`bard`)

Ranged · 2 gold

Health 105 · Damage 5 · Attack interval 1.2s · Range 3 · Speed 1.4 · Armour 0%

**Power:** All living allies, including the Bard, gain 35% basic attack speed for 3s; refreshes without stacking.

**Trigger:** First beat after 0.5s, then every 1s. No range limit.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Peacock | Deer | Porcupine |
| School | Porcupine | Wolf | Gorilla |

## Animal forms

### Turtle (`turtle`)

Melee · Animal

Health 245 · Damage 6 · Attack interval 1.4s · Range 0.3 · Speed 0.8 · Armour 30%

**Power:** Shell adds 50 armour points for 2s; movement and attacks stop.

**Trigger:** Hurt within the last second and ability ready. Ready at combat start; 6s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Pitchfork Peasant | Spearman | Cleric |
| School | Berserker | Bard | Duelist |

### Rhinoceros (`rhino`)

Melee · Animal

Health 215 · Damage 14 · Attack interval 1.8s · Range 0.3 · Speed 1.4 · Armour 25%

**Power:** Charge deals ×2 basic damage and pushes the target back 1.2 cells.

**Trigger:** Current target is more than 1.5 cells away. Ready at combat start; 8s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Shield Guardian | Pitchfork Peasant | Cleric |

### Gorilla (`gorilla`)

Melee · Animal

Health 200 · Damage 15 · Attack interval 1.7s · Range 0.4 · Speed 1.3 · Armour 10%

**Power:** Full basic damage to enemies within 0.9 cells of the target.

**Trigger:** Every melee attack; no separate cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Assassin | Frost Mage | Archer |

### Wolf (`wolf`)

Melee · Animal

Health 150 · Damage 11 · Attack interval 1s · Range 0.3 · Speed 2.2 · Armour 5%

**Power:** +40% basic attack speed with another ally within 2 cells.

**Trigger:** Passive; any allied form counts. Ends when isolated.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Forest | Spearman | Shield Guardian | Archer |
| Town | Spearman | Assassin | Shield Guardian |
| School | Archer | Assassin | Frost Mage |

### Leopard (`leopard`)

Melee · Animal

Health 120 · Damage 15 · Attack interval 0.8s · Range 0.3 · Speed 2.8 · Armour 0%

**Power:** Pursues the enemy with the lowest health percentage within 4 cells; otherwise the nearest enemy.

**Trigger:** Reassesses its target every second.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Pitchfork Peasant | Shield Guardian | Cleric |

### Rabbit (`rabbit`)

Melee · Animal

Health 135 · Damage 10 · Attack interval 0.65s · Range 0.3 · Speed 3 · Armour 0%

**Power:** Leaps behind an enemy in the deepest back row, then readies its basic attack. Allied entry into Rabbit also readies the leap.

**Trigger:** Back-row target is out of reach. Ready at combat start; 8s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Forest | Archer | Spearman | Shield Guardian |
| Town | Archer | Assassin | Pitchfork Peasant |
| School | Duelist | Berserker | Bard |

### Snake (`snake`)

Melee · Animal

Health 125 · Damage 6 · Attack interval 1s · Range 0.3 · Speed 1.8 · Armour 0%

**Power:** Bites apply poison: 7 damage/s for 4s. Further bites refresh it without stacking.

**Trigger:** Each bite against a surviving target; no separate cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Crossbowman | Pyromancer | Spearman |

### Skunk (`skunk`)

Melee · Animal

Health 145 · Damage 7 · Attack interval 1.2s · Range 0.3 · Speed 1.6 · Armour 5%

**Power:** Spray removes 30 armour points for 4s within 2 cells. Allied entry makes enemies within 2.5 cells flee for 2s.

**Trigger:** An enemy is within spray range. Ready after 2s; 5s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Cleric | Shield Guardian | Pitchfork Peasant |

### Eagle (`eagle`)

Melee · Animal

Health 135 · Damage 13 · Attack interval 1s · Range 0.3 · Speed 2 · Armour 0%

**Power:** Dives onto the farthest enemy for 30 damage, then fights in melee.

**Trigger:** Target is more than 2 cells away. Ready after 1.5s; 7s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| School | Spearman | Crossbowman | Pyromancer |

### Porcupine (`porcupine`)

Melee · Animal

Health 165 · Damage 6 · Attack interval 1.1s · Range 0.3 · Speed 1.3 · Armour 15%

**Power:** Retaliates for 5 damage against melee attackers; ranged attacks do not trigger it.

**Trigger:** Each incoming melee hit; no cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Bard | Frost Mage | Pyromancer |
| School | Frost Mage | Archer | Assassin |

### Deer (`deer`)

Melee · Animal

Health 155 · Damage 7 · Attack interval 1.2s · Range 0.3 · Speed 1.9 · Armour 0%

**Power:** Allies within 2.8 cells, including itself, regenerate 5 health/s.

**Trigger:** Continuous aura; no activation or cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Forest | Shield Guardian | Archer | Spearman |
| Town | Shield Guardian | Cleric | Bard |
| School | Bard | Duelist | Berserker |

### Peacock (`peacock`)

Melee · Animal

Health 140 · Damage 7 · Attack interval 1.2s · Range 0.3 · Speed 1.7 · Armour 0%

**Power:** Enemies within 2.6 cells have their attack interval multiplied by 1.8 for 4s. Movement is unchanged.

**Trigger:** An enemy is within display range. Ready after 2s; 6s cooldown.

| Island | 55% | 30% | 15% |
| --- | --- | --- | --- |
| Town | Pyromancer | Archer | Frost Mage |
| School | Pyromancer | Spearman | Crossbowman |
