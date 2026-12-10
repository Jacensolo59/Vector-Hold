extends Control

const Shapes = preload("res://scripts/shapes.gd")
const UIKit = preload("res://scripts/ui_kit.gd")

var spinning: float = 0.0


func _process(delta: float) -> void:
	spinning += delta
	queue_redraw()


func _draw() -> void:
	# The barrel reaches 1.52 radii past the center, so the drawn ship has
	# to stay inside the control or it climbs into the button above it.
	var radius := minf(size.x, size.y) * 0.28
	var center := size * 0.5
	Shapes.draw_ship(self, center, radius)
	Shapes.draw_fitout(self, center, radius, _unlocked_fitout())
	draw_arc(center, radius * 1.35, spinning, spinning + 1.1, 12, Color(UIKit.CYAN, 0.45), 1.0, true)


func _unlocked_fitout() -> Dictionary:
	return {
		"missile": Profile.weapon_unlocked("missile"),
		"laser": Profile.weapon_unlocked("laser"),
		"tesla": Profile.weapon_unlocked("tesla"),
		"pulse": Profile.weapon_unlocked("pulse"),
		"drone": Profile.weapon_unlocked("drone"),
	}
