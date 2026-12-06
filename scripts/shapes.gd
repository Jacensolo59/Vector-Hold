extends RefCounted
## Line-art drawing helpers. Call only from a CanvasItem _draw().

const UIKit = preload("res://scripts/ui_kit.gd")

const CYAN := UIKit.CYAN
const AMBER := UIKit.AMBER
const DANGER := UIKit.DANGER
const MUTED := UIKit.MUTED
const CIRCLE := Color("8fd4ff")
const SQUARE := Color("ffb020")
const TRI := Color("ff6b81")
const RECT := Color("c3b4ff")
const HEX := Color("ffe38a")
const DIAMOND := Color("7dffc3")
const CHEVRON := Color("ff7a3c")
const CROSS := Color("d7e6ff")
const MINE := Color("ffe14a")
const _KINDS := ["circle", "square", "triangle", "rect", "hex", "diamond", "chevron", "cross", "mine"]


static func enemy_color(kind: String) -> Color:
	match kind:
		"square":
			return SQUARE
		"triangle":
			return TRI
		"rect":
			return RECT
		"hex":
			return HEX
		"diamond":
			return DIAMOND
		"chevron":
			return CHEVRON
		"cross":
			return CROSS
		"mine":
			return MINE
		_:
			return CIRCLE


static func draw_ship(c: CanvasItem, center: Vector2, radius: float) -> void:
	# Point faces the front (up). The barrel sticks out just past that tip.
	var tip := center + Vector2(0, -radius)
	var left := center + Vector2(-radius * 0.86, radius * 0.78)
	var right := center + Vector2(radius * 0.86, radius * 0.78)
	var w := maxf(1.6, radius * 0.07)
	c.draw_polyline(PackedVector2Array([tip, left, right, tip]), CYAN, w, true)
	var nose := tip.lerp(center, 0.42)
	c.draw_line(left.lerp(right, 0.18), nose, Color(CYAN, 0.85), w * 0.55, true)
	c.draw_line(left.lerp(right, 0.82), nose, Color(CYAN, 0.85), w * 0.55, true)
	c.draw_line(left.lerp(center, 0.55), right.lerp(center, 0.55), Color(CYAN, 0.45), w * 0.4, true)
	c.draw_arc(center + Vector2(0, -radius * 0.08), radius * 0.16, 0, TAU, 12, Color(0.85, 0.95, 1.0), maxf(1.0, w * 0.45), true)
	var base := center + Vector2(0, -radius * 0.08)
	var muzzle := barrel_end(center, radius)
	c.draw_line(base + Vector2(-radius * 0.07, 0), muzzle + Vector2(-radius * 0.025, 0), CYAN, w * 0.7, true)
	c.draw_line(base + Vector2(radius * 0.07, 0), muzzle + Vector2(radius * 0.025, 0), CYAN, w * 0.7, true)
	c.draw_line(muzzle + Vector2(-radius * 0.09, radius * 0.04), muzzle + Vector2(radius * 0.09, radius * 0.04), CYAN, w * 0.45, true)


static func draw_fitout(c: CanvasItem, center: Vector2, radius: float, owned: Dictionary) -> void:
	# Gear mounts on the hull. The rail barrel is the ship itself.
	var w := maxf(1.3, radius * 0.065)
	if owned.get("missile", false):
		_missile_pod(c, center + Vector2(-radius * 1.02, radius * 0.42), radius, w)
		_missile_pod(c, center + Vector2(radius * 1.02, radius * 0.42), radius, w)
	if owned.get("laser", false):
		var lens := center + Vector2(-radius * 0.24, -radius * 0.42)
		c.draw_line(lens, lens + Vector2(0, -radius * 0.72), Color(DANGER, 0.95), w * 0.6, true)
		c.draw_circle(lens, radius * 0.07, Color("ff8aa0"))
	if owned.get("tesla", false):
		var coil := center + Vector2(radius * 0.28, -radius * 0.72)
		c.draw_arc(coil, radius * 0.16, 0, TAU, 14, AMBER, w * 0.55, true)
		c.draw_arc(coil + Vector2(0, radius * 0.2), radius * 0.1, 0, TAU, 12, Color(AMBER, 0.75), w * 0.45, true)
		c.draw_line(coil + Vector2(-radius * 0.05, radius * 0.05), coil + Vector2(radius * 0.08, -radius * 0.16), AMBER, w * 0.4, true)
	if owned.get("flame", false):
		var mouth := center + Vector2(0, -radius * 0.22)
		c.draw_line(mouth + Vector2(-radius * 0.22, radius * 0.12), mouth + Vector2(-radius * 0.42, -radius * 0.34), Color(DANGER, 0.9), w * 0.7, true)
		c.draw_line(mouth + Vector2(radius * 0.22, radius * 0.12), mouth + Vector2(radius * 0.42, -radius * 0.34), Color(DANGER, 0.9), w * 0.7, true)
		c.draw_line(mouth + Vector2(-radius * 0.22, radius * 0.12), mouth + Vector2(radius * 0.22, radius * 0.12), Color(DANGER, 0.55), w * 0.45, true)
	if owned.get("drone", false):
		_drone_bay(c, center + Vector2(-radius * 0.58, radius * 0.08), radius, w)
		_drone_bay(c, center + Vector2(radius * 0.58, radius * 0.08), radius, w)


