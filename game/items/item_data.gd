class_name ItemData
extends Resource
## One kind of item (designer-editable .tres files in data/items/). Stacks of it live in an
## Inventory; gear goes into an Equipment slot.

enum Kind { MATERIAL, TOOL, WEAPON, ARMOR, FOOD, SEED }
## Where it is worn or held. NONE: cannot be equipped. Three armour slots: HEAD (headgear), CHEST
## (armor: vest and gauntlets in one piece) and LEGS (leggings and boots in one piece). HANDS and FEET
## are retired (kept only so the numbers saved in .tres files stay the same); nothing uses them.
enum Slot { NONE, HEAD, CHEST, HANDS, LEGS, FEET, PRIMARY, SECONDARY, RING, AMULET }

## Each armour slot's main stats (the design: what that piece of gear is for).
const SLOT_STATS := {
	Slot.HEAD: [&"precision"], Slot.CHEST: [&"defense", &"offense"], Slot.LEGS: [&"endurance", &"mobility"],
}
const SLOT_NAMES := {
	Slot.HEAD: "Headgear", Slot.CHEST: "Armor", Slot.LEGS: "Leggings",
	Slot.PRIMARY: "Primary Weapon", Slot.SECONDARY: "Secondary Weapon",
	Slot.RING: "Ring", Slot.AMULET: "Amulet",
}
const STATS: Array[StringName] = [&"precision", &"defense", &"offense", &"endurance", &"mobility"]

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var kind: Kind = Kind.MATERIAL
@export var slot: Slot = Slot.NONE
@export_range(1, 9999) var max_stack: int = 1

@export_group("Stats")
@export var precision: int = 0
@export var defense: int = 0
@export var offense: int = 0
@export var endurance: int = 0
@export var mobility: int = 0

## Armor: the set it belongs to (ArmorSet.id), for set bonuses.
@export var armor_set: StringName = &""

## Worn: the cold of a blow can't slow him.
@export var warm: bool = false

## Jewellery: what it does while worn besides its stats (Equipment.charm): max_health, max_stamina, health_regen,
## stamina_regen; strike_<damage type>: extra damage on every hit; poise: more poise damage (0.2 = a fifth); venom,
## dark: this much less poison, less harm from corrupted monsters (docs/jewellery.md).
@export var charm: Dictionary = {}

@export_group("Use")
## Tool this item counts as (hand / axe / pickaxe for harvesting, see Harvestable; hoe for tilling,
## shovel for digging).
@export var tool: StringName = &""
## A swing's sweep (tall grass it cuts, if it cuts grass): reach in px from his middle, and the arc.
@export var sweep_reach: float = 20.0
@export var sweep_arc: float = 80.0
## Body animation played when it is used (left click), e.g. tool_chop (axe, hoe, pickaxe) or tool_dig
## (shovel): "<name>_<facing>" in the player's SpriteFrames. Empty: using it does nothing yet.
@export var use_animation: StringName = &""
## Damage before the monster's element multiplier (effective = base_damage x multiplier[element]).
@export var base_damage: float = 0.0
## blunt, slash, pierce or fire: monsters take more or less of each (MonsterData.multipliers).
@export var element: StringName = &"blunt"
## Flat extra damage by type on every attack with it (elemental weapons: the Storm Sword's {&"lightning": 4.0}).
@export var extra_damage: Dictionary = {}
## How a primary weapon fights (data/weapon_classes/): its combo chains, finishers and block. Empty on
## tools and off-hand items.
@export var weapon_class: WeaponClass
## Finishers this weapon changes ({sequence: AttackData}, e.g. "HHH"): with it in hand they replace the weapon class's own.
@export var finishers: Dictionary = {}
## Seeds: the crop they grow (data/crops/<crop>.tres), planted on tilled soil with left click.
@export var crop: StringName = &""
## Water carriers (the bucket): how many waterings a full one holds. Refilled at a well.
@export var water_capacity: int = 0
## Fuel: game seconds one burns for in the bonfire (Campfire); 0 = not fuel. Charcoal 1200 (a whole
## day), logs 600 (half a day).
@export var burn_seconds: float = 0.0

## A piece of a fort (Fort): &"wall", &"gate", &"tower" or &"stairs". Left click puts it down.
@export var structure: StringName = &""
## Something of a house (Home): a wall, a floor, furniture. Left click puts it down.
@export var furnishing: Furnishing

## Stands on a shelf (Furnishing.shelf): &"book" in a bookshelf, &"ware" on a dresser.
@export var shelf: StringName = &""

@export_group("Food")
## Eaten with left click: what it gives back over a few seconds (0: not food to eat as it is).
@export var eat_health: float = 0.0
@export var eat_stamina: float = 0.0
## The kind of food it is (&"fish"). In a recipe an item with `any_of` stands for every item of that group.
@export var food_group: StringName = &""
@export var any_of: StringName = &""

## A good meal: what it gives him for `meal_seconds` (one at a time, the last one eaten counts): gear stats,
## max_health, max_stamina, health_regen, stamina_regen, or &"warm" (the cold can't slow him).
@export var meal: Dictionary = {}
@export var meal_seconds: float = 0.0

@export_group("Fishing")
## A fishing rod (Kind TOOL): its cast, fight and rig (game/fishing/). Left click casts it.
@export var fishing_rod: FishingRodData
## Bait: one is put on the hook from the bag each time a fish is hooked (the best there is).
@export var bait: BaitData

