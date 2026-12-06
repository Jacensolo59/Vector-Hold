extends Control

const Shapes = preload("res://scripts/shapes.gd")

var kind: String = "rail":
	set(value):
		kind = value
		queue_redraw()
var dim: bool = false:
	set(value):
		dim = value
		queue_redraw()
var picked: bool = false:
	set(value):
		picked = value
		queue_redraw()


func _ready() -> void:
	if custom_minimum_size.x < 8.0:
		custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.34
	Shapes.weapon_icon(self, size * 0.5, radius, kind, not dim)
	if picked:
		draw_arc(size * 0.5, radius * 1.2, 0, TAU, 24, Color(1.0, 0.72, 0.28), maxf(1.4, radius * 0.08), true)
