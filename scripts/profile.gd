extends Node
## Meta progress between matches: gold, act level, research. Saved at user://profile.json.

const Formulas = preload("res://scripts/formulas.gd")
const Achievements = preload("res://scripts/achievements.gd")
const Combos = preload("res://scripts/combos.gd")

var gold: float = 0.0
var act_xp_total: float = 0.0
var research: Dictionary = {}
var sfx_volume: float = 0.7
var music_volume: float = 0.4
var shake: bool = true
var resolution: String = "auto"
var aim: Dictionary = {}
var best_round: int = 0
var intro_seen: bool = false
var balance_epoch: int = 2
var feats: Dictionary = {}
var feat_points: int = 0
var life_kills: Dictionary = {}
var life_damage: Dictionary = {}
var life_gold: float = 0.0
var rail_only_round: int = 0
var fitted_all: bool = false
var scraped: bool = false
var recent_feats: Array = []
var combos: Array = []
var callsign: String = "Pilot"
var pilot_id: String = ""
var alliance_tag: String = ""
var avatar: int = 0
var referral_code: String = ""
var score_total: float = 0.0
var runs: Array = []
var event_loadout: bool = false

var act_level: int = 1
var act_into: float = 0.0
var act_need: float = 1.0


func _ready() -> void:
	_load()
	_recompute_act()
	sync_feats()


func weapon_unlocked(id: String) -> bool:
	if event_loadout and id in ["rail", "missile", "laser", "tesla", "drone", "pulse"]:
		return true
	if id == "rail":
		return true
	return act_level >= int(Balance.getv("unlock." + id))


func ensure_pilot() -> void:
	if pilot_id != "":
		return
	pilot_id = "%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]
	save()


func ensure_referral() -> void:
	if _referral_ok(referral_code):
		return
	var out := ""
	for _i in 15:
		out += str(randi() % 10)
	referral_code = out
	save()


func _referral_ok(code: String) -> bool:
	if code.length() != 15:
		return false
	for i in code.length():
		var ch := code.substr(i, 1)
		if ch < "0" or ch > "9":
			return false
	return true


func avatar_path() -> String:
	return "res://avatars/pilot_%02d.jpg" % clampi(avatar, 0, 5)


func set_avatar(index: int) -> void:
	avatar = clampi(index, 0, 5)
	save()


func set_callsign(raw: String) -> void:
	var sign := Alliances.clean_text(raw, Alliances.CALLSIGN_MAX)
	callsign = sign if sign != "" else "Pilot"
	save()
	if alliance_tag != "":
		Alliances.sync_self()


func research_rank(track: String) -> int:
	if event_loadout:
		return research_cap(track)
	return int(research.get(track, 0))


func research_cap(track: String) -> int:
	var caps := {
		"rail_pen": "research.pen_cap",
		"missile_edge": "research.edge_cap",
		"rail_overcharge": "research.overcharge_cap",
		"rail_crit": "research.crit_cap",
		"rail_crit_dmg": "research.critdmg_cap",
		"missile_fuel": "research.fuel_cap",
		"missile_thrust": "research.thrust_cap",
		"missile_salvo": "research.salvo_cap",
		"laser_focus": "research.focus_cap",
		"tesla_grip": "research.grip_cap",
		"drone_wing": "research.wing_cap",
		"pulse_length": "research.length_cap",
		"pulse_drag": "research.drag_cap",
		"hull": "research.plate_cap",
		"salvage": "research.salvage_cap",
		"ship_hull": "research.bulk_cap",
		"ship_armor": "research.armor_cap",
		"ship_ward": "research.ward_cap",
	}
	if caps.has(track):
		return int(Balance.getv(str(caps[track])))
	return int(Balance.getv("research.damage_cap"))


