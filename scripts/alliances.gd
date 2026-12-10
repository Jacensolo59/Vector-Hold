extends Node
## Local alliance: points, ranks, upgrades, and the weekly boss.
## The roster stays on this device until a sync exists.

const SAVE_PATH := "user://alliances.json"
const Formulas = preload("res://scripts/formulas.gd")
const TAG_MIN := 2
const TAG_MAX := 4
const NAME_MIN := 3
const NAME_MAX := 24
const CHARTER_MAX := 140
const CALLSIGN_MAX := 16
const MEMBER_CAP := 30
const UPGRADE_CAP := 1000
const DAILY_TRIES := 3
const UPGRADE_KEYS: Array[String] = ["rail", "missile", "laser", "tesla", "drone", "pulse", "hull", "defense"]
const EVENT_KINDS: Array[String] = ["circle", "triangle", "square", "rect", "diamond", "chevron", "cross"]

var records: Dictionary = {}


func _ready() -> void:
	_load()
	Profile.ensure_pilot()
	sync_self()


static func clean_tag(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		var code := ch.unicode_at(0)
		var letter := code >= 65 and code <= 90
		var digit := code >= 48 and code <= 57
		if letter or digit:
			out += ch
	return out.substr(0, TAG_MAX)


static func clean_text(raw: String, limit: int) -> String:
	var out := ""
	for ch in raw.strip_edges():
		if ch.unicode_at(0) >= 32:
			out += ch
	return out.substr(0, limit)


func create(tag_raw: String, name_raw: String, charter_raw: String, callsign_raw: String) -> String:
	if Profile.alliance_tag != "":
		return "Leave your current alliance first."
	var tag := clean_tag(tag_raw)
	if tag.length() < TAG_MIN:
		return "Tag needs 2 to 4 letters or numbers."
	if records.has(tag):
		return "That tag is already in use on this device."
	var name := clean_text(name_raw, NAME_MAX)
	if name.length() < NAME_MIN:
		return "Name needs at least 3 characters."
	var charter := clean_text(charter_raw, CHARTER_MAX)
	_set_callsign(callsign_raw)
	var now := int(Time.get_unix_time_from_system())
	records[tag] = {
		"tag": tag,
		"name": name,
		"charter": charter,
		"founded_at": now,
		"points": 0,
		"upgrades": {},
		"pending": {},
		"event": {},
		"members": {},
	}
	_seat(tag, "host", now)
	Profile.alliance_tag = tag
	_save()
	Profile.save()
	claim_login()
	return ""


func join(tag_raw: String, callsign_raw: String) -> String:
	if Profile.alliance_tag != "":
		return "Leave your current alliance first."
	var tag := clean_tag(tag_raw)
	if not records.has(tag):
		return "No alliance with that tag is stored on this device."
	var members: Dictionary = records[tag]["members"]
	if members.has(Profile.pilot_id):
		Profile.alliance_tag = tag
		_save()
		Profile.save()
		return ""
	if members.size() >= MEMBER_CAP:
		return "That alliance is full."
	_set_callsign(callsign_raw)
	var pending: Dictionary = records[tag].get("pending", {})
	pending[Profile.pilot_id] = {
		"callsign": Profile.callsign,
		"act": Profile.act_level,
		"score": Profile.score_total,
		"at": int(Time.get_unix_time_from_system()),
	}
	records[tag]["pending"] = pending
	_save()
	Profile.save()
	return "REQUEST"


func accept_request(pilot_id: String) -> String:
	if not can_accept():
		return "Only a host, vice host, or officer can accept pilots."
	var found := current()
	var pending: Dictionary = found.get("pending", {})
	if not pending.has(pilot_id):
		return "That request is gone."
	var members: Dictionary = found["members"]
	if members.size() >= MEMBER_CAP:
		return "The roster is full."
	var ask: Dictionary = pending[pilot_id]
	members[pilot_id] = {
		"callsign": str(ask.get("callsign", "Pilot")),
		"role": "member",
		"joined_at": int(Time.get_unix_time_from_system()),
		"best_round": 0,
		"act": int(ask.get("act", 1)),
		"score": float(ask.get("score", 0.0)),
	}
	pending.erase(pilot_id)
	found["pending"] = pending
	if pilot_id == Profile.pilot_id:
		Profile.alliance_tag = str(found.get("tag", ""))
		Profile.save()
	_save()
	return ""


func reject_request(pilot_id: String) -> String:
	if not can_accept():
		return "Only a host, vice host, or officer can turn pilots away."
	var found := current()
	var pending: Dictionary = found.get("pending", {})
	pending.erase(pilot_id)
	found["pending"] = pending
	_save()
	return ""


func leave() -> void:
	var tag := Profile.alliance_tag
	Profile.alliance_tag = ""
	if records.has(tag):
		var members: Dictionary = records[tag]["members"]
		members.erase(Profile.pilot_id)
		if members.is_empty():
			records.erase(tag)
		elif not _has_role(members, "host"):
			_promote_first(members)
	_save()
	Profile.save()


func current() -> Dictionary:
	var tag := Profile.alliance_tag
	if tag == "" or not records.has(tag):
		return {}
	return records[tag]


func my_role() -> String:
	var found := current()
	if found.is_empty():
		return ""
	var members: Dictionary = found["members"]
	if not members.has(Profile.pilot_id):
		return ""
	return str(members[Profile.pilot_id].get("role", "member"))


func can_accept() -> bool:
	return my_role() in ["host", "vice", "officer"]


func set_role(pilot_id: String, role: String) -> String:
	var found := current()
	if found.is_empty():
		return "You are not in an alliance."
	var members: Dictionary = found["members"]
	if not members.has(pilot_id):
		return "That pilot is not on the roster."
	if pilot_id == Profile.pilot_id:
		return "You cannot change your own rank."
	var target := str(members[pilot_id].get("role", "member"))
	if target == "host":
		return "The host cannot be replaced from here."
	var me := my_role()
	if role == "vice":
		if me != "host":
			return "Only the host can name a vice host."
		for other in members:
			if str(other) != pilot_id and str(members[other].get("role", "")) == "vice":
				members[other]["role"] = "member"
		members[pilot_id]["role"] = "vice"
	elif role == "officer" or role == "member":
		if me == "vice" and target == "vice":
			return "A vice host cannot override the host or the other vice host."
		if me != "host" and me != "vice":
			return "Officers cannot change ranks."
		members[pilot_id]["role"] = role
	else:
		return "Unknown rank."
	_save()
	return ""


func roster(sort_key: String = "rank") -> Array:
	var found := current()
	if found.is_empty():
		return []
	var rows: Array = []
	var members: Dictionary = found["members"]
	for pilot_id in members:
		var row: Dictionary = members[pilot_id]
		row["id"] = str(pilot_id)
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _before(a, b, sort_key)
	)
	return rows


