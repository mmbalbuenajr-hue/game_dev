# Elements and the armoury

## The seven elements
`Elements` (`game/combat/elements.gd`): Fire `fire`, Frost `frost`, Storm `lightning`, Earth `earth`, Light `holy`, Shadow `dark`, Blood `blood`. They are damage types like slash and blunt
(`DamageTypes`): a monster's `multipliers` says how hard each hits it, and armor doesn't stop them. **Give every new monster a number for all of them.** In short: fire burns wood, webs and frost; frost
bites spiders, roots and slime; storm runs through slime and ice; earth breaks ice and wisps; light hurts everything of the Long Dusk; shadow eats at beasts and roots; blood wounds warm beasts.

Where a player sees it: the armoury, the picture of him in the bag, tooltips, the workbench, the Book of Items, and the Book of Monsters (WEAKNESS). Icons `assets/art/ui/settings/icon_<id>.png` (11 x 11).

- `ArmorSet.element`: the set's. All three pieces add +2 of it to every hit (`strike_<element>` in `bonuses`).
- `ItemData.extra_damage`: what a sword adds (6 slash + 4 of its element; the Ravenwing Sword 7 + 3, the Storm Sword 6 + 3).
- `ItemData.aura`: how it looks in hand (`WeaponAura`): storm has its bolts, the others let a few specks go (`MOTES`) and shed a small light at night; `aura_tint` for another color. `ImpactFx` adds specks to a hit.
- `ItemData.fumes` (`SuitFx`): the furnace smokes from its two pipes, the pyre's helm burns, the inquisitor's lantern shines at night.

Both combo skills change with the sword's element: docs/combat.md "Elements of the Crushing Slash" and "Elements of the Shield Slam".

## The nine element armors
Manny's choice of twenty designs (`assets/art/rig/source/ideas/`): Living Furnace and Pyre Knight (fire), White Bear Templar (frost), Amber Beetle (earth), Lantern Inquisitor, White Lion and Dawn Herald
(light), Grave Keeper (shadow), Blood Thorn (blood). With the Knight, Storm Sovereign (storm) and Raven Oath (shadow) that makes twelve.
Art: `tools/make_rig_armors.py` cuts them from two sheets each (`oa_turnaround`, painted over the raven's in the same pose, so the raven's outlines fit all; `oa_arms`). To add one: paint both sheets, give it
a line in `ARMORS` (the boxes of its head, five sides), run it, import, and a line in `tools/armor_builder.gd`. What hangs on the back is a `RigCape`; `"stiff"` things (pipes, wing covers) don't sway.
They can't be made at the workbench yet: no recipes.

## The armoury
`Armoury` (`game/ui/armoury.gd`, F4 or the button over the bag; made by `main.gd`): every set in `data/sets/` with an `order`, apart from the bag, for testing for now. Its gear never runs out: what belongs to
such a set goes back there when it is swapped or taken off in the armoury; anything else goes to the bag (or stays on when that is full).