static func _missile_pod(c: CanvasItem, at: Vector2, radius: float, w: float) -> void:
	var tip := at + Vector2(0, -radius * 0.34)
	var tail := at + Vector2(0, radius * 0.16)
	c.draw_line(tail + Vector2(-radius * 0.07, 0), tip, AMBER, w * 0.75, true)
	c.draw_line(tail + Vector2(radius * 0.07, 0), tip, AMBER, w * 0.75, true)
	c.draw_line(tail + Vector2(-radius * 0.07, 0), tail + Vector2(radius * 0.07, 0), AMBER, w * 0.6, true)
	c.draw_line(tail, tail + Vector2(-radius * 0.14, radius * 0.1), Color(AMBER, 0.8), w * 0.45, true)
	c.draw_line(tail, tail + Vector2(radius * 0.14, radius * 0.1), Color(AMBER, 0.8), w * 0.45, true)


static func _drone_bay(c: CanvasItem, at: Vector2, radius: float, w: float) -> void:
	c.draw_arc(at, radius * 0.13, 0, TAU, 10, CYAN, w * 0.5, true)
	c.draw_polyline(PackedVector2Array([
		at + Vector2(0, -radius * 0.07),
		at + Vector2(-radius * 0.06, radius * 0.05),
		at + Vector2(radius * 0.06, radius * 0.05),
		at + Vector2(0, -radius * 0.07),
	]), CYAN, w * 0.4, true)


static func barrel_end(center: Vector2, radius: float) -> Vector2:
	return center + Vector2(0, -radius * 1.52)


static func muzzle_point(center: Vector2, radius: float) -> Vector2:
	# Just before the end of the barrel, where the shot leaves.
	return center + Vector2(0, -radius * 1.46)


static func draw_muzzle(c: CanvasItem, at: Vector2, radius: float, life: float) -> void:
	var alpha := clampf(life / 0.1, 0.0, 1.0)
	var burst := radius * 0.28
	c.draw_circle(at, burst * 0.28, Color(1.0, 0.95, 0.8, alpha))
	c.draw_arc(at, burst, 0, TAU, 14, Color(CYAN, alpha), maxf(1.2, radius * 0.045), true)
	for i in 6:
		var ang := TAU * float(i) / 6.0
		var dir := Vector2(cos(ang), sin(ang))
		c.draw_line(at + dir * burst * 0.2, at + dir * burst * 1.35, Color(AMBER, alpha), maxf(1.0, radius * 0.035), true)