func pending_rows() -> Array:
	var found := current()
	if found.is_empty():
		return []
	var pending: Dictionary = found.get("pending", {})
	var rows: Array = []
	for pilot_id in pending:
		var row: Dictionary = pending[pilot_id]
		row["id"] = str(pilot_id)
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("callsign", "")) < str(b.get("callsign", ""))
	)
	return rows


func points() -> int:
	var found := current()
	if found.is_empty():
		return 0
	return int(found.get("points", 0))


func claim_login() -> Dictionary:
	var found := current()
	if found.is_empty():
		return {"pay": 0, "streak": 0, "claimed": false, "next": 5}
	var members: Dictionary = found["members"]
	if not members.has(Profile.pilot_id):
		return {"pay": 0, "streak": 0, "claimed": false, "next": 5}
	var row: Dictionary = members[Profile.pilot_id]
	var today := _day_key(0)
	var last := str(row.get("login_day", ""))
	var streak := int(row.get("login_streak", 0))
	if last == today:
		return {"pay": 0, "streak": streak, "claimed": true, "next": mini(5 * (streak + 1), 200)}
	streak = (streak + 1) if last == _day_key(-1) else 1
	var pay := mini(5 * streak, 200)
	row["login_day"] = today
	row["login_streak"] = streak
	found["points"] = int(found.get("points", 0)) + pay
	_save()
	return {"pay": pay, "streak": streak, "claimed": false, "next": mini(5 * (streak + 1), 200)}


func upgrade_level(key: String) -> int:
	var found := current()
	if found.is_empty():
		return 0
	var ups: Dictionary = found.get("upgrades", {})
	return mini(int(ups.get(key, 0)), UPGRADE_CAP)


