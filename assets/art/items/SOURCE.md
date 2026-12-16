# Item icons

16x16 starter icons drawn in code by `tools/make_item_icons.py` (shapes + automatic 1px outline),
in the shared forest palette (wood, metal, materials) and the peasant's own colours (hood, tunic,
trousers, boots) so the clothing icons match what he wears. Placeholders until proper item art.

- Drawn: axe, pickaxe, wooden_club, wooden_buckler (+ smaller `wooden_buckler_held` for the hand),
  hand_wraps, peasant_hood, linen_tunic, patched_trousers, worn_boots, logs.
- Cut from the forest props: sticks (branch.png), stones (stones.png, left part), mushrooms.

Item data: `data/items/<id>.tres` (ItemData). Held items are drawn at `grip` on the hand joint.