static func weapon_icon(c: CanvasItem, center: Vector2, radius: float, kind: String, active: bool) -> void:
	var col := CYAN if active else Color(MUTED, 0.45)
	var w := maxf(1.0, radius * 0.09)
	c.draw_arc(center, radius, 0, TAU, 24, col, w, true)
	match kind:
		"rail":
			c.draw_line(center + Vector2(0, radius * 0.55), center + Vector2(0, -radius * 0.7), col, w, true)
			c.draw_line(center + Vector2(-radius * 0.16, radius * 0.2), center + Vector2(radius * 0.16, radius * 0.2), col, w * 0.6, true)
			c.draw_circle(center + Vector2(0, -radius * 0.7), radius * 0.08, col)
		"missile":
			var body := AMBER if active else col
			c.draw_polyline(PackedVector2Array([
				center + Vector2(0, -radius * 0.62),
				center + Vector2(radius * 0.16, -radius * 0.2),
				center + Vector2(radius * 0.16, radius * 0.28),
				center + Vector2(-radius * 0.16, radius * 0.28),
				center + Vector2(-radius * 0.16, -radius * 0.2),
				center + Vector2(0, -radius * 0.62),
			]), body, w, true)
			c.draw_line(center + Vector2(-radius * 0.16, radius * 0.05), center + Vector2(-radius * 0.38, radius * 0.32), body, w * 0.7, true)
			c.draw_line(center + Vector2(radius * 0.16, radius * 0.05), center + Vector2(radius * 0.38, radius * 0.32), body, w * 0.7, true)
		"laser":
			var beam := DANGER if active else col
			c.draw_line(center + Vector2(0, radius * 0.45), center + Vector2(0, -radius * 0.15), col, w, true)
			c.draw_line(center + Vector2(0, -radius * 0.15), center + Vector2(0, -radius * 0.7), beam, w * 0.7, true)
			c.draw_circle(center + Vector2(0, -radius * 0.15), radius * 0.1, beam)
		"tesla":
			var arc := AMBER if active else col
			c.draw_polyline(PackedVector2Array([
				center + Vector2(0, radius * 0.5),
				center + Vector2(-radius * 0.22, radius * 0.12),
				center + Vector2(radius * 0.18, -radius * 0.08),
				center + Vector2(-radius * 0.08, -radius * 0.28),
				center + Vector2(radius * 0.16, -radius * 0.58),
			]), arc, w, true)
			c.draw_circle(center + Vector2(-radius * 0.28, -radius * 0.42), radius * 0.06, arc)
		"drone":
			c.draw_polyline(PackedVector2Array([
				center + Vector2(0, -radius * 0.2),
				center + Vector2(-radius * 0.16, radius * 0.18),
				center + Vector2(radius * 0.16, radius * 0.18),
				center + Vector2(0, -radius * 0.2),
			]), col, w * 0.8, true)
			c.draw_arc(center + Vector2(-radius * 0.34, radius * 0.02), radius * 0.16, 0, TAU, 10, col, w * 0.7, true)
			c.draw_arc(center + Vector2(radius * 0.34, radius * 0.02), radius * 0.16, 0, TAU, 10, col, w * 0.7, true)
		"flame":
			var fire := DANGER if active else col
			c.draw_polyline(PackedVector2Array([
				center + Vector2(0, radius * 0.5),
				center + Vector2(-radius * 0.12, radius * 0.05),
				center + Vector2(0, -radius * 0.15),
				center + Vector2(radius * 0.12, radius * 0.05),
				center + Vector2(0, radius * 0.5),
			]), col, w, true)
			c.draw_arc(center + Vector2(0, -radius * 0.05), radius * 0.42, PI * 1.2, PI * 1.8, 8, fire, w, true)
		"ship":
			c.draw_polyline(PackedVector2Array([
				center + Vector2(0, -radius * 0.62),
				center + Vector2(radius * 0.46, radius * 0.42),
				center + Vector2(-radius * 0.46, radius * 0.42),
				center + Vector2(0, -radius * 0.62),
			]), col, w, true)
			c.draw_line(center + Vector2(0, radius * 0.08), center + Vector2(0, -radius * 0.28), col, w * 0.7, true)


static func icon_radius(kind: String, view_w: float) -> float:
	var key := kind if kind in _KINDS else "circle"
	var design := float(Balance.getv("hitbox." + key))
	return maxf(4.0, design * float(Balance.getv("hitbox.scale")) * ScreenFit.px(view_w, 1.0))


static func point_hits(kind: String, center: Vector2, radius: float, point: Vector2) -> bool:
	var d := point - center
	match kind:
		"square", "rect":
			var half := _box_half(kind, radius)
			return absf(d.x) <= half.x and absf(d.y) <= half.y
		"triangle":
			return _in_triangle(point, center, radius)
		"hex":
			return _in_hex(point, center, radius)
		"diamond":
			return _in_diamond(point, center, radius)
		"chevron":
			return _in_triangle_pts(point, _chev_points(center, radius))
		"cross":
			return _in_cross(point, center, radius)
		"mine":
			return d.length() <= radius * 0.85
		_:
			return d.length() <= radius