func research_cost(track: String) -> int:
	var rank := research_rank(track)
	var start := "research.damage_start"
	var inc := "research.damage_inc"
	var band_inc := "research.damage_band_inc"
	var band := "research.damage_band"
	if track == "rail_pen":
		start = "research.pen_start"
		inc = "research.pen_inc"
		band_inc = "research.pen_band_inc"
		band = "research.pen_band"
	elif track == "missile_thrust":
		start = "research.thrust_start"
		inc = "research.thrust_inc"
		band_inc = "research.thrust_band_inc"
		band = "research.thrust_band"
	elif track == "missile_salvo":
		start = "research.salvo_start"
		inc = "research.salvo_inc"
		band_inc = "research.salvo_band_inc"
		band = "research.salvo_band"
	else:
		var starts := {
			"missile_edge": "research.edge_start",
			"rail_overcharge": "research.overcharge_start",
			"rail_crit": "research.crit_start",
			"rail_crit_dmg": "research.critdmg_start",
			"missile_fuel": "research.fuel_start",
			"laser_focus": "research.focus_start",
			"tesla_grip": "research.grip_start",
			"drone_wing": "research.wing_start",
			"pulse_length": "research.length_start",
			"pulse_drag": "research.drag_start",
			"hull": "research.plate_start",
			"salvage": "research.salvage_start",
			"ship_hull": "research.bulk_start",
			"ship_armor": "research.armor_start",
			"ship_ward": "research.ward_start",
		}
		if starts.has(track):
			start = str(starts[track])
	return Formulas.research_cost(
		float(Balance.getv(start)),
		float(Balance.getv(inc)),
		float(Balance.getv(band_inc)),
		int(Balance.getv(band)),
		rank
	)


func track_unlocked(track: String) -> bool:
	match track:
		"rail", "rail_pen", "rail_overcharge", "rail_crit", "rail_crit_dmg", "hull", "salvage", "ship_hull", "ship_armor", "ship_ward":
			return true
		"missile", "missile_edge", "missile_fuel", "missile_thrust", "missile_salvo":
			return weapon_unlocked("missile")
		"laser", "laser_focus":
			return weapon_unlocked("laser")
		"tesla", "tesla_grip":
			return weapon_unlocked("tesla")
		"drone", "drone_wing":
			return weapon_unlocked("drone")
		"pulse", "pulse_length", "pulse_drag":
			return weapon_unlocked("pulse")
	return false


func can_buy(track: String) -> bool:
	if not track_unlocked(track):
		return false
	if research_rank(track) >= research_cap(track):
		return false
	return gold >= float(research_cost(track))


func buy(track: String) -> bool:
	if not can_buy(track):
		return false
	gold -= float(research_cost(track))
	research[track] = research_rank(track) + 1
	save()
	sync_feats()
	return true


func add_gold(amount: float) -> void:
	if amount > 0.0:
		life_gold += amount
	gold = maxf(0.0, gold + amount)
	save()
	sync_feats()


func add_act_xp(amount: float) -> void:
	act_xp_total += maxf(0.0, amount)
	_recompute_act()
	save()
	sync_feats()


func note_round(round_num: int) -> void:
	if round_num > best_round:
		best_round = round_num
		save()
		sync_feats()


func mark_intro() -> void:
	intro_seen = true
	save()


func damage_multiplier(weapon_id: String) -> float:
	return 1.0 + float(Balance.getv("research.damage_per")) * float(research_rank(weapon_id))


func rail_pen() -> float:
	return float(Balance.getv("research.pen_per")) * float(research_rank("rail_pen"))


func aim_for(weapon_id: String) -> String:
	var fallback := "threat"
	match weapon_id:
		"missile":
			fallback = "strongest"
		"drone":
			fallback = "closest"
		"pulse":
			fallback = "threat"
	var stored := str(aim.get(weapon_id, fallback))
	if stored in ["closest", "furthest", "weakest", "strongest", "first", "threat", "cone"]:
		return stored
	return fallback


func set_aim(weapon_id: String, mode: String) -> void:
	if mode not in ["closest", "furthest", "weakest", "strongest", "first", "threat"]:
		return
	aim[weapon_id] = mode
	save()


func missile_edge() -> float:
	return Formulas.edge_multiplier(
		float(Balance.getv("research.edge_base")),
		float(Balance.getv("research.edge_per")),
		research_rank("missile_edge")
	)


func rail_speed_mult() -> float:
	return 1.0 + float(Balance.getv("research.overcharge_speed")) * float(research_rank("rail_overcharge"))


func rail_lead() -> float:
	return float(Balance.getv("research.lead_base")) + float(Balance.getv("research.overcharge_lead")) * float(research_rank("rail_overcharge"))


func rail_crit_chance() -> float:
	var chance := float(Balance.getv("research.crit_per")) * float(research_rank("rail_crit"))
	return clampf(chance, 0.0, float(Balance.getv("research.crit_max")))


