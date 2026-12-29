class_name ConquestRules
extends Resource
## Every number of a Crown & Conquest match (data/conquest/rules.tres, designer-editable; docs/conquest.md).

enum TimeUp { STRENGTH, DRAW }

@export_group("Board")
@export var board: Vector2i = Vector2i(8, 8)
@export var deploy_rows: int = 3 ## each side's own rows
@export var deploy_columns: int = 0 ## and columns (0: the whole width)
@export var teams: Array[int] = [0, 1] ## for each player (seat) the side he fights on
@export var spots: Array[Vector3i] = [] ## for each seat where his tiles lie: (how many sixths they are turned to the right, column and row of the middle of his front); empty: two sides, bottom and top
@export_group("Big battles") # more than two players: ConquestBook.rules_for
@export var big_board: Vector2i = Vector2i(13, 12)
@export var big_columns: int = 5
@export var big_units: int = 12
@export var big_budget: int = 25
@export_group("Army")
@export var max_units: int = 12
@export var budget: int = 25 ## recruitment points
@export var duplicates_count: bool = false ## do two of the same figurine count twice for a bonus?
@export_group("Rarity") # common, uncommon, rare, epic, legendary, mythic
@export var rarity_cost: Array[int] = [1, 2, 3, 4, 5, 7] ## recruitment points
@export var rarity_price: Array[int] = [25, 80, 240, 650, 1800, 5000] ## gold (a day of hunting brings some 40 to 100)
@export var rarity_weight: Array[float] = [44.0, 28.0, 16.0, 8.0, 3.0, 0.6] ## how often a merchant has one
@export_group("Fight")
@export var ticks_per_second: int = 20 ## steps of the simulation
@export var shown_at: float = 0.75 ## how fast a fight is shown at speed x1 (the outcome is the same)
@export var time_limit: float = 75.0 ## s
@export var time_up: TimeUp = TimeUp.STRENGTH ## the stronger army left wins, or it is a draw
@export var draw_margin: float = 0.05 ## share by which the stronger must lead then
@export var crits: bool = true
@export var armor_worth: float = 5.0 ## each point of armor: damage x 100 / (100 + worth x armor); magic resistance too
@export var energy_a_second: float = 4.0 ## everybody's ability energy grows by itself
@export var energy_when_hurt: float = 60.0 ## and by this for a whole health bar lost
@export var steady: float = 2.0 ## s after a stun or freeze in which he can't be held again
@export var firm: float = 3.0 ## s after a push or pull in which nobody can push him again
@export var healing_tires: float = 40.0 ## s after which healing gets weaker (5% a second), so that no fight goes on for ever
@export var strong_worth: float = 0.3 ## more damage against a role he is strong against, or with a kind it is weak to
@export var most_called: int = 6 ## helpers one summoner can call in a whole fight
@export var think_every: float = 0.4 ## s between two looks for a better target
@export var windup: float = 0.25 ## s from raising the weapon to the hit
@export var shot_speed: float = 14.0 ## tiles a second
@export var step_back_every: float = 2.2 ## s between two steps back of somebody who shoots
@export var charge_speed: float = 2.5 ## x his own, while a rider charges
@export_group("Testing")
## Every hunter has all figurines to play with (FigurineBox.lend_all). They are only lent: not saved, not sold, not swapped. Switch it off
## for the real game: everybody then has just what is his.
@export var all_figurines: bool = true
@export_group("Town")
## How a townsman's box is filled, by skill (ConquestRecruiter.Skill): how many figurines, and the odds of each rarity.
@export var box_size: Array[int] = [14, 18, 24, 30, 36, 44]
@export var box_odds: Array[PackedFloat32Array] = [PackedFloat32Array([85, 15, 0, 0, 0, 0]), PackedFloat32Array([65, 30, 5, 0, 0, 0]), PackedFloat32Array([40, 35, 20, 5, 0, 0]),
	PackedFloat32Array([25, 30, 30, 12, 3, 0]), PackedFloat32Array([15, 25, 30, 20, 9, 1]), PackedFloat32Array([10, 15, 30, 25, 15, 5])]
@export var stock_size: int = 8 ## kinds of figurines the carver has
@export var stock_days: int = 3 ## days between two times he brings new ones
@export var stock_changes: int = 4 ## how many kinds he changes then
@export var sells_back: float = 0.35 ## share of the price the carver pays for one
@export var swap_worth: float = 0.8 ## what a townsman thinks an offered figurine is worth, of its price
@export var swap_wants: float = 1.25 ## and what he wants for his own; friends less
@export var table_wait: Vector2 = Vector2(25.0, 70.0) ## s between two thoughts of playing among themselves
@export var table_chat: Vector2 = Vector2(7.0, 15.0) ## s between two words at the table
@export var ready_time: float = 90.0 ## s to set up against another hunter (0: as long as they like)
@export var show_unknown: bool = true ## the book names figurines he has never seen (false: only a dark shape)


## How many tiles wide his own rows are.
func width() -> int:
	return deploy_columns if deploy_columns > 0 else board.x


## More than two players on one board?
func is_big() -> bool:
	return not spots.is_empty()


func sides() -> int:
	return teams.max() + 1