static func segment_hits(kind: String, center: Vector2, radius: float, a: Vector2, b: Vector2) -> bool:
	match kind:
		"square", "rect":
			return _segment_aabb(a, b, center, _box_half(kind, radius))
		"triangle":
			return _segment_poly(kind, center, radius, a, b, _tri_points(center, radius))
		"hex":
			return _segment_poly(kind, center, radius, a, b, _hex_points(center, radius))
		"diamond":
			return _segment_poly(kind, center, radius, a, b, _diamond_points(center, radius))
		"chevron":
			return _segment_poly(kind, center, radius, a, b, _chev_points(center, radius))
		"cross":
			var thick := radius * 0.34
			return _segment_aabb(a, b, center, Vector2(thick, radius)) or _segment_aabb(a, b, center, Vector2(radius, thick))
		"mine":
			return _segment_circle(a, b, center, radius * 0.85)
		_:
			return _segment_circle(a, b, center, radius)


static func circle_hits(kind: String, center: Vector2, radius: float, at: Vector2, extra: float) -> bool:
	if extra <= 0.01:
		return point_hits(kind, center, radius, at)
	match kind:
		"square", "rect":
			return _circle_aabb(at, extra, center, _box_half(kind, radius))
		"cross":
			var thick := radius * 0.34
			return _circle_aabb(at, extra, center, Vector2(thick, radius)) or _circle_aabb(at, extra, center, Vector2(radius, thick))
		"triangle":
			return _circle_poly(kind, center, radius, at, extra, _tri_points(center, radius))
		"hex":
			return _circle_poly(kind, center, radius, at, extra, _hex_points(center, radius))
		"diamond":
			return _circle_poly(kind, center, radius, at, extra, _diamond_points(center, radius))
		"chevron":
			return _circle_poly(kind, center, radius, at, extra, _chev_points(center, radius))
		"mine":
			return at.distance_squared_to(center) <= (radius * 0.85 + extra) * (radius * 0.85 + extra)
		_:
			return at.distance_squared_to(center) <= (radius + extra) * (radius + extra)


static func _segment_circle(a: Vector2, b: Vector2, center: Vector2, radius: float) -> bool:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return a.distance_squared_to(center) <= radius * radius
	var t := clampf((center - a).dot(ab) / len2, 0.0, 1.0)
	return a.lerp(b, t).distance_squared_to(center) <= radius * radius


static func _segment_aabb(a: Vector2, b: Vector2, center: Vector2, half: Vector2) -> bool:
	var span: Array = [0.0, 1.0]
	var minp := center - half
	var maxp := center + half
	var d := b - a
	if not _slab(a.x, d.x, minp.x, maxp.x, span):
		return false
	if not _slab(a.y, d.y, minp.y, maxp.y, span):
		return false
	return true


static func _slab(p: float, dd: float, mn: float, mx: float, span: Array) -> bool:
	var t0: float = span[0]
	var t1: float = span[1]
	if absf(dd) < 0.0000001:
		if p < mn or p > mx:
			return false
	else:
		var inv := 1.0 / dd
		var ta := (mn - p) * inv
		var tb := (mx - p) * inv
		if ta > tb:
			var swap := ta
			ta = tb
			tb = swap
		t0 = maxf(t0, ta)
		t1 = minf(t1, tb)
		if t0 > t1:
			return false
	span[0] = t0
	span[1] = t1
	return true


static func _segment_poly(kind: String, center: Vector2, radius: float, a: Vector2, b: Vector2, pts: PackedVector2Array) -> bool:
	if point_hits(kind, center, radius, a) or point_hits(kind, center, radius, b):
		return true
	var count := pts.size()
	if count > 1 and pts[0].distance_squared_to(pts[count - 1]) < 0.01:
		count -= 1
	for i in count:
		var j := (i + 1) % count
		if _segments_touch(a, b, pts[i], pts[j]):
			return true
	return false