func upgrade_cost(level: int) -> int:
	return 5 + int(level / 8)


func upgrade_bonus(key: String) -> float:
	var level := float(upgrade_level(key))
	if key == "hull":
		return minf(level * 0.0005, 0.5)
	if key == "defense":
		return minf(level * 0.00025, 0.25)
	return minf(level * 0.001, 1.0)


func buy_upgrade(key: String) -> String:
	if key not in UPGRADE_KEYS:
		return "Unknown upgrade."
	var found := current()
	if found.is_empty():
		return "You are not in an alliance."
	var level := upgrade_level(key)
	if level >= UPGRADE_CAP:
		return "That upgrade is finished."
	var cost := upgrade_cost(level)
	var bank := int(found.get("points", 0))
	if bank < cost:
		return "Not enough alliance points."
	var ups: Dictionary = found.get("upgrades", {})
	ups[key] = level + 1
	found["upgrades"] = ups
	found["points"] = bank - cost
	_save()
	return ""


func weapon_mul(weapon: String) -> float:
	return 1.0 + upgrade_bonus(weapon)


func hull_mul() -> float:
	return 1.0 + upgrade_bonus("hull")


func defense_mul() -> float:
	return 1.0 + upgrade_bonus("defense")


func event_state() -> Dictionary:
	var found := current()
	var window := _window(int(Time.get_unix_time_from_system()))
	if not found.is_empty():
		_touch_event(found)
	var event: Dictionary = {} if found.is_empty() else found.get("event", {})
	var kind := _kind_for(int(window["id"]))
	var mine := Profile.pilot_id
	var damage_map: Dictionary = event.get("damage", {})
	var best_map: Dictionary = event.get("best", {})
	var tries: Dictionary = event.get("tries", {})
	var mine_tries: Dictionary = tries.get(mine, {})
	var used := int(mine_tries.get(_day_key(0), 0)) if typeof(mine_tries) == TYPE_DICTIONARY else 0
	var now := int(Time.get_unix_time_from_system())
	var live: bool = bool(window["live"])
	var left := (int(window["end"]) - now) if live else (int(window["start"]) - now)
	var sunday := int(Time.get_datetime_dict_from_system().get("weekday", 1)) == 0 and not live
	return {
		"live": live,
		"sunday": sunday,
		"kind": kind,
		"name": Formulas.hostile_name(kind),
		"role": Formulas.hostile_role(kind),
		"left": maxi(left, 0),
		"tries_left": maxi(DAILY_TRIES - used, 0) if live else 0,
		"damage": float(damage_map.get(mine, 0.0)),
		"best": float(best_map.get(mine, 0.0)),
		"points": points(),
	}


func event_kind() -> String:
	var window := _window(int(Time.get_unix_time_from_system()))
	return _kind_for(int(window["id"]))


func spend_attempt() -> String:
	var found := current()
	if found.is_empty():
		return "You are not in an alliance."
	_touch_event(found)
	var window := _window(int(Time.get_unix_time_from_system()))
	if not bool(window["live"]):
		return "The weekly event has not started."
	var event: Dictionary = found["event"]
	var tries: Dictionary = event.get("tries", {})
	var mine: Dictionary = tries.get(Profile.pilot_id, {})
	if typeof(mine) != TYPE_DICTIONARY:
		mine = {}
	var day := _day_key(0)
	var used := int(mine.get(day, 0))
	if used >= DAILY_TRIES:
		return "No challenges left today."
	mine[day] = used + 1
	tries[Profile.pilot_id] = mine
	event["tries"] = tries
	found["event"] = event
	_save()
	return ""


func finish_attempt(damage: float) -> int:
	var found := current()
	if found.is_empty():
		return 0
	_touch_event(found)
	var event: Dictionary = found["event"]
	var pid := Profile.pilot_id
	var damage_map: Dictionary = event.get("damage", {})
	damage_map[pid] = float(damage_map.get(pid, 0.0)) + maxf(damage, 0.0)
	event["damage"] = damage_map
	var best_map: Dictionary = event.get("best", {})
	best_map[pid] = maxf(float(best_map.get(pid, 0.0)), damage)
	event["best"] = best_map
	var pay := attempt_points(damage)
	found["points"] = int(found.get("points", 0)) + pay
	found["event"] = event
	_save()
	return pay


