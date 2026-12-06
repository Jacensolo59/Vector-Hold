extends RefCounted
## Match combos. The player brings exactly four. A combo enters the draft only
## after both listed upgrades are maxed.

static func all() -> Array:
	return [
		{"id": "skewer", "title": "SKEWER", "detail": "A ship a piercing rail hit takes the next missile at full center damage. That missile splits toward the other ships that bolt hit.", "a": "rail_pierce", "b": "missile_split", "left": "rail", "right": "missile"},
		{"id": "live", "title": "LIVE WIRE", "detail": "A static jump stuns for a short beat. Conductive then applies to that stun.", "a": "rail_static", "b": "tesla_conductive", "left": "rail", "right": "tesla"},
		{"id": "cook", "title": "COOK-OFF", "detail": "A kill inside the flame cone bursts like a laser detonation. The burst does not chain.", "a": "laser_explode", "b": "flame_damage", "left": "laser", "right": "flame"},
		{"id": "relay", "title": "RELAY", "detail": "The laser bounce prefers a ship the tesla has stunned, so Conductive can apply.", "a": "laser_reflect", "b": "tesla_targets", "left": "laser", "right": "tesla"},
		{"id": "wing", "title": "WING SPLIT", "detail": "Each drone missile splits once into one smaller missile. That one does not split again.", "a": "drone_missiles", "b": "missile_split", "left": "drone", "right": "missile"},
		{"id": "wash", "title": "WASH", "detail": "A missile that explodes inside the flame cone deals center damage to every ship already in the cone.", "a": "flame_width", "b": "missile_aoe", "left": "flame", "right": "missile"},
		{"id": "brand", "title": "BRAND", "detail": "A rail hit marks that ship for 2 seconds. The laser ticks twice as often on a marked ship.", "a": "rail_damage", "b": "laser_rate", "left": "rail", "right": "laser"},
		{"id": "cracked", "title": "CRACKED PLATE", "detail": "The next missile treats the ship the rail just hit as the center of the blast.", "a": "rail_damage", "b": "missile_aoe", "left": "rail", "right": "missile"},
		{"id": "hot", "title": "HOT CAGE", "detail": "A stun that lands inside the flame cone causes one extra flame tick on that ship.", "a": "tesla_damage", "b": "flame_damage", "left": "tesla", "right": "flame"},
		{"id": "painted", "title": "PAINTED RELOAD", "detail": "While any ship is inside the flame cone, missile reload runs 20% faster.", "a": "missile_reload", "b": "flame_range", "left": "missile", "right": "flame"},
		{"id": "escort", "title": "ESCORT LINE", "detail": "Drones hold the edges of the flame cone and only shoot ships inside it.", "a": "drone_count", "b": "flame_range", "left": "drone", "right": "flame"},
		{"id": "mirror", "title": "MIRROR", "detail": "When the laser bounces, one drone fires once at that ship.", "a": "drone_damage", "b": "laser_reflect", "left": "drone", "right": "laser"},
	]


static func get_spec(id: String) -> Dictionary:
	for spec in all():
		if str(spec["id"]) == id:
			return spec
	return {}
