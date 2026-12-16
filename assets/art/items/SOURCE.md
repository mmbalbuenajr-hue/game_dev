# Item icons

16x16 starter icons drawn in code by `tools/make_item_icons.py` (shapes + automatic 1px outline),
in the shared forest palette (wood, metal, materials) and the peasant's own colours (hood, tunic,
trousers, boots) so the clothing icons match what he wears. Placeholders until proper item art.

- Drawn: axe, pickaxe, wooden_club, wooden_buckler (+ smaller `wooden_buckler_held` for the hand),
  hand_wraps, peasant_hood, linen_tunic, patched_trousers, worn_boots, logs.
- Cut from the forest props: sticks (branch.png), stones (stones.png, left part), mushrooms.

Item data: `data/items/<id>.tres` (ItemData). Held items are drawn at `grip` on the hand joint.

## Monster drops and armour sets (PixelLab)
22 icons made with PixelLab `create_1_direction_object` (16x16, tag `monster_drops_armor_icons`,
the forest palette and the existing icons as the style reference; one review `81816c2d`, candidates
picked: 0, 2, 4, 6, 8, 10, 12, 14, 17, 18, 20, 22, 24, 27, 28, 30, 32, 34, 36, 38, 41, 42).
- Materials: slime_gel, slime_core, wolf_pelt, wolf_fang, living_bark, root_fiber, heartwood.
- Slimeguard: gel_hood, gel_jerkin, gel_gloves, gel_greaves, gel_boots.
- Wolfpelt: wolfpelt_hood, wolfpelt_vest, fang_gauntlets, wolfpelt_leggings, wolfpelt_boots.
- Rootwarden: bark_helm, barkplate, rootbound_gauntlets, bark_greaves, rootbound_boots.
Object ids are in `tools/pixellab_objects.json`.