static func _segments_touch(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var o1 := _orient(a, b, c)
	var o2 := _orient(a, b, d)
	var o3 := _orient(c, d, a)
	var o4 := _orient(c, d, b)
	if o1 * o2 < 0.0 and o3 * o4 < 0.0:
		return true
	if absf(o1) < 0.0001 and _on_seg(c, a, b):
		return true
	if absf(o2) < 0.0001 and _on_seg(d, a, b):
		return true
	if absf(o3) < 0.0001 and _on_seg(a, c, d):
		return true
	if absf(o4) < 0.0001 and _on_seg(b, c, d):
		return true
	return false


static func _orient(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)


static func _on_seg(p: Vector2, a: Vector2, b: Vector2) -> bool:
	return p.x >= minf(a.x, b.x) - 0.01 and p.x <= maxf(a.x, b.x) + 0.01 and p.y >= minf(a.y, b.y) - 0.01 and p.y <= maxf(a.y, b.y) + 0.01


static func _circle_aabb(at: Vector2, extra: float, center: Vector2, half: Vector2) -> bool:
	var d := at - center
	var cx := clampf(d.x, -half.x, half.x)
	var cy := clampf(d.y, -half.y, half.y)
	return Vector2(d.x - cx, d.y - cy).length_squared() <= extra * extra


static func _circle_poly(kind: String, center: Vector2, radius: float, at: Vector2, extra: float, pts: PackedVector2Array) -> bool:
	if point_hits(kind, center, radius, at):
		return true
	var count := pts.size()
	if count > 1 and pts[0].distance_squared_to(pts[count - 1]) < 0.01:
		count -= 1
	var extra2 := extra * extra
	for i in count:
		var j := (i + 1) % count
		if _dist2_to_seg(at, pts[i], pts[j]) <= extra2:
			return true
	return false


static func _dist2_to_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return p.distance_squared_to(a)
	var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_squared_to(a.lerp(b, t))


static func shape_bottom(kind: String, radius: float) -> float:
	return _box_half(kind, radius).y


static func draw_hitbox(c: CanvasItem, kind: String, center: Vector2, radius: float) -> void:
	var col := Color(1, 1, 1, 0.92)
	var w := maxf(1.25, radius * 0.08)
	match kind:
		"square", "rect":
			var half := _box_half(kind, radius)
			c.draw_rect(Rect2(center - half, half * 2.0), col, false, w)
		"triangle":
			c.draw_polyline(_tri_points(center, radius), col, w, true)
		"hex":
			c.draw_polyline(_hex_points(center, radius), col, w, true)
		"diamond":
			c.draw_polyline(_diamond_points(center, radius), col, w, true)
		"chevron":
			c.draw_polyline(_chev_points(center, radius), col, w, true)
		"cross":
			_draw_cross_box(c, center, radius, col, w)
		"mine":
			c.draw_arc(center, radius * 0.85, 0, TAU, 20, col, w, true)
		_:
			c.draw_arc(center, radius, 0, TAU, 24, col, w, true)


static func _box_half(kind: String, radius: float) -> Vector2:
	if kind == "rect":
		return Vector2(radius * 1.45, radius * 0.62)
	return Vector2(radius, radius)


static func _tri_points(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, radius),
		center + Vector2(-radius, -radius * 0.75),
		center + Vector2(radius, -radius * 0.75),
		center + Vector2(0, radius),
	])


static func _box_points(center: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(-half.x, -half.y),
		center + Vector2(half.x, -half.y),
		center + Vector2(half.x, half.y),
		center + Vector2(-half.x, half.y),
		center + Vector2(-half.x, -half.y),
	])


static func _hex_points(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 7:
		var ang := -PI * 0.5 + TAU * float(i) / 6.0
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	return pts


static func _diamond_points(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -radius),
		center + Vector2(radius, 0),
		center + Vector2(0, radius),
		center + Vector2(-radius, 0),
		center + Vector2(0, -radius),
	])


static func _in_diamond(point: Vector2, center: Vector2, radius: float) -> bool:
	var d := point - center
	return absf(d.x) / maxf(radius, 0.001) + absf(d.y) / maxf(radius, 0.001) <= 1.0


static func _chev_points(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, radius * 0.95),
		center + Vector2(-radius * 1.15, -radius * 0.45),
		center + Vector2(radius * 1.15, -radius * 0.45),
		center + Vector2(0, radius * 0.95),
	])


static func _in_triangle_pts(point: Vector2, pts: PackedVector2Array) -> bool:
	return _tri_side(point, pts[0], pts[1], pts[2]) and _tri_side(point, pts[1], pts[2], pts[0]) and _tri_side(point, pts[2], pts[0], pts[1])


static func _in_cross(point: Vector2, center: Vector2, radius: float) -> bool:
	var d := point - center
	var thick := radius * 0.34
	return (absf(d.x) <= thick and absf(d.y) <= radius) or (absf(d.y) <= thick and absf(d.x) <= radius)


static func _draw_cross_box(c: CanvasItem, center: Vector2, radius: float, col: Color, w: float) -> void:
	var thick := radius * 0.34
	c.draw_rect(Rect2(center + Vector2(-thick, -radius), Vector2(thick * 2.0, radius * 2.0)), col, false, w)
	c.draw_rect(Rect2(center + Vector2(-radius, -thick), Vector2(radius * 2.0, thick * 2.0)), col, false, w)


