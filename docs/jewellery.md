# Rings and amulets

Isolde the jeweler makes them (talk to her: "Can you make me a ring or an amulet?"): her bench is the `CraftingPanel` with the station `&"jeweller"`
(`open_station`), the gold in a recipe goes to her purse (`Settlement.paid`). She sells one now and then, too. One **ring** and one **amulet** can be worn
(`ItemData.Slot.RING`, `AMULET`; right click in the bag, or drag).

A jewel is an ARMOR item with `slot`, stats, and `charm`: a dictionary of what it does while worn (`Equipment.charm(power)`, `strikes()`):

| key | what |
|---|---|
| `max_health`, `max_stamina`, `max_mana`, `health_regen`, `stamina_regen`, `mana_regen` | like a set bonus |
| `strike_<damage type>` | flat extra damage of that type on every hit (through `DamageCalc`: Offense raises it, the monster's multiplier counts) |
| `poise` | that share more poise damage |
| `venom` | poison lasts that share less long |
| `dark` | corrupted monsters hurt that share less |
| (`ItemData.warm`) | the cold can't slow him |

| Jewel | Does | Costs him | Made of |
|---|---|---|---|
| Garnet Ring | +2 fire on every hit | -1 Endurance | garnet, iron ingot, 40 gold |
| Moonstone Ring | +2 frost on every hit | -1 Endurance | moonstone, iron ingot, 40 gold |
| Boar-Tusk Band | +20% poise damage | -1 Mobility | 4 boar tusks, leather, 15 gold |
| Wolf-Eye Ring | +3 Precision | -1 Defense | 5 wolf fangs, iron ingot, 25 gold |
| Amber Amulet | warm, +10 stamina | | 3 amber bark (autumn), 40 gold |
| Toadstone Amulet | 75% less poison, +5 health | | toadstone, 2 spider silk, 30 gold |
| Heartwood Amulet | +20 health, slow healing | -1 Mobility | 3 heartwood, 4 root fiber, 30 gold |
| Dusk Amulet | 35% less harm from corrupted monsters, +2 Offense | -10 health | the Duskwarden's heart, moonstone, 80 gold |
| From the peoples of the forest and their giants | eighteen more: `tools/trophy_builder.gd` | | their materials (docs/factions.md) |

No jewel is best everywhere: it follows the hunt he prepares for. **Gems** (garnet, moonstone, toadstone): one rock in twenty broken with a pickaxe has one
(`Harvestable.GEM_CHANCE`), buried chests, and Hob, who digs them for Isolde and sells some. **A new boss should leave something for her.** Data once from
`tools/quarter_data_builder.gd`, pictures `tools/make_quarter_art.py`.
