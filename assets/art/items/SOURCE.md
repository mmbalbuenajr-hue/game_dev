# Item icons

16x16 starter icons drawn in code by `tools/make_item_icons.py` (shapes + automatic 1px outline),
in the shared forest palette (wood, metal, materials) and the peasant's own colours (hood, tunic,
trousers, boots) so the clothing icons match what he wears. Placeholders until proper item art.

- Drawn: axe, pickaxe, wooden_club, wooden_buckler (+ smaller `wooden_buckler_held` for the hand),
  peasant_hood, linen_tunic, patched_trousers, and the gathered materials logs, stones, sticks,
  mushrooms, plant_fiber (16x16; they used to be crops of the forest props, which looked like
  rocks and branches still standing when dropped).

Item data: `data/items/<id>.tres` (ItemData). Held items are drawn at `grip` on the hand joint.

## Monster drops and armour sets (PixelLab)
22 icons made with PixelLab `create_1_direction_object` (16x16, tag `monster_drops_armor_icons`,
the forest palette and the existing icons as the style reference; one review `81816c2d`, candidates
picked: 0, 2, 4, 6, 8, 10, 12, 14, 17, 18, 20, 22, 24, 27, 28, 30, 32, 34, 36, 38, 41, 42).
- Materials: slime_gel, slime_core, wolf_pelt, wolf_fang, living_bark, root_fiber, heartwood.
- Headgear kept from that review: gel_hood, wolfpelt_hood, bark_helm.
Armor and leggings (each piece shows the combined outfit: vest + gauntlets, leggings + boots) were
redone when the sets went to three slots: review `2ef50fde` (tag `combined_armor_icons`, candidates
6, 19, 20, 9, 4, 22) → gel_armor, wolfpelt_armor, barkplate, gel_leggings, wolfpelt_leggings,
bark_greaves.
Object ids are in `tools/pixellab_objects.json`.
