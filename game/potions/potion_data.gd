class_name PotionData
extends Resource
## A potion flask on the HUD (designer-editable .tres in data/potions/): drunk with its key (Q health,
## E stamina), it restores `amount` of a vital over `seconds`. It holds max_charges drinks, refilled
## by resting at the bonfire (and on waking at camp).

@export var id: StringName
@export var display_name: String = ""
## Input action that drinks it (&"potion_health" = Q, &"potion_stamina" = E).
@export var action: StringName
@export var icon: Texture2D
## Which vital it restores: &"health" or &"stamina".
@export var stat: StringName = &"health"
@export var amount: float = 40.0
## Restored evenly over this many seconds (0 = at once).
@export var seconds: float = 1.0
@export var max_charges: int = 5
## Seconds before the next drink of this potion.
@export var cooldown: float = 1.5
## Sparkles rising around him while it works.
@export var color: Color = Color(1.0, 0.35, 0.3)
## Sound-effect set (assets/audio/sfx/<sound>.tres).
@export var sound: StringName = &"potion_drink"