func attempt_points(damage: float) -> int:
	if damage <= 0.0:
		return 0
	return clampi(int(round(6.0 * pow(damage, 0.42))), 5, 8000)


func leaderboard() -> Array:
	var found := current()
	if found.is_empty():
		return []
	_touch_event(found)
	var event: Dictionary = found.get("event", {})
	var damage_map: Dictionary = event.get("damage", {})
	var rows: Array = []
	var members: Dictionary = found["members"]
	for pilot_id in members:
		var row: Dictionary = members[pilot_id]
		rows.append({
			"id": str(pilot_id),
			"callsign": str(row.get("callsign", "Pilot")),
			"damage": float(damage_map.get(pilot_id, 0.0)),
			"me": str(pilot_id) == Profile.pilot_id,
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if float(a["damage"]) == float(b["damage"]):
			return str(a["callsign"]) < str(b["callsign"])
		return float(a["damage"]) > float(b["damage"])
	)
	for i in rows.size():
		rows[i]["place"] = i + 1
		rows[i]["prize"] = _place_pay(i + 1) if float(rows[i]["damage"]) > 0.0 else 0
	return rows


func sync_self() -> void:
	var tag := Profile.alliance_tag
	if tag == "" or not records.has(tag):
		_adopt()
		tag = Profile.alliance_tag
	if tag == "" or not records.has(tag):
		return
	var members: Dictionary = records[tag]["members"]
	if not members.has(Profile.pilot_id):
		return
	var row: Dictionary = members[Profile.pilot_id]
	row["callsign"] = Profile.callsign
	row["best_round"] = Profile.best_round
	row["act"] = Profile.act_level
	row["score"] = Profile.score_total
	_save()


func _adopt() -> void:
	if Profile.alliance_tag != "":
		return
	for tag in records:
		var members: Dictionary = records[tag]["members"]
		if members.has(Profile.pilot_id):
			Profile.alliance_tag = str(tag)
			Profile.save()
			return


func _set_callsign(raw: String) -> void:
	var sign := clean_text(raw, CALLSIGN_MAX)
	Profile.callsign = sign if sign != "" else "Pilot"


func _seat(tag: String, role: String, now: int) -> void:
	var members: Dictionary = records[tag]["members"]
	var existing: Dictionary = members.get(Profile.pilot_id, {})
	var kept := str(existing.get("role", role))
	members[Profile.pilot_id] = {
		"callsign": Profile.callsign,
		"role": kept if existing.has("role") else role,
		"joined_at": int(existing.get("joined_at", now)),
		"best_round": Profile.best_round,
		"act": Profile.act_level,
		"score": Profile.score_total,
		"login_day": str(existing.get("login_day", "")),
		"login_streak": int(existing.get("login_streak", 0)),
	}


func _has_role(members: Dictionary, role: String) -> bool:
	for pilot_id in members:
		if str(members[pilot_id].get("role", "")) == role:
			return true
	return false


func _promote_first(members: Dictionary) -> void:
	var pick := ""
	var best := 99
	var order := {"vice": 0, "officer": 1, "member": 2}
	for pilot_id in members:
		var rank := int(order.get(str(members[pilot_id].get("role", "member")), 2))
		if rank < best:
			best = rank
			pick = str(pilot_id)
	if pick != "":
		members[pick]["role"] = "host"


func _before(a: Dictionary, b: Dictionary, sort_key: String) -> bool:
	match sort_key:
		"act":
			if int(a.get("act", 1)) == int(b.get("act", 1)):
				return str(a.get("callsign", "")) < str(b.get("callsign", ""))
			return int(a.get("act", 1)) > int(b.get("act", 1))
		"name":
			return str(a.get("callsign", "")).nocasecmp_to(str(b.get("callsign", ""))) < 0
		"score":
			if float(a.get("score", 0.0)) == float(b.get("score", 0.0)):
				return str(a.get("callsign", "")) < str(b.get("callsign", ""))
			return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
		_:
			var order := {"host": 0, "vice": 1, "officer": 2, "member": 3}
			var rank_a := int(order.get(str(a.get("role", "member")), 3))
			var rank_b := int(order.get(str(b.get("role", "member")), 3))
			if rank_a == rank_b:
				return str(a.get("callsign", "")) < str(b.get("callsign", ""))
			return rank_a < rank_b


func _touch_event(found: Dictionary) -> void:
	var window := _window(int(Time.get_unix_time_from_system()))
	var event: Dictionary = found.get("event", {})
	var id := int(event.get("id", 0))
	var live_id := int(window["id"])
	if id == live_id:
		return
	if id != 0 and not bool(event.get("placed", false)):
		_pay_places(found, event)
		event["placed"] = true
		found["event"] = event
		_save()
	found["event"] = {"id": live_id, "damage": {}, "best": {}, "tries": {}, "placed": false}
	_save()


func _pay_places(found: Dictionary, event: Dictionary) -> void:
	var damage_map: Dictionary = event.get("damage", {})
	var ranked: Array = []
	for pilot_id in damage_map:
		var amount := float(damage_map[pilot_id])
		if amount > 0.0:
			ranked.append({"id": str(pilot_id), "damage": amount})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["damage"]) > float(b["damage"])
	)
	var total := int(found.get("points", 0))
	for i in ranked.size():
		total += _place_pay(i + 1)
	found["points"] = total