func rail_crit_mult() -> float:
	var mult := float(Balance.getv("research.critdmg_base")) + float(Balance.getv("research.critdmg_per")) * float(research_rank("rail_crit_dmg"))
	return minf(mult, float(Balance.getv("research.critdmg_max")))


func missile_reach() -> float:
	var reach := float(Balance.getv("missile.range")) + float(Balance.getv("research.fuel_per")) * float(research_rank("missile_fuel"))
	return minf(reach, float(Balance.getv("research.fuel_max")))


func missile_speed() -> float:
	return float(Balance.getv("missile.speed")) + float(Balance.getv("research.thrust_per")) * float(research_rank("missile_thrust"))


func missile_count() -> int:
	var count := 1 + int(Balance.getv("research.salvo_per")) * research_rank("missile_salvo")
	return mini(count, int(Balance.getv("research.salvo_max")))


func laser_shred() -> float:
	var cap := float(Balance.getv("laser.shred_cap")) + float(Balance.getv("research.focus_per")) * float(research_rank("laser_focus"))
	return minf(cap, float(Balance.getv("research.focus_max")))


func tesla_stun() -> float:
	var stun := float(Balance.getv("tesla.stun")) + float(Balance.getv("research.grip_per")) * float(research_rank("tesla_grip"))
	return minf(stun, float(Balance.getv("research.grip_max")))


func drone_hull() -> float:
	return float(Balance.getv("drone.hp")) + float(Balance.getv("research.wing_hull")) * float(research_rank("drone_wing"))


func drone_defense() -> float:
	return float(Balance.getv("drone.defense")) + float(Balance.getv("research.wing_def")) * float(research_rank("drone_wing"))


func pulse_length_bonus() -> float:
	return float(Balance.getv("research.length_per")) * float(research_rank("pulse_length"))


func pulse_drag_bonus() -> float:
	return float(Balance.getv("research.drag_per")) * float(research_rank("pulse_drag"))


func plate_hull() -> float:
	return float(Balance.getv("research.plate_hull")) * float(research_rank("hull"))


func plate_defense() -> float:
	return float(Balance.getv("research.plate_def")) * float(research_rank("hull"))


func salvage_bonus() -> float:
	return float(Balance.getv("research.salvage_per")) * float(research_rank("salvage"))


func ship_hull() -> float:
	return float(Balance.getv("research.bulk_per")) * float(research_rank("ship_hull"))


func ship_armor() -> float:
	return float(Balance.getv("research.armor_per")) * float(research_rank("ship_armor"))


func damage_reduction() -> float:
	var reduction := float(Balance.getv("research.ward_per")) * float(research_rank("ship_ward"))
	return clampf(reduction, 0.0, float(Balance.getv("research.ward_max")))


func act_ratio() -> float:
	return clampf(act_into / maxf(act_need, 1.0), 0.0, 1.0)


func act_line() -> String:
	return "ACT %02d   %s / %s XP" % [act_level, _grouped(int(floor(act_into))), _grouped(int(ceil(act_need)))]


func act_title() -> String:
	match _lore_index():
		1: return "OUTER DARK"
		2: return "THE PICKET"
		3: return "THE BELT"
		4: return "CHARGED SPACE"
		5: return "THE WING"
		6: return "INNER BURN"
		7: return "THE APPROACHES"
		8: return "HARBOR LIGHT"
		9: return "THE DOOR"
		10: return "THE SIGNAL"
		_: return "LAST LANE"


func act_lore() -> String:
	match _lore_index():
		1:
			return "The outer dark took everyone who left with you. You point the hull at the only heading left. Home is a planet on the far side of the galaxy."
		2:
			return "Their first patrol line stands across the lane. You go through it. The other way is even farther from home."
		3:
			return "A belt of stone and dead ships. You keep the same heading. Home is still a name, not a light."
		4:
			return "The storms here are not weather. You ride the current because it runs the way you are going. They notice, and they come."
		5:
			return "Something falls in beside you and does not turn back. It is not a rescue. The lane is no longer only you."
		6:
			return "You are in the hot middle of their sky, and your own world is still a galaxy away. You do not slow down."
		7:
			return "You know their lanes now. You took that the hard way. They are still between you and the far side."
		8:
			return "For the first time home is on the scope. A pale point past everything they hold. The last stretch does not open itself."
		9:
			return "You can see the world. Every ship you stop is one that does not stand in the door."
		10:
			return "Home answers. A light from the planet. The space in front of that answer is still theirs."
		_:
			return "The light is steady. You hold until the lane in front of your world is empty. It does not stay empty."


