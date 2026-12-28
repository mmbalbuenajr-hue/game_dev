extends SceneTree
## Makes the house's things (docs/home.md): for each a Furnishing (data/home/), a bag item (data/items/home_*)
## and a workbench recipe (data/recipes/home_*). Once: existing files are kept (designer edits).
## godot --headless --path . --script res://tools/home_data_builder.gd

const F := Furnishing.Layer
## id: [name, tab at the workbench, layer, size, pics (each a way to turn it), {materials}, what it is, {the rest}]
const THINGS := {
	"wall": ["Log Wall", "House", F.WALL, Vector2i(1, 1), ["wall_face_0"], {"logs": 2}, "Close a room in and the rain stays out.", {"wall": &"wall", "many": 2}],
	"window": ["Shuttered Window", "House", F.WALL, Vector2i(1, 1), ["wall_face_0"], {"logs": 2, "sticks": 2}, "Horn panes in an iron lattice.", {"wall": &"window"}],
	"door": ["Plank Door", "House", F.WALL, Vector2i(1, 1), ["wall_face_0"], {"logs": 3, "stones": 1}, "Opens for you. Two side by side make a wide one.", {"wall": &"door"}],
	"stone_wall": ["Stone Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"stones": 3}, "Cold, heavy, and it will outlive you.", {"wall": &"wall", "look": &"stone", "many": 2}],
	"stone_window": ["Stone Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"stones": 3, "sticks": 2}, "For a stone wall.", {"wall": &"window", "look": &"stone"}],
	"stone_door": ["Stone Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "stones": 3}, "For a stone wall. Two side by side make a wide one.", {"wall": &"door", "look": &"stone"}],
	"daub_wall": ["Plastered Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 1, "plant_fiber": 1, "stones": 1}, "Lime and clay on wattle, between good oak posts.", {"wall": &"wall", "look": &"daub", "many": 2}],
	"daub_window": ["Plastered Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 1, "plant_fiber": 1, "stones": 1, "sticks": 2}, "For a plastered wall.", {"wall": &"window", "look": &"daub"}],
	"daub_door": ["Plastered Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "stones": 3}, "For a plastered wall. Two side by side make a wide one.", {"wall": &"door", "look": &"daub"}],
	"plank_floor": ["Plank Floor", "House", F.FLOOR, Vector2i(1, 1), ["floor_plank"], {"logs": 1}, "Good dry boards. A shovel lifts them.", {"many": 4}],
	"bridge_deck": ["Bridge Deck", "River", F.FLOOR, Vector2i(1, 1), [], {"logs": 2}, "Lay it over water from the bank on. Good for a jetty too. An axe or shovel lifts it.", {"use": &"bridge", "many": 2}],
	"stone_floor": ["Flagstone Floor", "House", F.FLOOR, Vector2i(1, 1), ["floor_stone"], {"stones": 1}, "For kitchens and hearths.", {"many": 2}],

	"double_bed": ["Oak Bed", "Furniture", F.THING, Vector2i(3, 3), ["double_bed"], {"logs": 6, "plant_fiber": 8}, "Sleep here at night and it is morning.", {"use": &"sleep", "places": [Vector2(12, 14), Vector2(29, 14)], "blanket": 21}],
	"single_bed": ["Fur Bed", "Furniture", F.THING, Vector2i(2, 3), ["single_bed"], {"logs": 4, "plant_fiber": 4, "wolf_pelt": 1}, "Narrow, but the fur is warm. Sleep the night away.", {"use": &"sleep", "places": [Vector2(14, 12)], "blanket": 17}],
	"straw_bed": ["Straw Bedroll", "Furniture", F.THING, Vector2i(2, 1), ["straw_bed", "straw_bed:flip"], {"plant_fiber": 6}, "Better than the ground.", {"solid": false}],
	"table": ["Oak Table", "Furniture", F.THING, Vector2i(4, 2), ["table_laid", "table"], {"logs": 5, "sticks": 2}, "Seats six. Right click clears it.", {"flame": &"candle", "fuel": 2, "thrift": 6.0, "light": 40.0}],
	"round_table": ["Small Table", "Furniture", F.THING, Vector2i(2, 1), ["round_table", "round_table:flip"], {"logs": 2, "sticks": 1}, "A mug and a candle on it.", {"flame": &"candle", "fuel": 2, "thrift": 6.0, "light": 34.0}],
	"chair": ["Oak Chair", "Furniture", F.THING, Vector2i(1, 1), ["chair_front", "chair_side", "chair_back", "chair_side:flip"], {"logs": 1, "sticks": 2}, "Right click turns it.", {"use": &"sit", "places": [Vector2(0, 0)], "seat": 2}],
	"bench": ["Long Bench", "Furniture", F.THING, Vector2i(4, 1), ["bench"], {"logs": 2, "sticks": 2}, "Room for friends.", {"use": &"sit", "places": [Vector2(-15, 0), Vector2(0, 0), Vector2(15, 0)], "seat": 1}],
	"stool": ["Milking Stool", "Furniture", F.THING, Vector2i(1, 1), ["stool"], {"logs": 1, "sticks": 1}, "Three legs never wobble.", {"use": &"sit", "places": [Vector2(0, 0)], "seat": 1}],
	"nightstand": ["Bedside Table", "Furniture", F.THING, Vector2i(1, 1), ["nightstand"], {"logs": 2}, "With a candle to put out last.", {"flame": &"candle", "fuel": 2, "thrift": 6.0, "light": 40.0}],
	"desk": ["Writing Desk", "Furniture", F.THING, Vector2i(3, 1), ["desk", "desk:flip"], {"logs": 3, "sticks": 2}, "Parchment, quill and candle.", {"flame": &"candle", "fuel": 2, "thrift": 6.0, "light": 42.0}],
	"spinning_wheel": ["Spinning Wheel", "Furniture", F.THING, Vector2i(2, 1), ["spinning_wheel", "spinning_wheel:flip"], {"logs": 2, "sticks": 4, "plant_fiber": 2}, "For long evenings.", {}],
	"rug_big": ["Great Rug", "Furniture", F.RUG, Vector2i(6, 4), ["rug_big"], {"plant_fiber": 12}, "Green wool with a gold border.", {}],
	"rug_small": ["Small Rug", "Furniture", F.RUG, Vector2i(3, 2), ["rug_small"], {"plant_fiber": 5}, "For cold mornings.", {}],
	"bear_rug": ["Bear Hide", "Furniture", F.RUG, Vector2i(4, 4), ["bear_rug"], {"wolf_pelt": 4}, "It lost.", {}],

	"kitchen": ["Kitchen", "Kitchen", F.THING, Vector2i(6, 1), ["kitchen"], {"stones": 24, "logs": 8, "sticks": 4}, "Table, pot, oven and spit: cook anything here. Burns charcoal or logs.", {"use": &"cook", "flame": &"hearth", "fuel": 6, "light": 120.0, "fire": true}],
	"counter": ["Kitchen Counter", "Kitchen", F.THING, Vector2i(4, 1), ["counter", "counter:flip"], {"logs": 4, "stones": 2}, "Cut, crush and fillet here: food made ready.", {"use": &"prepare"}],
	"cauldron": ["Iron Cauldron", "Kitchen", F.THING, Vector2i(2, 1), ["cauldron"], {"stones": 6}, "Black with old soup.", {}],
	"wash_stand": ["Wash Stand", "Kitchen", F.THING, Vector2i(2, 1), ["wash_stand"], {"logs": 1, "stones": 1}, "Bowl and jug.", {}],
	"wash_tub": ["Wash Tub", "Kitchen", F.THING, Vector2i(2, 1), ["wash_tub"], {"logs": 3}, "Saturday's.", {}],
	"churn": ["Butter Churn", "Kitchen", F.THING, Vector2i(1, 1), ["churn"], {"logs": 1, "sticks": 1}, "Honest work.", {}],
	"keg": ["Ale Keg", "Kitchen", F.THING, Vector2i(2, 1), ["keg", "keg:flip"], {"logs": 3, "sticks": 1}, "Tapped and ready.", {}],
	"basket": ["Harvest Basket", "Kitchen", F.THING, Vector2i(2, 1), ["basket"], {"plant_fiber": 3}, "Apples and turnips.", {}],
	"veg_crate": ["Vegetable Crate", "Kitchen", F.THING, Vector2i(2, 1), ["veg_crate"], {"logs": 1, "sticks": 1}, "Cabbages and carrots.", {}],
	"grain_sacks": ["Grain Sacks", "Kitchen", F.THING, Vector2i(2, 1), ["grain_sacks"], {"plant_fiber": 4}, "Two sacks of barley.", {}],
	"broom": ["Straw Broom", "Kitchen", F.THING, Vector2i(1, 1), ["broom", "broom:flip"], {"sticks": 1, "plant_fiber": 1}, "It doesn't sweep by itself.", {"solid": false}],

	"chest": ["Iron-bound Chest", "Storage", F.THING, Vector2i(2, 1), ["chest"], {"logs": 4, "stones": 3}, "Holds 20 things.", {"slots": 20, "open": "chest_open"}],
	"crate": ["Storage Crate", "Storage", F.THING, Vector2i(1, 1), ["crate", "crate_plain"], {"logs": 3}, "Full of who knows what.", {}],
	"barrel": ["Oak Barrel", "Storage", F.THING, Vector2i(1, 1), ["barrel"], {"logs": 2, "stones": 1}, "Salted something.", {}],
	"wardrobe": ["Wardrobe", "Storage", F.THING, Vector2i(3, 1), ["wardrobe"], {"logs": 6, "stones": 1}, "Holds 20 things.", {"slots": 20}],
	"dresser": ["Pewter Dresser", "Storage", F.THING, Vector2i(3, 1), ["dresser"], {"logs": 5, "stones": 1}, "Shows the plates, cups and jugs you put in it.", {"slots": 8, "shelf": &"ware", "shelf_at": [4, 8.5, 4, 10, 22]}],
	"bookshelf": ["Shelf of Books", "Storage", F.THING, Vector2i(3, 1), ["bookshelf"], {"logs": 5, "plant_fiber": 2}, "Shows the books you put on it.", {"slots": 12, "shelf": &"book", "shelf_at": [3, 9.0, 4, 8, 22, 35]}],

	"hearth": ["Stone Hearth", "Fire and light", F.THING, Vector2i(4, 1), ["hearth"], {"stones": 14, "logs": 4}, "Burns charcoal or logs. Rest by it to refill your potions.", {"flame": &"hearth", "fuel": 6, "light": 120.0, "fire": true, "rest": true}],
	"wall_torch": ["Wall Torch", "Fire and light", F.HUNG, Vector2i(1, 1), ["wall_torch", "wall_torch:flip"], {"sticks": 1, "plant_fiber": 1, "stones": 1}, "For any wall. Burns charcoal or logs; rain beats it low outdoors.", {"flame": &"torch", "fuel": 2, "thrift": 4.0, "light": 78.0, "fire": true}],
	"candle_stand": ["Candle Stand", "Fire and light", F.THING, Vector2i(1, 1), ["candle_stand"], {"stones": 3}, "Wrought iron, three candles. Give it charcoal or a log.", {"flame": &"candle", "fuel": 2, "thrift": 6.0, "light": 62.0}],
	"books": ["Books and Candle", "Fire and light", F.THING, Vector2i(1, 1), ["books"], {"logs": 1, "plant_fiber": 1}, "Read by it, not into it.", {"flame": &"candle", "fuel": 2, "thrift": 6.0, "light": 36.0}],

	"wall_shelf": ["Shelf of Jars", "On the wall", F.HUNG, Vector2i(2, 1), ["wall_shelf", "wall_shelf:flip"], {"logs": 1, "stones": 1}, "Salves and spices.", {}],
	"cloth_shelf": ["Wash Shelf", "On the wall", F.HUNG, Vector2i(2, 1), ["cloth_shelf", "cloth_shelf:flip"], {"logs": 1, "plant_fiber": 1}, "Bowl, jug and linen.", {}],
	"herbs": ["Drying Herbs", "On the wall", F.HUNG, Vector2i(2, 1), ["herbs"], {"sticks": 1, "marshwort": 1}, "They smell of the marsh.", {}],
	"sausages": ["Meat Rack", "On the wall", F.HUNG, Vector2i(2, 1), ["sausages"], {"sticks": 3}, "Sausages and garlic.", {}],
	"antlers": ["Stag Antlers", "On the wall", F.HUNG, Vector2i(2, 1), ["antlers"], {"logs": 1, "wolf_fang": 1}, "He was old, and you were quick.", {}],
	"shield_plaque": ["Shield and Swords", "On the wall", F.HUNG, Vector2i(2, 1), ["shield_plaque"], {"logs": 1, "stones": 4}, "Your grandfather's, you say.", {}],
	"banner": ["Stag Banner", "On the wall", F.HUNG, Vector2i(2, 1), ["banner"], {"plant_fiber": 5, "sticks": 1}, "The colours of the house.", {}],

	"armour_stand": ["Armour Stand", "Hall and yard", F.THING, Vector2i(2, 1), ["armour_stand"], {"logs": 1, "stones": 5}, "Mail and kettle helm.", {}],
	"weapon_rack": ["Weapon Rack", "Hall and yard", F.THING, Vector2i(2, 1), ["weapon_rack"], {"logs": 2, "stones": 4}, "Spears, axe and sword.", {}],
	"sword_barrel": ["Barrel of Blades", "Hall and yard", F.THING, Vector2i(1, 1), ["sword_barrel"], {"logs": 2, "stones": 3}, "Mind your fingers.", {}],
	"anvil": ["Anvil", "Hall and yard", F.THING, Vector2i(2, 1), ["anvil", "anvil:flip"], {"stones": 10, "logs": 1}, "It waits for a smith.", {}],
	"log_stack": ["Stacked Logs", "Hall and yard", F.THING, Vector2i(2, 1), ["log_stack"], {"logs": 6}, "Split and dry.", {}],
	"bucket": ["Water Bucket", "Hall and yard", F.THING, Vector2i(1, 1), ["bucket"], {"logs": 1}, "Full to the brim.", {}],
	"potted_herb": ["Potted Herb", "Hall and yard", F.THING, Vector2i(1, 1), ["potted_herb"], {"stones": 1, "marshwort": 1}, "Something green.", {}],

	"forge": ["Smith's Forge", "Trades", F.THING, Vector2i(4, 1), ["forge"], {"stones": 24, "logs": 4, "leather": 1}, "Bellows, coals and a hood of iron. A smith needs one.", {"flame": &"hearth", "fuel": 6, "light": 105.0, "fire": true}],
	"ore_seam": ["Iron Seam", "Trades", F.THING, Vector2i(3, 2), ["ore_seam"], {"stones": 30, "iron_ore": 12}, "A rock with iron all through it. A miner never sees the end of it.", {}],
	"chopping_block": ["Chopping Block", "Trades", F.THING, Vector2i(2, 1), ["chopping_block"], {"logs": 2, "stones": 2}, "For the lumberjack. Mind the axe.", {}],
	"alchemy_table": ["Alchemy Table", "Trades", F.THING, Vector2i(4, 1), ["alchemy_table", "alchemy_table:flip"], {"logs": 5, "stones": 4, "marshwort": 3}, "Still, mortar and little bottles.", {}],
	"shop_counter": ["Shop Counter", "Trades", F.THING, Vector2i(4, 1), ["shop_counter", "shop_counter:flip"], {"logs": 5, "plant_fiber": 4}, "Goods to look at, not to touch.", {}],
	"market_stall": ["Market Stall", "Trades", F.THING, Vector2i(4, 1), ["market_stall"], {"logs": 6, "plant_fiber": 8}, "A striped awning keeps the sun off the cabbages.", {}],
	"grain_bin": ["Granary Bin", "Trades", F.THING, Vector2i(3, 1), ["grain_bin"], {"logs": 8, "stones": 2}, "The whole town's food and seeds. Holds 40 things.", {"slots": 40, "use": &"granary"}],
	"conquest_table": ["Crown & Conquest Table", "Furniture", F.THING, Vector2i(4, 2), ["conquest_table"], {"logs": 6, "sticks": 4, "iron_ingot": 1}, "A board of hexagons and two stools. Somebody will sit down.", {"use": &"conquest", "places": [Vector2(-26, 0), Vector2(26, 0)], "seat": 2}],
	"stock_rack": ["Stockpile", "Trades", F.THING, Vector2i(4, 1), ["stock_rack"], {"logs": 8, "stones": 6}, "The whole town's timber, stone, ore and fuel. Holds 40 things.", {"slots": 40, "use": &"stockpile"}],
	"fuel_bin": ["Charcoal Bin", "Trades", F.THING, Vector2i(2, 1), ["fuel_bin"], {"logs": 3, "stones": 1}, "Full of fire that hasn't happened yet.", {}],
	"fish_rack": ["Fish Rack", "Trades", F.THING, Vector2i(3, 1), ["fish_rack"], {"logs": 2, "sticks": 4}, "The smell keeps thieves away.", {}],
	"hide_rack": ["Tanner's Frame", "Trades", F.THING, Vector2i(2, 1), ["hide_rack"], {"logs": 1, "sticks": 4, "wolf_pelt": 1}, "A hide, stretched to dry.", {}],
	"carpenters_bench": ["Carpenter's Bench", "Trades", F.THING, Vector2i(4, 1), ["carpenters_bench", "carpenters_bench:flip"], {"logs": 6, "iron_ingot": 1}, "Plane, saw, mallet, and shavings on the floor.", {}],
	"loom": ["Weaver's Loom", "Trades", F.THING, Vector2i(3, 1), ["loom"], {"logs": 5, "sticks": 4, "wool": 3}, "Over, under, over, under, and by evening it is cloth.", {}],
	"cutting_table": ["Cutting Table", "Trades", F.THING, Vector2i(3, 1), ["cutting_table", "cutting_table:flip"], {"logs": 3, "wool": 2, "iron_ingot": 1}, "Bolts of cloth and a very sharp pair of shears.", {}],
	"jewellers_bench": ["Jeweler's Bench", "Trades", F.THING, Vector2i(3, 1), ["jewellers_bench", "jewellers_bench:flip"], {"logs": 4, "iron_ingot": 2, "plant_fiber": 2}, "Small tools, small stones, and a very good candle.", {}],
	"training_dummy": ["Training Dummy", "Hall and yard", F.THING, Vector2i(1, 1), ["training_dummy"], {"logs": 1, "sticks": 2, "hay": 3}, "It never hits back. It never gives up either.", {}],
	"trade_sign": ["Trade Sign", "Trades", F.HUNG, Vector2i(1, 1), ["sign_tavern", "sign_smith", "sign_trade", "sign_farm", "sign_fish", "sign_wood", "sign_mine", "sign_hunt", "sign_alch", "sign_lamp", "sign_grain", "sign_stock", "sign_herd", "sign_carp", "sign_guard", "sign_tailor", "sign_horse", "sign_jewel", "sign_bard"], {"logs": 1, "sticks": 1}, "Says what goes on inside. Right click for another trade.", {}],
	"fence": ["Rail Fence", "Farmyard", F.THING, Vector2i(1, 1), ["fence"], {"sticks": 2}, "Rails from post to post. Keeps beasts in and joins by itself.", {"use": &"fence", "many": 4}],
	"scarecrow": ["Scarecrow", "Farmyard", F.THING, Vector2i(1, 1), ["scarecrow"], {"sticks": 3, "plant_fiber": 6, "hay": 1}, "Somebody's old tunic. The crows keep well away from it.", {"use": &"scarecrow"}],
	"field_wall": ["Dry-stone Wall", "Farmyard", F.THING, Vector2i(1, 1), ["field_wall"], {"stones": 2}, "Stones out of the field, one on two and two on one. No mortar. Joins by itself.", {"use": &"fence", "many": 2}],
	"wattle": ["Wattle Fence", "Farmyard", F.THING, Vector2i(1, 1), ["wattle"], {"sticks": 2}, "Hazel rods woven round stakes. Keeps the hens off the cabbages. Joins by itself.", {"use": &"fence", "many": 2}],
	"broken_wall": ["Fallen Wall", "Farmyard", F.THING, Vector2i(2, 1), ["broken_wall", "broken_wall:flip"], {"stones": 3}, "It came down in the frost. Somebody will see to it.", {}],
	"field_stones": ["Heap of Field Stones", "Farmyard", F.THING, Vector2i(2, 1), ["field_stones", "field_stones:flip"], {"stones": 4}, "Every spring the plough finds more.", {}],
	"field_barn": ["Field Barn", "Farmyard", F.THING, Vector2i(6, 2), ["field_barn", "field_barn:flip"], {"logs": 20, "hay": 10, "stones": 4}, "Open at the front, dry inside, and it smells of summer.", {}],
	"hayrick": ["Hayrick", "Farmyard", F.THING, Vector2i(3, 2), ["hayrick", "hayrick:flip"], {"hay": 12, "stones": 6, "logs": 1}, "Hay for the whole winter, under a thatch of its own.", {}],
	"stook": ["Stook of Sheaves", "Farmyard", F.THING, Vector2i(1, 1), ["stook", "stook:flip"], {"barley": 4}, "Sheaves leaning on each other till they are dry.", {}],
	"farm_cart": ["Farm Cart", "Farmyard", F.THING, Vector2i(3, 1), ["farm_cart", "farm_cart:flip"], {"logs": 6, "sticks": 4, "iron_ingot": 1}, "Two wheels and a will of its own.", {}],
	"farm_cart_full": ["Harvest Cart", "Farmyard", F.THING, Vector2i(3, 1), ["farm_cart_full", "farm_cart_full:flip"], {"logs": 6, "sticks": 4, "iron_ingot": 1, "barley": 6}, "The last load of the day.", {}],
	"plough": ["Plough", "Farmyard", F.THING, Vector2i(2, 1), ["plough", "plough:flip"], {"logs": 3, "iron_ingot": 1}, "One man to push, one ox to pull, and both complain.", {}],
	"harrow": ["Harrow", "Farmyard", F.THING, Vector2i(2, 1), ["harrow", "harrow:flip"], {"sticks": 6, "iron_ingot": 1}, "Teeth of iron, to break the clods over the seed.", {}],
	"dung_heap": ["Dung Heap", "Farmyard", F.THING, Vector2i(2, 1), ["dung_heap", "dung_heap:flip"], {"hay": 4}, "The farmer calls it gold. Nobody else does.", {}],
	"wheelbarrow": ["Wheelbarrow", "Farmyard", F.THING, Vector2i(2, 1), ["wheelbarrow", "wheelbarrow:flip"], {"logs": 2, "sticks": 2}, "Full of turnips.", {}],
	"beehives": ["Straw Beehives", "Farmyard", F.THING, Vector2i(2, 1), ["beehives", "beehives:flip"], {"hay": 6, "logs": 2}, "Three skeps on a plank. They hum when it is warm.", {}],
	"basket_cabbage": ["Basket of Cabbages", "Farmyard", F.THING, Vector2i(1, 1), ["basket_cabbage"], {"sticks": 3, "cabbage": 2}, "Straight from the garden.", {}],
	"basket_roots": ["Basket of Roots", "Farmyard", F.THING, Vector2i(1, 1), ["basket_roots"], {"sticks": 3, "carrot": 2}, "Carrots and leeks, with the soil still on.", {}],
	"pumpkin_pile": ["Heap of Pumpkins", "Farmyard", F.THING, Vector2i(2, 1), ["pumpkin_pile", "pumpkin_pile:flip"], {"plant_fiber": 6}, "Fat, orange and very proud of it.", {}],
	"apple_tree": ["Apple Tree", "Farmyard", F.THING, Vector2i(1, 1), ["apple_tree", "apple_tree:flip"], {"logs": 4, "plant_fiber": 8}, "In flower in spring, red with apples in autumn, bare in winter.", {}],
	"lantern_post": ["Hanging Lantern", "Fire and light", F.THING, Vector2i(1, 1), ["lantern_post", "lantern_post:flip"], {"logs": 3, "iron_ingot": 1}, "It swings on its chain when the wind gets up. Burns charcoal or logs.", {"use": &"lantern", "fuel": 2, "thrift": 4.0, "light": 88.0}],
	"pen_gate": ["Pen Gate", "Farmyard", F.THING, Vector2i(1, 1), ["pen_gate"], {"logs": 1, "sticks": 1}, "Opens for people. The beasts never learned how.", {"use": &"pen_gate", "solid": false}],
	"chicken_coop": ["Chicken Coop", "Farmyard", F.THING, Vector2i(3, 2), ["chicken_coop"], {"logs": 6, "sticks": 6, "plant_fiber": 6}, "Room for ten hens. On legs, for the fox's sake.", {"use": &"animals"}],
	"cattle_barn": ["Cattle Barn", "Farmyard", F.THING, Vector2i(6, 2), ["cattle_barn"], {"logs": 24, "stones": 10, "plant_fiber": 14}, "Room for four head of cattle, hay above.", {"use": &"animals"}],
	"sheep_fold": ["Sheep Fold", "Farmyard", F.THING, Vector2i(4, 2), ["sheep_fold"], {"logs": 12, "sticks": 10, "plant_fiber": 10}, "Thatch and wattle. Room for six sheep.", {"use": &"animals"}],
	"pigsty": ["Pigsty", "Farmyard", F.THING, Vector2i(4, 2), ["pigsty"], {"logs": 8, "stones": 16, "plant_fiber": 8}, "Stone, because they lean on things. Room for five.", {"use": &"animals"}],
	"goat_shed": ["Goat Shed", "Farmyard", F.THING, Vector2i(3, 2), ["goat_shed"], {"logs": 10, "sticks": 8, "plant_fiber": 8}, "Room for five goats, if they agree.", {"use": &"animals"}],
	"hay_rack": ["Hay Rack", "Farmyard", F.THING, Vector2i(2, 1), ["hay_rack"], {"logs": 2, "sticks": 4}, "For a pen: fill it for all that live there.", {"use": &"feed", "open": "hay_rack_full"}],
	"ochre_wall": ["Ochre Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 1, "plant_fiber": 2}, "Clay and straw, with yellow earth stirred into the lime.", {"wall": &"wall", "look": &"ochre", "many": 2}],
	"ochre_window": ["Ochre Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 1, "plant_fiber": 2, "sticks": 2}, "For an ochre wall.", {"wall": &"window", "look": &"ochre"}],
	"ochre_door": ["Ochre Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 3, "stones": 1}, "For an ochre wall. Two side by side make a wide one.", {"wall": &"door", "look": &"ochre"}],
	"white_wall": ["Limewashed Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"stones": 3, "plant_fiber": 1}, "Field stone under white lime. It keeps the damp out, mostly.", {"wall": &"wall", "look": &"white", "many": 2}],
	"white_window": ["Limewashed Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"stones": 3, "sticks": 2}, "For a limewashed wall.", {"wall": &"window", "look": &"white"}],
	"white_door": ["Limewashed Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "stones": 3}, "For a limewashed wall. Two side by side make a wide one.", {"wall": &"door", "look": &"white"}],
	"board_wall": ["Boarded Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2}, "Split boards, silver from the weather.", {"wall": &"wall", "look": &"board", "many": 2}],
	"board_window": ["Boarded Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "sticks": 1}, "For a boarded wall.", {"wall": &"window", "look": &"board"}],
	"board_door": ["Boarded Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 3}, "For a boarded wall. Two side by side make a wide one.", {"wall": &"door", "look": &"board"}],
	"raised_wall": ["Raised Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "stones": 2}, "Boards on stone mushrooms. No mouse has ever climbed one.", {"wall": &"wall", "look": &"raised", "many": 2}],
	"raised_window": ["Raised Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "stones": 2, "sticks": 1}, "For a store on stones.", {"wall": &"window", "look": &"raised"}],
	"raised_door": ["Raised Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 3, "stones": 2}, "For a store on stones. Two side by side make a wide one.", {"wall": &"door", "look": &"raised"}],
	"ashlar_wall": ["Ashlar Wall", "House", F.WALL, Vector2i(1, 1), ["wall"], {"stones": 5}, "Squared blocks. A tower's wall, or a rich man's.", {"wall": &"wall", "look": &"ashlar", "many": 2}],
	"ashlar_window": ["Ashlar Window", "House", F.WALL, Vector2i(1, 1), ["wall"], {"stones": 5, "iron_ingot": 1}, "For an ashlar wall.", {"wall": &"window", "look": &"ashlar"}],
	"ashlar_door": ["Ashlar Doorway", "House", F.WALL, Vector2i(1, 1), ["wall"], {"logs": 2, "stones": 5, "iron_ingot": 1}, "For an ashlar wall. Two side by side make a wide one.", {"wall": &"door", "look": &"ashlar"}],
	"grindstone": ["Grindstone", "Trades", F.THING, Vector2i(2, 1), ["grindstone", "grindstone:flip"], {"stones": 8, "logs": 3, "iron_ingot": 1}, "Hold a blade to it and it bites harder for a while.", {"use": &"whet"}],
	"quench_trough": ["Quenching Trough", "Trades", F.THING, Vector2i(2, 1), ["quench_trough", "quench_trough:flip"], {"logs": 5}, "Black water. Hot iron screams in it.", {"use": &"drink"}],
	"iron_rack": ["Smith's Rack", "Trades", F.THING, Vector2i(2, 1), ["iron_rack", "iron_rack:flip"], {"logs": 2, "iron_ingot": 2}, "Bars, horseshoes and two good blades.", {"slots": 6}],
	"smith_stump": ["Tool Stump", "Trades", F.THING, Vector2i(2, 1), ["smith_stump", "smith_stump:flip"], {"logs": 2, "iron_ingot": 1}, "Hammers and tongs, each in its place.", {"slots": 4}],
	"ore_barrow": ["Ore Barrow", "Trades", F.THING, Vector2i(2, 1), ["ore_barrow", "ore_barrow:flip"], {"logs": 3, "sticks": 2, "iron_ore": 4}, "Heavier than it looks, and it looks heavy.", {"slots": 6}],
	"pick_rack": ["Miner's Rack", "Trades", F.THING, Vector2i(2, 1), ["pick_rack", "pick_rack:flip"], {"logs": 2, "iron_ingot": 1}, "Picks, shovels and a coil of rope.", {"slots": 4}],
	"pit_props": ["Pit Props", "Trades", F.THING, Vector2i(2, 1), ["pit_props", "pit_props:flip"], {"logs": 8}, "Squared oak. It holds a hill up.", {"slots": 6}],
	"sawhorse": ["Sawhorse", "Trades", F.THING, Vector2i(2, 1), ["sawhorse", "sawhorse:flip"], {"logs": 3, "iron_ingot": 1}, "Half a log, and the other half to go.", {"slots": 2}],
	"shaving_horse": ["Shaving Horse", "Trades", F.THING, Vector2i(2, 1), ["shaving_horse", "shaving_horse:flip"], {"logs": 3, "sticks": 1}, "Sit, pull, and the shavings fly.", {"use": &"sit", "places": [Vector2(0, 0)], "seat": 3}],
	"plank_stack": ["Stacked Planks", "Trades", F.THING, Vector2i(2, 1), ["plank_stack", "plank_stack:flip"], {"logs": 8}, "With sticks between, so they dry straight.", {"slots": 6}],
	"wheelwright": ["Unfinished Work", "Trades", F.THING, Vector2i(2, 1), ["wheelwright", "wheelwright:flip"], {"logs": 5, "sticks": 4}, "A chair, a wheel, and somebody waiting for both.", {"slots": 2}],
	"saw_log": ["Great Log and Saw", "Trades", F.THING, Vector2i(2, 1), ["saw_log", "saw_log:flip"], {"logs": 6, "iron_ingot": 1}, "It takes two, and they must like each other.", {"slots": 4}],
	"net_poles": ["Drying Net", "Trades", F.THING, Vector2i(2, 1), ["net_poles", "net_poles:flip"], {"sticks": 4, "plant_fiber": 8}, "Mended more often than it is wet.", {"solid": false}],
	"upturned_boat": ["Upturned Boat", "Trades", F.THING, Vector2i(3, 1), ["upturned_boat", "upturned_boat:flip"], {"logs": 8, "sticks": 2}, "Tarred in spring, floated in summer.", {"slots": 6}],
	"eel_baskets": ["Eel Baskets", "Trades", F.THING, Vector2i(2, 1), ["eel_baskets", "eel_baskets:flip"], {"sticks": 8}, "Easy to get in. That is the whole trick.", {"slots": 6}],
	"oar_barrel": ["Oars and Rods", "Trades", F.THING, Vector2i(1, 1), ["oar_barrel", "oar_barrel:flip"], {"logs": 3, "sticks": 4}, "Everything a fisherman leans on.", {"slots": 3}],
	"candle_rack": ["Candle Rack", "Trades", F.THING, Vector2i(2, 1), ["candle_rack", "candle_rack:flip"], {"sticks": 5, "animal_fat": 4}, "Dip, wait, dip again. Two dozen by evening.", {"slots": 6}],
	"tallow_kettle": ["Tallow Kettle", "Trades", F.THING, Vector2i(1, 1), ["tallow_kettle"], {"stones": 8, "iron_ingot": 1}, "Best kept downwind.", {"slots": 2}],
	"dye_tubs": ["Dye Tubs", "Trades", F.THING, Vector2i(3, 1), ["dye_tubs", "dye_tubs:flip"], {"logs": 6, "primrose": 2, "bilberries": 4}, "Woad, madder and weld. Her hands are never clean.", {"use": &"wash"}],
	"yarn_frame": ["Dyed Yarn", "Trades", F.THING, Vector2i(2, 1), ["yarn_frame", "yarn_frame:flip"], {"sticks": 3, "wool": 4}, "Red, blue, yellow, green, drip, drip, drip.", {"solid": false, "slots": 4}],
	"saddle_rail": ["Saddle Rail", "Trades", F.THING, Vector2i(2, 1), ["saddle_rail", "saddle_rail:flip"], {"logs": 2, "leather": 3}, "A saddle that has seen some roads.", {"slots": 4}],
	"manger": ["Manger", "Trades", F.THING, Vector2i(2, 1), ["manger", "manger:flip"], {"logs": 4, "hay": 4}, "Full, for once.", {"use": &"pick", "gives": {"hay": 2}}],
	"cheese_press": ["Cheese Press", "Trades", F.THING, Vector2i(2, 1), ["cheese_press"], {"logs": 4, "stones": 6}, "One stone, one wheel of cheese, much patience.", {"use": &"pick", "gives": {"cheese": 1}}],
	"milk_yoke": ["Yoke and Pails", "Trades", F.THING, Vector2i(2, 1), ["milk_yoke", "milk_yoke:flip"], {"logs": 2, "sticks": 2}, "Two full pails, and not a drop on the path.", {"use": &"pick", "gives": {"milk": 1}}],
	"wool_sacks": ["Wool Sacks", "Trades", F.THING, Vector2i(2, 1), ["wool_sacks", "wool_sacks:flip"], {"wool": 6, "plant_fiber": 4}, "A whole flock, less the sheep.", {"slots": 6}],
	"notice_board": ["Notice Board", "Hall and yard", F.THING, Vector2i(2, 1), ["notice_board"], {"logs": 3, "sticks": 2}, "What the town knows, and what it wants to know.", {"use": &"news"}],
	"town_bell": ["Watch Bell", "Hall and yard", F.THING, Vector2i(2, 1), ["town_bell"], {"logs": 4, "iron_ingot": 4}, "One stroke for trouble. Two for a lot of it.", {"use": &"ring"}],
	"archery_butt": ["Archery Butt", "Hall and yard", F.THING, Vector2i(2, 1), ["archery_butt", "archery_butt:flip"], {"hay": 8, "sticks": 4}, "Somebody can shoot. Somebody nearly can.", {"use": &"hit"}],
	"herb_beds": ["Raised Herb Beds", "Farmyard", F.THING, Vector2i(3, 1), ["herb_beds", "herb_beds:flip"], {"sticks": 10, "marshwort": 2}, "Lavender and marshwort. Pick a little every day.", {"use": &"pick", "gives": {"marshwort": 1}}],
	"rose_trellis": ["Rose Trellis", "Farmyard", F.THING, Vector2i(2, 1), ["rose_trellis", "rose_trellis:flip"], {"sticks": 6, "rosehips": 3}, "It smells of June, and it scratches.", {"use": &"pick", "gives": {"rosehips": 1}, "solid": false}],
	"small_hearth": ["Cottage Hearth", "Fire and light", F.THING, Vector2i(3, 1), ["small_hearth"], {"stones": 12, "logs": 2}, "Small, smoky, and the best place in the house.", {"flame": &"hearth", "fuel": 4, "light": 100.0, "fire": true, "rest": true}],
	"box_bed": ["Curtained Bed", "Furniture", F.THING, Vector2i(3, 2), ["box_bed"], {"logs": 10, "wool": 8}, "Pull the curtains and there is no draught, and no world.", {"use": &"sleep", "places": [Vector2(16, 26), Vector2(30, 26)], "blanket": 32}],
	"bunk_bed": ["Watchman's Bunk", "Furniture", F.THING, Vector2i(3, 1), ["bunk_bed"], {"logs": 6, "hay": 4}, "The upper one is warmer. The lower one is safer.", {"use": &"sleep", "places": [Vector2(10, 30)], "blanket": 34}],
	"high_chair": ["Carved Chair", "Furniture", F.THING, Vector2i(1, 1), ["high_chair"], {"logs": 4}, "For whoever has the last word.", {"use": &"sit", "places": [Vector2(0, 0)], "seat": 5}],
	"lectern": ["Lectern", "Furniture", F.THING, Vector2i(1, 1), ["lectern", "lectern:flip"], {"logs": 2, "sticks": 1, "plant_fiber": 1}, "An open book. It would be rude not to look.", {"use": &"read", "words": ["Boil marshwort till it sinks. Then wait.", "Never pick a mushroom that is prettier than you.", "The Duskwarden walks when the days are gone.", "Iron for wolves. Fire for roots. Running for the rest.", "He who writes with a candle at his sleeve writes once."]}],
	"strongbox": ["Strongbox", "Storage", F.THING, Vector2i(2, 1), ["strongbox"], {"logs": 3, "iron_ingot": 3}, "Holds 20 things. The lock is mostly for show.", {"slots": 20}],
	"ale_stand": ["Barrels on a Stand", "Kitchen", F.THING, Vector2i(3, 1), ["ale_stand", "ale_stand:flip"], {"logs": 9, "sticks": 2}, "Three kinds of ale, or one kind three times.", {"use": &"pick", "gives": {"ale": 1}}],
	"tavern_table": ["Tavern Table", "Hall and yard", F.THING, Vector2i(3, 1), ["tavern_table"], {"logs": 5, "sticks": 2}, "Out in the sun, with a bench before it.", {"use": &"sit", "places": [Vector2(-12, 3), Vector2(12, 3)], "seat": 5}],
	"handcart": ["Trader's Handcart", "Hall and yard", F.THING, Vector2i(3, 1), ["handcart", "handcart:flip"], {"logs": 5, "sticks": 4, "plant_fiber": 4}, "It has been to the coast and back.", {"slots": 8}],
	"cloth_bales": ["Bales of Cloth", "Trades", F.THING, Vector2i(2, 1), ["cloth_bales", "cloth_bales:flip"], {"wool": 4, "plant_fiber": 8}, "Roped for the road. One carpet, too.", {"slots": 6}],
	"great_scales": ["Great Scales", "Trades", F.THING, Vector2i(2, 1), ["great_scales"], {"logs": 2, "iron_ingot": 2}, "They don't lie. The weights might.", {}],
	"gem_cabinet": ["Cabinet of Stones", "Trades", F.THING, Vector2i(2, 1), ["gem_cabinet"], {"logs": 6, "garnet": 1}, "Forty small drawers, and every one of them rattles.", {"slots": 12}],
	"smoke_rack": ["Smoking Rack", "Trades", F.THING, Vector2i(2, 1), ["smoke_rack", "smoke_rack:flip"], {"sticks": 5, "logs": 1}, "Fish, ham, and patience.", {"slots": 6}],
	"skull_poles": ["Skull on Poles", "Hall and yard", F.THING, Vector2i(2, 1), ["skull_poles"], {"sticks": 2, "wolf_fang": 2}, "It says: a hunter lives here.", {"solid": false}],
	"bow_stand": ["Bow and Snares", "Hall and yard", F.THING, Vector2i(2, 1), ["bow_stand", "bow_stand:flip"], {"sticks": 6, "plant_fiber": 4}, "Quiet tools for a quiet trade.", {"slots": 4}],
	"dovecote": ["Dovecote", "Hall and yard", F.THING, Vector2i(1, 1), ["dovecote"], {"logs": 5, "sticks": 3}, "Eight doors, and every one is taken.", {}],
	"loft_stair": ["Loft Stairs", "House", F.THING, Vector2i(2, 1), ["loft_stair", "loft_stair:flip"], {"logs": 6, "sticks": 4}, "Put them in a house and it gets an upper floor. Room for 20 things up there.", {"use": &"loft", "slots": 20}],
	"hen_basket": ["Nesting Basket", "Farmyard", F.THING, Vector2i(1, 1), ["hen_basket"], {"plant_fiber": 4, "hay": 1}, "Look under the straw in the morning.", {"use": &"pick", "gives": {"egg": 1}}],
	"sword_shield": ["Crossed Swords", "On the wall", F.HUNG, Vector2i(2, 1), ["sword_shield"], {"logs": 1, "iron_ingot": 2}, "They were used once. Once was enough.", {}],
	"boar_head": ["Boar's Head", "On the wall", F.HUNG, Vector2i(1, 1), ["boar_head"], {"logs": 1, "boar_tusk": 2}, "He looks as surprised as he was.", {}],
	"bottle_shelf": ["Shelf of Bottles", "On the wall", F.HUNG, Vector2i(2, 1), ["bottle_shelf"], {"logs": 1, "marshwort": 1, "stones": 2}, "Do not taste them to find out.", {}],
	"wall_lute": ["Lute on a Peg", "On the wall", F.HUNG, Vector2i(2, 1), ["wall_lute"], {"logs": 2, "plant_fiber": 2}, "Touch a string. Everyone does.", {"use": &"strum"}],
	"tapestry": ["Stag Tapestry", "On the wall", F.HUNG, Vector2i(2, 1), ["tapestry"], {"wool": 6, "sticks": 1}, "A white hart on green. A winter's work.", {}],
	"harness": ["Harness on Pegs", "On the wall", F.HUNG, Vector2i(2, 1), ["harness"], {"leather": 2, "sticks": 1}, "Collar, bridle, and a smell of horse.", {}],
	"ore_shelf": ["Shelf of Ores", "On the wall", F.HUNG, Vector2i(2, 1), ["ore_shelf"], {"logs": 1, "iron_ore": 2, "stones": 1}, "Every one has a story. He will tell you.", {}],
	"smith_board": ["Board of Tools", "On the wall", F.HUNG, Vector2i(2, 1), ["smith_board"], {"logs": 1, "iron_ingot": 1}, "Hammers, tongs and files.", {}],
	"wall_net": ["Net and Dried Pike", "On the wall", F.HUNG, Vector2i(2, 1), ["wall_net"], {"plant_fiber": 5, "sticks": 1}, "The one that did not get away.", {}],
	"cheese_shelf": ["Cheese Shelf", "On the wall", F.HUNG, Vector2i(2, 1), ["cheese_shelf"], {"logs": 1, "cheese": 1}, "High up, because of the mice.", {}],
	"onions": ["Onions and a Pan", "On the wall", F.HUNG, Vector2i(2, 1), ["onions"], {"onion": 2, "iron_ingot": 1}, "Half of every good supper.", {}],
	"candle_shelf": ["Shelf of Candles", "On the wall", F.HUNG, Vector2i(2, 1), ["candle_shelf"], {"logs": 1, "animal_fat": 2}, "Long ones, short ones, and two horn lanterns.", {}],
	"shed_shingle": ["Shingled Shed Roof", "House", F.COVER, Vector2i(6, 3), ["shed_shingle", "shed_shingle:flip"], {"logs": 16, "sticks": 6}, "Four posts and a roof. Work under it in any weather.", {"solid": true}],
	"shed_thatch": ["Thatched Shed Roof", "House", F.COVER, Vector2i(6, 3), ["shed_thatch", "shed_thatch:flip"], {"logs": 10, "plant_fiber": 14}, "Straw on four posts. A fire under it stays dry.", {"solid": true}],
	"shed_stone": ["Stone Shed Roof", "House", F.COVER, Vector2i(6, 3), ["shed_stone", "shed_stone:flip"], {"logs": 12, "stones": 16}, "Split slabs on thick posts. Stand under the middle.", {"solid": true}],
	"awning_canvas": ["Patched Awning", "House", F.COVER, Vector2i(5, 2), ["awning_canvas", "awning_canvas:flip"], {"logs": 3, "plant_fiber": 8}, "Half an old sail, and what was left of a shirt.", {"solid": true}],
	"awning_red": ["Red Awning", "House", F.COVER, Vector2i(5, 2), ["awning_red"], {"logs": 3, "plant_fiber": 6, "wool": 2}, "Madder and cream. You can see it from the gate.", {"solid": true}],
	"awning_blue": ["Blue Awning", "House", F.COVER, Vector2i(5, 2), ["awning_blue"], {"logs": 3, "plant_fiber": 6, "wool": 2}, "Woad and cream, a little faded.", {"solid": true}],
	"woodshed": ["Wood Shed", "Hall and yard", F.THING, Vector2i(3, 1), ["woodshed", "woodshed:flip"], {"logs": 12, "stones": 2}, "A roof of old planks, and a winter's firewood under it.", {}],
	"lean_to": ["Lean-to", "Hall and yard", F.THING, Vector2i(3, 1), ["lean_to", "lean_to:flip"], {"logs": 10, "stones": 1}, "Barrels, sacks and a rope. Everything that has no other place.", {}],
	"canvas_pile": ["Goods under Canvas", "Hall and yard", F.THING, Vector2i(3, 1), ["canvas_pile", "canvas_pile:flip"], {"logs": 6, "plant_fiber": 4}, "Crates and sacks with an old sail over them.", {}],
	"rain_barrel": ["Rain Barrel", "Hall and yard", F.THING, Vector2i(1, 1), ["rain_barrel"], {"logs": 2, "stones": 1}, "It fills by itself, if you wait.", {}],
	"clothes_line": ["Clothes Line", "Hall and yard", F.THING, Vector2i(3, 1), ["clothes_line", "clothes_line:flip"], {"sticks": 2, "plant_fiber": 4}, "Two posts, a cord and the week's washing.", {"solid": false}],
	"cart_wheel": ["Old Cart Wheel", "Hall and yard", F.THING, Vector2i(1, 1), ["cart_wheel"], {"logs": 1, "stones": 1}, "The cart is gone. The wheel is still good.", {}],
	"yard_tools": ["Rake, Fork and Scythe", "Hall and yard", F.THING, Vector2i(1, 1), ["yard_tools", "yard_tools:flip"], {"sticks": 3, "stones": 2}, "Leaning where somebody left them.", {"solid": false}],
	"ladder": ["Ladder", "Hall and yard", F.THING, Vector2i(1, 1), ["ladder"], {"sticks": 4}, "For roofs, lofts and apples.", {"solid": false}],
	"crest": ["Painted Shield", "On the wall", F.HUNG, Vector2i(1, 1), ["crest"], {"logs": 1, "stones": 1}, "Yellow and blue. Nobody remembers whose it was.", {}],
	"tool_board": ["Rope and Horseshoes", "On the wall", F.HUNG, Vector2i(1, 1), ["tool_board"], {"logs": 1, "stones": 1, "plant_fiber": 1}, "On pegs, by the door.", {}],
	"feed_trough": ["Feed Trough", "Farmyard", F.THING, Vector2i(2, 1), ["feed_trough"], {"logs": 3}, "For a pen: grain for hens, anything for pigs.", {"use": &"feed", "open": "feed_trough_full"}],
	"water_trough": ["Water Trough", "Farmyard", F.THING, Vector2i(2, 1), ["water_trough"], {"logs": 3, "stones": 1}, "For a pen. Rain fills it, or your bucket.", {"use": &"water", "open": "water_trough_full"}],
}


## Books and tableware, for the shelves: id -> [name, kind of shelf, {materials}, what it is]
const SHELVED := {
	"book_red": ["Book of Beasts", &"book", {"plant_fiber": 3, "slime_gel": 1}, "What bites, and where to hit it."],
	"book_green": ["Herbal", &"book", {"plant_fiber": 3, "marshwort": 1}, "Leaves, roots and what they cure."],
	"book_blue": ["Book of Hours", &"book", {"plant_fiber": 3, "charcoal": 1}, "Prayers for every bell of the day."],
	"book_brown": ["Household Ledger", &"book", {"plant_fiber": 3, "sticks": 1}, "Mostly debts."],
	"great_tome": ["Great Tome", &"book", {"plant_fiber": 6, "wolf_pelt": 1}, "Too heavy to steal."],
	"scrolls": ["Scrolls", &"book", {"plant_fiber": 2}, "Maps and letters, rolled up."],
	"pewter_plate": ["Pewter Plate", &"ware", {"stones": 2}, "Dented by a hundred suppers."],
	"pewter_cup": ["Pewter Cup", &"ware", {"stones": 1}, "For ale."],
	"clay_jug": ["Clay Jug", &"ware", {"stones": 2}, "Holds more than it looks."],
	"wooden_bowl": ["Wooden Bowl", &"ware", {"logs": 1}, "Turned from one piece."],
}
## Food of the kitchen counter: id -> [name, {what it takes}, how many, health, stamina, what it is, place on the panel]
const FOOD := {
	"chopped_carrots": ["Chopped Carrots", {"carrot": 1}, 2, 4.0, 4.0, "Ready for the pot.", "1a"],
	"cut_mushrooms": ["Cut Mushrooms", {"mushrooms": 1}, 2, 0.0, 0.0, "Ready for the pot. Not raw!", "1b"],
	"crushed_nuts": ["Crushed Nuts", {"nuts": 2}, 1, 0.0, 12.0, "Good on anything.", "1c"],
	"fish_fillet": ["Fish Fillet", {"any_fish": 1}, 2, 0.0, 0.0, "Cleaned and boned, any fish.", "1d"],
	"herb_salad": ["Herb Salad", {"chopped_carrots": 1, "crushed_nuts": 1, "marshwort": 1}, 1, 25.0, 30.0, "Fresh from the marsh and the field.", "2a"],
	"fish_platter": ["Cured Fish Platter", {"fish_fillet": 2, "marshwort": 1}, 1, 45.0, 10.0, "Cured with marshwort, on pewter.", "2b"],
	"hunters_board": ["Hunter's Board", {"fish_fillet": 1, "chopped_carrots": 1, "crushed_nuts": 1}, 1, 30.0, 50.0, "Eat before a long hunt.", "2c"],
	"stew_makings": ["Stew Makings", {"chopped_carrots": 2, "cut_mushrooms": 2, "fish_fillet": 1}, 1, 0.0, 0.0, "All cut and in the pot. It wants a fire.", "2d"],
}


## What older pieces learned to do since: id -> {property: value}. (Written into their files once more; everything else in them is kept.)
const LEARNED := {
	"crate": {"slots": 8}, "barrel": {"slots": 6}, "log_stack": {"slots": 4}, "grain_sacks": {"slots": 4}, "basket": {"slots": 4}, "veg_crate": {"slots": 4}, "weapon_rack": {"slots": 6},
	"armour_stand": {"slots": 3}, "sword_barrel": {"slots": 4}, "fish_rack": {"slots": 6}, "canvas_pile": {"slots": 8}, "lean_to": {"slots": 8}, "woodshed": {"slots": 8}, "farm_cart": {"slots": 6},
	"wheelbarrow": {"slots": 4}, "fuel_bin": {"slots": 4}, "wash_tub": {"use": &"wash"}, "wash_stand": {"use": &"wash"}, "rain_barrel": {"use": &"drink"}, "keg": {"use": &"drink"}, "bucket": {"use": &"drink"},
	"training_dummy": {"use": &"hit"}, "churn": {"use": &"pick", "gives": {"butter": 1}}, "potted_herb": {"use": &"pick", "gives": {"wild_garlic": 1}}, "hayrick": {"use": &"pick", "gives": {"hay": 3}},
	"desk": {}, "stook": {"use": &"pick", "gives": {"barley": 1}},
}


static func teach() -> void:
	for id: String in LEARNED:
		var path := "res://data/home/%s.tres" % id
		var f := load(path) as Furnishing
		var new := false
		for k: String in LEARNED[id]:
			if f.get(k) != LEARNED[id][k]:
				f.set(k, LEARNED[id][k])
				new = true
		if new:
			_save(f, path)


func _initialize() -> void:
	build()
	teach()
	build_shelved()
	quit()


static func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/home"))
	for id: String in THINGS:
		var row: Array = THINGS[id]
		var rest: Dictionary = row[7]
		var path := "res://data/home/%s.tres" % id
		if not ResourceLoader.exists(path):
			var f := Furnishing.new()
			f.id = StringName(id)
			f.layer = row[2]
			f.size = row[3]
			f.pics = PackedStringArray(row[4])
			f.wall = rest.get("wall", &"")
			f.look = rest.get("look", &"log")
			f.solid = rest.get("solid", row[2] == F.THING or row[2] == F.WALL)
			f.slots = rest.get("slots", 0)
			f.open_pic = rest.get("open", "")
			f.shelf = rest.get("shelf", &"")
			f.shelf_at = _shelf_places(rest.get("shelf_at", []))
			f.use = rest.get("use", &"")
			f.gives = rest.get("gives", {})
			f.words = PackedStringArray(rest.get("words", []))
			f.places = PackedVector2Array(rest.get("places", []))
			f.seat_height = rest.get("seat", 2)
			f.blanket = rest.get("blanket", 0)
			f.flame = rest.get("flame", &"")
			f.fuel_slots = rest.get("fuel", 0)
			f.thrift = rest.get("thrift", 1.0)
			f.light = rest.get("light", 0.0)
			f.light_at = rest.get("light_at", Vector2.ZERO)
			f.fire = rest.get("fire", false)
			f.rest = rest.get("rest", false)
			_save(f, path)
		var item_path := "res://data/items/home_%s.tres" % id
		if not ResourceLoader.exists(item_path):
			var item := ItemData.new()
			item.id = StringName("home_" + id)
			item.display_name = row[0]
			item.description = row[6]
			item.kind = ItemData.Kind.MATERIAL
			item.max_stack = 999
			item.furnishing = load(path)
			item.icon = load("res://assets/art/items/home_%s.png" % id)
			_save(item, item_path)
		var recipe_path := "res://data/recipes/home_%s.tres" % id
		if not ResourceLoader.exists(recipe_path):
			var r := Recipe.new()
			r.id = StringName("home_" + id)
			r.result = load(item_path)
			r.result_count = rest.get("many", 1)
			r.station = &"workbench"
			r.category = row[1]
			for need: String in row[5]:
				r.ingredients.append(load("res://data/items/%s.tres" % need))
				r.amounts.append(int(row[5][need]))
			_save(r, recipe_path)


## [left, step, columns, y of each shelf ...] -> where each slot's things stand
static func _shelf_places(row: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for y: float in row.slice(3):
		for x in int(row[2]):
			out.append(Vector2(roundf(row[0] + x * row[1]), y))
	return out


static func build_shelved() -> void:
	for id: String in SHELVED:
		var row: Array = SHELVED[id]
		_item(id, row[0], row[3], 20, func(item: ItemData) -> void: item.shelf = row[1])
		_recipe("shelf_" + id, id, 1, &"workbench", "Books and ware", row[2])
	_item("any_fish", "Any Fish", "Whatever bit.", 1, func(item: ItemData) -> void: item.any_of = &"fish")
	for id: String in FOOD:
		var row: Array = FOOD[id]
		_item(id, row[0], row[5], 20, func(item: ItemData) -> void:
			item.kind = ItemData.Kind.FOOD
			item.eat_health = row[3]
			item.eat_stamina = row[4])
	for id: String in FOOD:
		_recipe("food_" + id, id, FOOD[id][2], &"kitchen", FOOD[id][6], FOOD[id][1])


static func _item(id: String, title: String, about: String, stack: int, more: Callable) -> void:
	var path := "res://data/items/%s.tres" % id
	if ResourceLoader.exists(path):
		return
	var item := ItemData.new()
	item.id = StringName(id)
	item.display_name = title
	item.description = about
	item.max_stack = stack
	item.icon = load("res://assets/art/items/%s.png" % id)
	more.call(item)
	_save(item, path)


static func _recipe(id: String, result: String, many: int, station: StringName, category: String, needs: Dictionary) -> void:
	var path := "res://data/recipes/%s.tres" % id
	if ResourceLoader.exists(path):
		return
	var r := Recipe.new()
	r.id = StringName(id)
	r.result = load("res://data/items/%s.tres" % result)
	r.result_count = many
	r.station = station
	r.category = category
	for need: String in needs:
		r.ingredients.append(load("res://data/items/%s.tres" % need))
		r.amounts.append(int(needs[need]))
	_save(r, path)


static func _save(res: Resource, path: String) -> void:
	if ResourceSaver.save(res, path) != OK:
		push_error("can't save " + path)
