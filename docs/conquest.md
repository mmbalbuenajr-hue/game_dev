# Crown & Conquest

An auto-battler with figurines. Both sides set up an army on their own rows, unseen; then the carved figurines wake up and fight by
themselves. Nobody commands them. No figurine is ever lost. No king is needed: he is one figurine like the others, with orders to give.

**Phase 1 (done): the match itself.** F9 opens a test board: against the computer, both sides set up by hand, or two computers to
watch; lent figurines, nothing is saved. **Later phases:** collecting, merchants, townsfolk, the tavern, other hunters.

## A match
Set up (drag figurines from the box to a tile, drag to move, right click to take off) → READY → both armies are shown → they wake up →
the fight → the result → all figurines back in the box → PLAY AGAIN keeps the army. GIVE UP asks once more, then the other side wins.

Rules in `data/conquest/rules.tres`: board 8 x 8 hexagons, 3 rows each, 12 figurines, 25 points, 75 s, 20 steps a second.
The last army standing wins; both down in the same step is a draw. When time is up the stronger army wins (points x health left);
less than 5% apart is a draw (`time_up` DRAW: always a draw).

## Files
| What | Where |
|---|---|
| Hexagons: neighbours, distance | `ConquestHex` (tile = column, row; odd rows half a tile right) |
| Who stands where, ways | `ConquestNav` |
| An army, may it stand so? | `ConquestArmy`, `ConquestDeployment` |
| Figurines, abilities, effects, bonuses | `FigurineData`, `FigurineAbility`, `FigurineEffect`, `FigurineSynergy` (read by `ConquestBook`) |
| The simulation | `ConquestFight`, `ConquestUnit` |
| Whom he goes for, where he walks | `ConquestBrain` |
| Abilities, states, bonuses | `ConquestAbilities`, `ConquestStatus`, `ConquestSynergies` |
| Phases, result | `ConquestMatch`, `ConquestResult` |
| An army by the computer | `ConquestRecruiter` |
| His figurines and three armies | `FigurineBox` |
| Pictures and mouse | `view/ConquestBoardView`, `view/ConquestScreen` |

`ConquestMatch.between_two(a, b, seed)` plays a whole match at once, unseen (about 0.08 s): for NPC against NPC. Two PCs with the same
armies and seed get the same fight; `ConquestResult.digest` proves it.

## The fight
- **Fair:** each step the order is shuffled by the seeded dice; whoever is at 0 health falls only at the end of the step, so two can
  fall together. Both sides see the board as twins (`ConquestHex.opposite`). Equal armies win equally often (checked).
- **Energy:** by itself (4 a second), by each attack (`energy_per_attack`) and by being hurt. Full + cooldown over + worth it = the
  ability is used. Abilities that always work (`ON_HIT`, `BRACE`, `RISE`) need none and show no bar.
- **Damage:** armor stops slash, pierce and blunt, magic resistance fire, frost, holy and dark: x 100 / (100 + 5 x points).
- **States:** stun, freeze, root, taunt, slow, poison, bleed, burn; haste, might, guard. Fire thaws ice, frost puts out fire.
- **No endless loops:** cooldown at least 1 s; after a stun or freeze he can't be held for 2 s; poison adds up to 3 doses; shields don't
  pile up; a summoner calls at most 6 in a fight and the called call nobody; healing gets weaker after 40 s and stops.

## A new figurine
A line in `UNITS` (and `ABILITIES`) of `tools/conquest_data_builder.gd` and in `WHO` / `HEADS` of `tools/make_conquest_art.py`, run both,
import. The builder keeps files that are there (designer edits); `-- force` writes all anew. An ability is an *aim* (whom it reaches)
and a list of *effects* (damage, heal, shield, state): most new ones need no code.

## Pictures
Our own drawing (`tools/make_conquest_art.py`): small, big heads, thick dark outline, big weapons. `<id>.png` 16 frames of 60 x 40, feet on row
35, looking right; `<id>_carved.png` light and dark wood; `tiles.png`, `rim.png`, `cloth.png`, `fx.png`, `states.png`.