func _lore_index() -> int:
	if act_level <= 8:
		return maxi(act_level, 1)
	return 9 + (act_level - 9) % 3


func _grouped(n: int) -> String:
	var text := str(maxi(n, 0))
	var out := ""
	var count := 0
	for i in range(text.length() - 1, -1, -1):
		if count == 3:
			out = "," + out
			count = 0
		out = text[i] + out
		count += 1
	return out


func next_unlock_label() -> String:
	var order: Array = [
		["missile", "Missiles"],
		["laser", "Laser"],
		["tesla", "Tesla"],
		["drone", "Drones"],
		["pulse", "Pulse cannon"],
	]
	for entry in order:
		if not weapon_unlocked(entry[0]):
			return "Next unlock: %s (act %d)" % [entry[1], int(Balance.getv("unlock." + entry[0]))]
	return "All weapons online"


func mastery_label() -> String:
	var steps := maxi(act_level - 1, 0)
	var hull := int(round(float(Balance.getv("player.hull_per_act")) * float(steps)))
	var defense := int(round(float(Balance.getv("player.defense_per_act")) * float(steps)))
	if steps <= 0:
		return "Each act adds hull and defense to every future run."
	return "Act mastery +%d hull, +%d defense." % [hull, defense]


func research_total() -> int:
	var total := 0
	for track in research:
		total += int(research[track])
	return total


func life_kill_total() -> int:
	var total := 0
	for kind in life_kills:
		total += int(life_kills[kind])
	return total


func hostile_bonus(kind: String) -> float:
	return Formulas.hostile_bonus(int(life_kills.get(kind, 0)), kind)


func toggle_combo(id: String) -> void:
	if combos.has(id):
		combos.erase(id)
	elif combos.size() < 4:
		combos.append(id)
	save()


func record_run(report: Dictionary) -> void:
	var kills: Dictionary = report.get("kills", {})
	for kind in kills:
		life_kills[str(kind)] = int(life_kills.get(kind, 0)) + int(kills[kind])
	var damage: Dictionary = report.get("damage", {})
	for weapon in damage:
		life_damage[str(weapon)] = float(life_damage.get(weapon, 0.0)) + float(damage[weapon])
	if bool(report.get("rail_only", false)):
		rail_only_round = maxi(rail_only_round, int(report.get("round", 0)))
	if bool(report.get("full_fit", false)):
		fitted_all = true
	if bool(report.get("low_hull", false)):
		scraped = true
	var score := _score_of(kills)
	score_total = snappedf(score_total + score, 0.01)
	runs.append({
		"round": int(report.get("round", 0)),
		"level": int(report.get("level", 1)),
		"kills_n": int(report.get("kills_n", 0)),
		"gold": int(report.get("gold", 0)),
		"hull_lost": int(report.get("hull_lost", 0)),
		"score": score,
		"kills": kills.duplicate(),
		"damage": damage.duplicate(),
	})
	runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if float(a.get("score", 0.0)) == float(b.get("score", 0.0)):
			return int(a.get("round", 0)) > int(b.get("round", 0))
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	if runs.size() > 10:
		runs.resize(10)
	save()
	sync_feats()


func _score_of(kills: Dictionary) -> float:
	var total := 0.0
	for kind in kills:
		total += Formulas.hostile_score(str(kind)) * float(kills[kind])
	return snappedf(total, 0.01)


func sync_feats() -> void:
	var fresh: Array = []
	for spec in Achievements.all():
		var id := str(spec["id"])
		if bool(feats.get(id, false)):
			continue
		if Achievements.met(spec):
			feats[id] = true
			fresh.append(spec)
	var total := 0
	for spec in Achievements.all():
		if bool(feats.get(str(spec["id"]), false)):
			total += int(spec["points"])
	feat_points = total
	if not fresh.is_empty():
		recent_feats.append_array(fresh)
		save()


func reset_progress() -> void:
	gold = 0.0
	act_xp_total = 0.0
	research = {}
	best_round = 0
	intro_seen = false
	feats = {}
	feat_points = 0
	life_kills = {}
	life_damage = {}
	life_gold = 0.0
	rail_only_round = 0
	fitted_all = false
	scraped = false
	recent_feats = []
	score_total = 0.0
	runs = []
	_recompute_act()
	save()


