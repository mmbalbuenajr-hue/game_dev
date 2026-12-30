# Elements and the armoury

## The twelve elements
`Elements` (`game/combat/elements.gd`): Fire `fire`, Frost `frost`, Storm `lightning`, Earth `earth`, Light `holy`, Shadow `dark`, Blood `blood`, Nature `nature`, Wind `wind`, Bone `bone`, Poison `poison`, Water `water`. They are damage types like slash and blunt
(`DamageTypes`): a monster's `multipliers` says how hard each hits it, and armor doesn't stop them. **Give every new monster a number for all of them.** In short: fire burns wood, webs and frost; frost
bites spiders, roots and slime; storm runs through slime and ice; earth breaks ice and wisps; light hurts everything of the Long Dusk; shadow eats at beasts and roots; blood wounds warm beasts; vines hold goblins; wind tears webs and wisps; bone goes deep into big beasts; poison is bad for warm blood;
water washes webs away and cracks frozen things.

Where a player sees it: the armoury, the picture of him in the bag, tooltips, the workbench, the Book of Items, and the Book of Monsters (WEAKNESS). Icons `assets/art/ui/settings/icon_<id>.png` (11 x 11).

- `ArmorSet.element`: the set's. All three pieces add +2 of it to every hit (`strike_<element>` in `bonuses`).
- `ItemData.extra_damage`: what a sword adds (6 slash + 4 of its element; the Ravenwing Sword 7 + 3, the Storm Sword 6 + 3).
- `ItemData.aura`: how it looks in hand (`WeaponAura`): small things of the element leave the blade all the time (`Bits.idle`, `MOTES` = how many), storm has its bolts besides; and shed a small light at night; `aura_tint` for another color. `ImpactFx` adds specks to a hit.
- `ItemData.fumes` (`SuitFx`): the furnace smokes from its two pipes, the pyre's helm burns, the inquisitor's lantern shines at night.

The skills change with the sword's element: docs/combat.md "Elements of the Crushing Slash" and "Elements of the Shield Slam".

## The nine element armors
Manny's choice of twenty designs (`assets/art/rig/source/ideas/`): Living Furnace and Pyre Knight (fire), White Bear Templar (frost), Amber Beetle (earth), Lantern Inquisitor, White Lion and Dawn Herald
(light), Grave Keeper (shadow), Blood Thorn (blood). With the Knight, Storm Sovereign (storm) and Raven Oath (shadow) that makes twelve.
Art: `tools/make_rig_armors.py` cuts them from two sheets each (`oa_turnaround`, painted over the raven's in the same pose, so the raven's outlines fit all; `oa_arms`). To add one: paint both sheets, give it
a line in `ARMORS` (the boxes of its head, five sides), run it, import, and a line in `tools/armor_builder.gd`. What hangs on the back is a `RigCape`; `"stiff"` things (pipes, wing covers) don't sway.
They can't be made at the workbench yet: no recipes.

## The fourteen later ones (30 Dec 2026)
Manny's picks out of twenty-five: Ivy Templar, Mushroom Hermit (nature), Steppe Rider, Jade Drake Rider (wind), Ossuary Warrior, Ram Skull Lord (bone), Venom Alchemist, Plague Doctor, Toad Lord (poison),
Deep Sea Warrior, Drowned Captain, Turtle Knight, Tide Priest, Pike Lord (water). Made the same way; in `ARMORS` a head may have a seventh number (the middle of the neck, when a plume or a snout makes it
lopsided), a back may have `"turn"` (sides painted blowing the wrong way). The alchemist's flasks smoke a little green and shine at night (`SuitFx`). Water must never look like ice or lightning.

## The armoury
`Armoury` (`game/ui/armoury.gd`, F4 or the button over the bag; made by `main.gd`): every set in `data/sets/` with an `order`, apart from the bag, for testing for now. Its gear never runs out: what belongs to
such a set goes back there when it is swapped or taken off in the armoury; anything else goes to the bag (or stays on when that is full).

## Swords (30 Dec 2026)
Every sword has its own shape (flamberge, cleaver, raven's wing, sickle, trident ...), so one tells them apart in the hand: `tools/make_swords.py` cuts them from two
OpenArt sheets (`assets/art/rig/source/swords/`: ga5IHWOLcXCayGOOVmTV, vV3GTItJDrWnc1EqCUL0) with a scabbard each; `tools/swords_builder.gd` puts them on the items.
Run both after `make_rig_armors.py`, which writes plainer ones of the same names. A new sword needs an outline of its own.