func _place_pay(place: int) -> int:
	match place:
		1:
			return 600
		2:
			return 400
		3:
			return 260
		_:
			if place <= 10:
				return 140
			return 70


func _kind_for(anchor: int) -> String:
	var index := int(absi(anchor / 86400)) % EVENT_KINDS.size()
	return EVENT_KINDS[index]


func _window(unix: int) -> Dictionary:
	var now := Time.get_datetime_dict_from_system()
	var weekday := int(now.get("weekday", 0))
	var seconds_today := int(now.get("hour", 0)) * 3600 + int(now.get("minute", 0)) * 60 + int(now.get("second", 0))
	var days_from_monday := (weekday + 6) % 7
	var monday_midnight := unix - days_from_monday * 86400 - seconds_today
	var start := monday_midnight + 8 * 3600
	var end := monday_midnight + 5 * 86400
	if unix >= start and unix < end:
		return {"live": true, "start": start, "end": end, "id": start}
	var next_start := start if unix < start else start + 7 * 86400
	return {"live": false, "start": next_start, "end": next_start - 8 * 3600 + 5 * 86400, "id": next_start}


func _day_key(offset: int) -> String:
	var now := Time.get_datetime_dict_from_system()
	var y := int(now.get("year", 2026))
	var m := int(now.get("month", 1))
	var d := int(now.get("day", 1)) + offset
	while true:
		var dim := _days_in_month(y, m)
		if d >= 1 and d <= dim:
			break
		if d < 1:
			m -= 1
			if m < 1:
				m = 12
				y -= 1
			d += _days_in_month(y, m)
		else:
			d -= dim
			m += 1
			if m > 12:
				m = 1
				y += 1
	return "%04d-%02d-%02d" % [y, m, d]


func _days_in_month(year: int, month: int) -> int:
	var lengths := [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var dim: int = int(lengths[clampi(month, 1, 12)])
	var leap := month == 2 and year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
	return dim + 1 if leap else dim


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var stored = parsed.get("records", {})
	if typeof(stored) != TYPE_DICTIONARY:
		return
	records = stored
	var changed := false
	for tag in records:
		var rec: Dictionary = records[tag]
		if not rec.has("points"):
			rec["points"] = 0
			changed = true
		if typeof(rec.get("upgrades", {})) != TYPE_DICTIONARY:
			rec["upgrades"] = {}
			changed = true
		elif not rec.has("upgrades"):
			rec["upgrades"] = {}
			changed = true
		if typeof(rec.get("pending", {})) != TYPE_DICTIONARY:
			rec["pending"] = {}
			changed = true
		elif not rec.has("pending"):
			rec["pending"] = {}
			changed = true
		if typeof(rec.get("event", {})) != TYPE_DICTIONARY:
			rec["event"] = {}
			changed = true
		var members: Dictionary = rec.get("members", {})
		for pilot_id in members:
			var role := str(members[pilot_id].get("role", "member"))
			if role == "founder":
				members[pilot_id]["role"] = "host"
				changed = true
			elif role == "pilot":
				members[pilot_id]["role"] = "member"
				changed = true
	if changed:
		_save()


func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"records": records}))