func save() -> void:
	var payload := {
		"gold": gold,
		"act_xp_total": act_xp_total,
		"research": research,
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"shake": shake,
		"resolution": resolution,
		"aim": aim,
		"best_round": best_round,
		"intro_seen": intro_seen,
		"balance_epoch": balance_epoch,
		"feats": feats,
		"feat_points": feat_points,
		"life_kills": life_kills,
		"life_damage": life_damage,
		"life_gold": life_gold,
		"rail_only_round": rail_only_round,
		"fitted_all": fitted_all,
		"scraped": scraped,
		"combos": combos,
		"callsign": callsign,
		"pilot_id": pilot_id,
		"alliance_tag": alliance_tag,
		"avatar": avatar,
		"referral_code": referral_code,
		"score_total": score_total,
		"runs": runs,
	}
	var file := FileAccess.open("user://profile.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))


func _load() -> void:
	if not FileAccess.file_exists("user://profile.json"):
		return
	var file := FileAccess.open("user://profile.json", FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	gold = float(parsed.get("gold", 0))
	act_xp_total = float(parsed.get("act_xp_total", 0))
	sfx_volume = clampf(float(parsed.get("sfx_volume", 0.7)), 0.0, 1.0)
	music_volume = clampf(float(parsed.get("music_volume", 0.4)), 0.0, 1.0)
	shake = bool(parsed.get("shake", true))
	resolution = str(parsed.get("resolution", "auto"))
	var stored_aim = parsed.get("aim", {})
	if typeof(stored_aim) == TYPE_DICTIONARY:
		aim = stored_aim
	best_round = int(parsed.get("best_round", 0))
	intro_seen = bool(parsed.get("intro_seen", false))
	life_gold = float(parsed.get("life_gold", 0))
	rail_only_round = int(parsed.get("rail_only_round", 0))
	fitted_all = bool(parsed.get("fitted_all", false))
	scraped = bool(parsed.get("scraped", false))
	var stored_combos = parsed.get("combos", [])
	if typeof(stored_combos) == TYPE_ARRAY:
		combos = stored_combos
	callsign = str(parsed.get("callsign", "Pilot"))
	pilot_id = str(parsed.get("pilot_id", ""))
	alliance_tag = str(parsed.get("alliance_tag", ""))
	avatar = clampi(int(parsed.get("avatar", 0)), 0, 5)
	referral_code = str(parsed.get("referral_code", ""))
	score_total = float(parsed.get("score_total", 0.0))
	runs = []
	var stored_runs = parsed.get("runs", [])
	if typeof(stored_runs) == TYPE_ARRAY:
		for item in stored_runs:
			if typeof(item) == TYPE_DICTIONARY:
				runs.append(item)
		if runs.size() > 10:
			runs.resize(10)
	var stored_feats = parsed.get("feats", {})
	if typeof(stored_feats) == TYPE_DICTIONARY:
		feats = stored_feats
	var stored_kills = parsed.get("life_kills", {})
	if typeof(stored_kills) == TYPE_DICTIONARY:
		life_kills = stored_kills
	if score_total <= 0.0 and not life_kills.is_empty():
		score_total = _score_of(life_kills)
	var stored_damage = parsed.get("life_damage", {})
	if typeof(stored_damage) == TYPE_DICTIONARY:
		life_damage = stored_damage
	var epoch := int(parsed.get("balance_epoch", 0))
	if epoch < 2 and act_xp_total > 0.0:
		# 1.0.29 stretched the act curve. Scale stored XP once so an old act
		# level does not collapse back to act 1.
		act_xp_total *= 900.0
	balance_epoch = 2
	var stored = parsed.get("research", {})
	if typeof(stored) == TYPE_DICTIONARY:
		research = stored
		if research.has("flame") and not research.has("pulse"):
			research["pulse"] = research["flame"]
		if research.has("flame_reach") and not research.has("pulse_length"):
			research["pulse_length"] = research["flame_reach"]
		research.erase("flame")
		research.erase("flame_reach")


func _recompute_act() -> void:
	var progress: Dictionary = Formulas.act_progress(
		act_xp_total,
		float(Balance.getv("xp.act_base")),
		float(Balance.getv("xp.act_per_level"))
	)
	act_level = int(progress.level)
	act_into = float(progress.into)
	act_need = float(progress.need)