@export_group("Look")
## Drawn in the hand (weapons, tools). Default: the icon.
@export var held_texture: Texture2D
## Shown instead of the icon when a water carrier is empty.
@export var icon_empty: Texture2D
## A shield from its other sides: turned (&"side": he faces east or west) and from within (&"back": he faces away). Empty: held_texture.
@export var held_side: Texture2D
@export var held_back: Texture2D
## Pixel of held_texture that sits in the hand.
@export var grip: Vector2 = Vector2(3, 12)
## held_texture is drawn straight up (the torch) instead of diagonally up-right like the icons.
## A weapon for each hand: the same again in his left. `on_fists`: it sits on his hands and goes with his forearms, also at ease (gauntlets).
## `bow`: it is in his left hand, upright, tips toward him; `string_at` = where its string is tied, px of its picture (upper end x, y, lower end x, y).
@export var pair: bool = false
@export var on_fists: bool = false
@export var bow: bool = false
@export var string_at: Vector4 = Vector4.ZERO
@export var held_upright: bool = false
## Paperdoll layer: the same animations as the body ("walk_east"...), drawn over it while worn.
@export var layer_frames: SpriteFrames
## Headgear that covers his hair (a helm): the body is drawn without the hair that would stick out over it.
@export var hides_hair: bool = false
## Headgear he can't be seen in at all (a closed helm): the body is drawn with no head under it.
@export var hides_head: bool = false
## What plays on it while it is in his hand (WeaponAura): &"lightning" = small bolts and a cold light at night.
@export var aura: StringName = &""
## Armor that lives while he wears it (LivingArmor): &"storm" = cape, halo, storm-stones, sparks, shine.
@export var living: StringName = &""
## What a suit gives off (SuitFx): &"furnace" smoke, &"pyre" a flame on the helm, &"lantern" light at night.
@export var fumes: StringName = &""
## Another color for its aura than the element's (transparent: the element's own).
@export var aura_tint: Color = Color(0, 0, 0, 0)
## Armor made of pieces on the smooth skeleton (CharacterRig, docs/character.md): the suit's name in data/rig/. The same on all three pieces.
@export var suit: String = ""
## Weapons out of combat stance (R): where it is carried while put away. &"hip": in its scabbard at
## the left hip (stowed_texture); &"back": slung on the back (shields, held_texture). Empty: not shown.
@export var stow: StringName = &""
## Drawn at the hip while put away (the sword in its scabbard). Default: held_texture / the icon.
@export var stowed_texture: Texture2D

@export_group("Light")
## Carried light (the torch): radius in pixels of the glow while it is in hand. 0 = none.
@export var light_radius: float = 0.0
@export var light_color: Color = Color(1.0, 0.72, 0.42)
## Pixel of held_texture where the flame sits.
@export var light_point: Vector2 = Vector2.ZERO
## Game seconds one burns for while it is in hand (rain burns it Player.rain_torch_drain times as fast);
## 0 = for ever.
@export var light_seconds: float = 0.0


func stat(stat_name: StringName) -> int:
	return int(get(stat_name))


## A carried light source (the torch): glows and burns while in hand.
func gives_light() -> bool:
	return light_radius > 0.0


## Held raised and angled away from the face while not in use (weapons, the torch).
func rests_raised() -> bool:
	return (kind == Kind.WEAPON and slot != Slot.SECONDARY) or gives_light()


func is_equippable() -> bool:
	return slot != Slot.NONE


func is_holdable() -> bool:
	return kind == Kind.TOOL or kind == Kind.WEAPON


## Work tools (axe, hoe, shovel, bucket...): while one is in hand the weapons are put away.
func is_tool() -> bool:
	return kind == Kind.TOOL


## Swung tools (axe, hoe...) hang head-down between uses; a bucket is simply carried, and the torch
## (which strikes too) is held up.
func is_swung() -> bool:
	return kind == Kind.TOOL and use_animation != &"" and not rests_raised()


## Eaten with left click.
func is_food() -> bool:
	return eat_health > 0.0 or eat_stamina > 0.0


func is_fishing_rod() -> bool:
	return fishing_rod != null


## Used with left click on the tile in front (seeds, the bucket) rather than with a body animation.
func is_used_on_ground() -> bool:
	return crop != &"" or water_capacity > 0


## Its damage, a type each: ["6 slash", "4 storm"].
func damage_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	if base_damage > 0.0:
		out.append("%d %s" % [roundi(base_damage), Elements.title(element).to_lower()])
	for type: StringName in extra_damage:
		out.append("%d %s" % [roundi(float(extra_damage[type])), Elements.title(type).to_lower()])
	return out


func is_jewel() -> bool:
	return slot == Slot.RING or slot == Slot.AMULET


## What a jewel does, in a few words each ("+2 fire damage").
func charm_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	if is_jewel() and warm:
		out.append("The cold cannot slow you")
	for k: String in charm:
		var n := float(charm[k])
		if k.begins_with("strike_"):
			out.append("+%d %s damage on every hit" % [int(n), k.trim_prefix("strike_")])
		elif k == "poise":
			out.append("+%d%% poise damage" % roundi(n * 100.0))
		elif k == "venom":
			out.append("%d%% less poison" % roundi(n * 100.0))
		elif k == "dark":
			out.append("%d%% less harm from corrupted monsters" % roundi(n * 100.0))
		else:
			out.append("%+d %s" % [int(n), k.replace("_", " ")] if is_equal_approx(n, roundf(n)) else "%+.1f %s" % [n, k.replace("_", " ")])
	return out


## What the meal gives, in a few words ("+4 OFFENSE").
func meal_text() -> String:
	var out: PackedStringArray = []
	for k: StringName in meal:
		if k == &"warm":
			out.append("WARM")
		else:
			var n := float(meal[k])
			out.append("+%s %s" % [str(int(n)) if is_equal_approx(n, roundf(n)) else str(n), String(k).replace("_", " ").to_upper()])
	return ", ".join(out)
