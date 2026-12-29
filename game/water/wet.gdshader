shader_type canvas_item;
// Somebody wet: what Soaking puts on his body and clothes. (`fine`: px of the picture for one of the world, Player.fit_layer)
#include "res://game/water/wet.gdshaderinc"
instance uniform float fine = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX / fine;
}

void fragment() {
	COLOR = soaked(COLOR, at, TIME); // (the picture is in it already)
}