static func _in_hex(point: Vector2, center: Vector2, radius: float) -> bool:
	var d := point - center
	var ax := absf(d.x)
	var ay := absf(d.y)
	if ax > radius * 0.86602540378:
		return false
	return ay + ax / 1.73205080757 <= radius


static func _in_triangle(point: Vector2, center: Vector2, radius: float) -> bool:
	var pts := _tri_points(center, radius)
	return _tri_side(point, pts[0], pts[1], pts[2]) and _tri_side(point, pts[1], pts[2], pts[0]) and _tri_side(point, pts[2], pts[0], pts[1])


static func _tri_side(point: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var ab := b - a
	var cross_p := ab.x * (point.y - a.y) - ab.y * (point.x - a.x)
	var cross_c := ab.x * (c.y - a.y) - ab.y * (c.x - a.x)
	return cross_p * cross_c >= 0.0


static func draw_enemy(c: CanvasItem, kind: String, center: Vector2, radius: float, color: Color) -> void:
	var w := maxf(1.25, radius * 0.09)
	var dim := Color(color, 0.55)
	match kind:
		"square":
			var half := _box_half(kind, radius)
			c.draw_polyline(_box_points(center, half), color, w, true)
			c.draw_polyline(_box_points(center, half * 0.58), dim, w * 0.65, true)
			c.draw_line(center + Vector2(-half.x * 0.58, 0), center + Vector2(half.x * 0.58, 0), dim, w * 0.45, true)
		"rect":
			var half := _box_half(kind, radius)
			c.draw_polyline(_box_points(center, half), color, w, true)
			c.draw_line(center + Vector2(-half.x, -half.y * 0.35), center + Vector2(half.x, -half.y * 0.35), dim, w * 0.5, true)
			c.draw_line(center + Vector2(-half.x * 0.35, half.y), center + Vector2(-half.x * 0.35, half.y + radius * 0.35), color, w * 0.6, true)
			c.draw_line(center + Vector2(half.x * 0.35, half.y), center + Vector2(half.x * 0.35, half.y + radius * 0.35), color, w * 0.6, true)
		"triangle":
			c.draw_polyline(_tri_points(center, radius), color, w, true)
			c.draw_polyline(_tri_points(center + Vector2(0, radius * 0.08), radius * 0.48), dim, w * 0.6, true)
		"hex":
			c.draw_polyline(_hex_points(center, radius), color, w, true)
			c.draw_polyline(_hex_points(center, radius * 0.62), color, w * 0.7, true)
			c.draw_polyline(_hex_points(center, radius * 0.28), dim, w * 0.55, true)
			for i in 3:
				var ang := -PI * 0.5 + TAU * float(i) / 3.0
				c.draw_line(center, center + Vector2(cos(ang), sin(ang)) * radius * 0.62, dim, w * 0.4, true)
		"diamond":
			c.draw_polyline(_diamond_points(center, radius), color, w, true)
			c.draw_polyline(_diamond_points(center, radius * 0.5), dim, w * 0.6, true)
		"chevron":
			c.draw_polyline(_chev_points(center, radius), color, w, true)
			c.draw_polyline(_chev_points(center + Vector2(0, -radius * 0.18), radius * 0.55), dim, w * 0.6, true)
		"cross":
			c.draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), color, w, true)
			c.draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), color, w, true)
			c.draw_line(center + Vector2(0, -radius * 0.45), center + Vector2(0, radius * 0.45), dim, w * 0.45, true)
		"mine":
			c.draw_arc(center, radius * 0.72, 0, TAU, 18, color, w, true)
			c.draw_line(center + Vector2(-radius * 0.38, -radius * 0.38), center + Vector2(radius * 0.38, radius * 0.38), color, w * 0.7, true)
			c.draw_line(center + Vector2(radius * 0.38, -radius * 0.38), center + Vector2(-radius * 0.38, radius * 0.38), color, w * 0.7, true)
		_:
			c.draw_arc(center, radius, 0, TAU, 24, color, w, true)
			c.draw_arc(center, radius * 0.58, 0, TAU, 16, dim, w * 0.6, true)
			c.draw_line(center + Vector2(0, radius * 0.15), center + Vector2(0, radius * 0.95), color, w * 0.55, true)
			c.draw_line(center + Vector2(-radius * 0.35, radius * 0.2), center + Vector2(radius * 0.35, radius * 0.2), dim, w * 0.4, true)
