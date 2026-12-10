extends Control
## The mark on a research square. Damage, penetration, or blast edge.

const UIKit = preload("res://scripts/ui_kit.gd")

var track := "rail":
	set(value):
		track = value
		queue_redraw()
var dim := false:
	set(value):
		dim = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.34
	if radius < 4.0:
		return
	var col := UIKit.MUTED if dim else UIKit.CYAN
	var accent := UIKit.MUTED if dim else UIKit.AMBER
	var w := maxf(1.4, radius * 0.09)
	draw_arc(center, radius, 0, TAU, 28, col, w, true)
	match track:
		"rail_pen":
			_pen(center, radius, col, accent, w)
		"missile_edge":
			_edge(center, radius, col, accent, w)
		"rail_overcharge":
			_overcharge(center, radius, col, accent, w)
		"rail_crit":
			_crit(center, radius, col, accent, w)
		"rail_crit_dmg":
			_crit_dmg(center, radius, accent, w)
		"missile_fuel":
			_fuel(center, radius, col, accent, w)
		"missile_thrust":
			_thrust(center, radius, accent, w)
		"missile_salvo":
			_salvo(center, radius, accent, w)
		"laser_focus":
			_focus(center, radius, col, accent, w)
		"tesla_grip":
			_grip(center, radius, col, accent, w)
		"drone_wing":
			_wing(center, radius, col, accent, w)
		"pulse_length":
			_reach(center, radius, col, accent, w)
		"pulse_drag":
			_drag(center, radius, col, accent, w)
		"hull":
			_plate(center, radius, col, w)
		"ship_hull":
			_bulk(center, radius, col, w)
		"ship_armor":
			_armor(center, radius, col, w)
		"ship_ward":
			_ward(center, radius, accent, w)
		"salvage":
			_salvage(center, radius, accent, w)
		_:
			_damage(center, radius, col, w)


func _damage(center: Vector2, radius: float, col: Color, w: float) -> void:
	var tip := center + Vector2(0, -radius * 0.62)
	var left := center + Vector2(-radius * 0.24, -radius * 0.22)
	var right := center + Vector2(radius * 0.24, -radius * 0.22)
	draw_colored_polygon(PackedVector2Array([tip, left, right]), col)
	draw_line(center + Vector2(0, radius * 0.48), center + Vector2(0, -radius * 0.16), col, w, true)
	draw_line(center + Vector2(-radius * 0.22, radius * 0.12), center + Vector2(radius * 0.22, radius * 0.12), col, w * 0.8, true)


func _pen(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	var rect := Rect2(center + Vector2(-radius * 0.36, -radius * 0.28), Vector2(radius * 0.72, radius * 0.56))
	draw_rect(rect, col, false, w)
	draw_line(center + Vector2(-radius * 0.72, 0), center + Vector2(radius * 0.55, 0), accent, w, true)
	draw_line(center + Vector2(radius * 0.55, 0), center + Vector2(radius * 0.32, -radius * 0.16), accent, w, true)
	draw_line(center + Vector2(radius * 0.55, 0), center + Vector2(radius * 0.32, radius * 0.16), accent, w, true)


func _edge(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_arc(center, radius * 0.38, 0, TAU, 20, col, w * 0.7, true)
	draw_arc(center, radius * 0.72, 0, TAU, 28, accent, w * 1.35, true)


func _overcharge(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_line(center + Vector2(0, radius * 0.4), center + Vector2(0, -radius * 0.15), col, w, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius * 0.5),
		center + Vector2(-radius * 0.18, -radius * 0.12),
		center + Vector2(radius * 0.18, -radius * 0.12),
	]), accent)


