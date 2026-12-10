extends RefCounted
## Match combos. The player brings exactly four. A combo enters the draft only
## after both listed upgrades are maxed.

static func all() -> Array:
	return [
		{"id": "skewer", "title": "SKEWER", "detail": "A ship a piercing rail hit takes the next missile at full center damage. That missile splits toward the other ships that bolt hit.", "a": "rail_pierce", "b": "missile_split", "left": "rail", "right": "missile"},
		{"id": "live", "title": "LIVE WIRE", "detail": "A static jump stuns for a short beat. Conductive then applies to that stun.", "a": "rail_static", "b": "tesla_conductive", "left": "rail", "right": "tesla"},
		{"id": "cook", "title": "COOK-OFF", "detail": "A kill inside a pulse wave bursts like a laser detonation. The burst does not chain.", "a": "laser_explode", "b": "pulse_damage", "left": "laser", "right": "pulse"},
		{"id": "relay", "title": "RELAY", "detail": "The laser bounce prefers a ship the tesla has stunned, so Conductive can apply.", "a": "laser_reflect", "b": "tesla_targets", "left": "laser", "right": "tesla"},
		{"id": "wing", "title": "WING SPLIT", "detail": "Each drone missile splits once into one smaller missile. That one does not split again.", "a": "drone_missiles", "b": "missile_split", "left": "drone", "right": "missile"},
		{"id": "wash", "title": "WASH", "detail": "A missile that explodes inside a pulse wave deals center damage to every ship in that wave.", "a": "pulse_length", "b": "missile_aoe", "left": "pulse", "right": "missile"},
		{"id": "brand", "title": "BRAND", "detail": "A rail hit marks that ship for 2 seconds. The laser ticks twice as often on a marked ship.", "a": "rail_damage", "b": "laser_rate", "left": "rail", "right": "laser"},
		{"id": "cracked", "title": "CRACKED PLATE", "detail": "The next missile treats the ship the rail just hit as the center of the blast.", "a": "rail_damage", "b": "missile_aoe", "left": "rail", "right": "missile"},
		{"id": "hot", "title": "HOT CAGE", "detail": "A stun that lands inside a pulse wave deals the pulse damage once more.", "a": "tesla_damage", "b": "pulse_damage", "left": "tesla", "right": "pulse"},
		{"id": "painted", "title": "PAINTED RELOAD", "detail": "While any ship is inside a pulse wave, missile reload runs 20% faster.", "a": "missile_reload", "b": "pulse_length", "left": "missile", "right": "pulse"},
		{"id": "escort", "title": "ESCORT LINE", "detail": "Drones hold the side edges of the pulse wave and only shoot ships inside it.", "a": "drone_count", "b": "pulse_length", "left": "drone", "right": "pulse"},
		{"id": "mirror", "title": "MIRROR", "detail": "When the laser bounces, one drone fires once at that ship.", "a": "drone_damage", "b": "laser_reflect", "left": "drone", "right": "laser"},
	]


static func get_spec(id: String) -> Dictionary:
	for spec in all():
		if str(spec["id"]) == id:
			return spec
	return {}