func _crit(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_circle(center, radius * 0.16, accent)
	draw_line(center + Vector2(-radius * 0.42, 0), center + Vector2(radius * 0.42, 0), col, w * 0.7, true)
	draw_line(center + Vector2(0, -radius * 0.42), center + Vector2(0, radius * 0.42), col, w * 0.7, true)


func _crit_dmg(center: Vector2, radius: float, accent: Color, w: float) -> void:
	draw_line(center + Vector2(-radius * 0.28, -radius * 0.28), center + Vector2(radius * 0.28, radius * 0.28), accent, w * 1.4, true)
	draw_line(center + Vector2(radius * 0.28, -radius * 0.28), center + Vector2(-radius * 0.28, radius * 0.28), accent, w * 1.4, true)


func _fuel(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_line(center + Vector2(0, radius * 0.35), center + Vector2(0, -radius * 0.35), col, w, true)
	draw_rect(Rect2(center + Vector2(-radius * 0.28, -radius * 0.08), Vector2(radius * 0.56, radius * 0.22)), accent, false, w)


func _thrust(center: Vector2, radius: float, accent: Color, w: float) -> void:
	for i in 3:
		var y := -radius * 0.40 + float(i) * radius * 0.26
		draw_line(center + Vector2(-radius * 0.26, y + radius * 0.14), center + Vector2(0, y), accent, w, true)
		draw_line(center + Vector2(radius * 0.26, y + radius * 0.14), center + Vector2(0, y), accent, w, true)


func _salvo(center: Vector2, radius: float, accent: Color, w: float) -> void:
	for i in 3:
		var x := -radius * 0.34 + float(i) * radius * 0.34
		var tip := center + Vector2(x, -radius * 0.42)
		var tail := center + Vector2(x, radius * 0.28)
		draw_line(tail, tip, accent, w, true)
		draw_line(tip, tip + Vector2(-radius * 0.1, radius * 0.16), accent, w * 0.8, true)
		draw_line(tip, tip + Vector2(radius * 0.1, radius * 0.16), accent, w * 0.8, true)


func _focus(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_line(center + Vector2(0, radius * 0.45), center + Vector2(0, -radius * 0.45), accent, w * 0.7, true)
	draw_line(center + Vector2(-radius * 0.28, -radius * 0.2), center + Vector2(-radius * 0.08, -radius * 0.45), col, w, true)
	draw_line(center + Vector2(radius * 0.28, -radius * 0.2), center + Vector2(radius * 0.08, -radius * 0.45), col, w, true)


func _grip(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_line(center + Vector2(-radius * 0.15, radius * 0.35), center + Vector2(radius * 0.05, radius * 0.05), accent, w, true)
	draw_line(center + Vector2(radius * 0.05, radius * 0.05), center + Vector2(-radius * 0.05, -radius * 0.2), accent, w, true)
	draw_line(center + Vector2(-radius * 0.22, -radius * 0.05), center + Vector2(radius * 0.22, -radius * 0.05), col, w, true)


func _wing(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_polyline(PackedVector2Array([
		center + Vector2(0, -radius * 0.15),
		center + Vector2(-radius * 0.16, radius * 0.16),
		center + Vector2(radius * 0.16, radius * 0.16),
		center + Vector2(0, -radius * 0.15),
	]), col, w * 0.8, true)
	draw_arc(center, radius * 0.55, PI * 1.15, PI * 1.85, 12, accent, w, true)


func _drag(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_line(center + Vector2(-radius * 0.45, radius * 0.2), center + Vector2(radius * 0.45, radius * 0.2), col, w, true)
	draw_line(center + Vector2(-radius * 0.28, -radius * 0.05), center + Vector2(radius * 0.28, -radius * 0.05), accent, w, true)
	draw_line(center + Vector2(-radius * 0.12, -radius * 0.32), center + Vector2(radius * 0.12, -radius * 0.32), accent, w * 0.8, true)


func _reach(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
	draw_arc(center + Vector2(0, radius * 0.15), radius * 0.35, PI * 1.15, PI * 1.85, 10, col, w, true)
	draw_arc(center + Vector2(0, radius * 0.15), radius * 0.62, PI * 1.2, PI * 1.8, 10, accent, w, true)


func _plate(center: Vector2, radius: float, col: Color, w: float) -> void:
	draw_rect(Rect2(center + Vector2(-radius * 0.42, -radius * 0.28), Vector2(radius * 0.84, radius * 0.56)), col, false, w)
	draw_line(center + Vector2(-radius * 0.2, 0), center + Vector2(radius * 0.2, 0), col, w * 0.7, true)


func _bulk(center: Vector2, radius: float, col: Color, w: float) -> void:
	draw_line(center + Vector2(-radius * 0.34, 0), center + Vector2(radius * 0.34, 0), col, w, true)
	draw_line(center + Vector2(0, -radius * 0.34), center + Vector2(0, radius * 0.34), col, w, true)


func _armor(center: Vector2, radius: float, col: Color, w: float) -> void:
	var top := center + Vector2(0, -radius * 0.46)
	var left := center + Vector2(-radius * 0.38, -radius * 0.12)
	var right := center + Vector2(radius * 0.38, -radius * 0.12)
	var bottom := center + Vector2(0, radius * 0.42)
	draw_polyline(PackedVector2Array([top, right, bottom, left, top]), col, w, true)


func _ward(center: Vector2, radius: float, accent: Color, w: float) -> void:
	draw_arc(center, radius * 0.42, 0.4, PI - 0.4, 16, accent, w, true)
	draw_line(center + Vector2(-radius * 0.28, radius * 0.28), center + Vector2(radius * 0.28, -radius * 0.28), accent, w, true)


func _salvage(center: Vector2, radius: float, accent: Color, w: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius * 0.42),
		center + Vector2(radius * 0.42, 0),
		center + Vector2(0, radius * 0.42),
		center + Vector2(-radius * 0.42, 0),
	]), accent)
	draw_line(center + Vector2(0, -radius * 0.16), center + Vector2(0, radius * 0.16), Color(0.05, 0.07, 0.1), w, true)
