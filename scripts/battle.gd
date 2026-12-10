extends Control
## Match simulation. Numbers come from Balance.getv so the dev console applies live.
## Flow, targeting, and upgrade rules: notes/01 through notes/05.

const Formulas = preload("res://scripts/formulas.gd")
const UIKit = preload("res://scripts/ui_kit.gd")
const FieldView = preload("res://scripts/field_view.gd")
const Glyph = preload("res://scripts/weapon_glyph.gd")
const Combos = preload("res://scripts/combos.gd")
const Shapes = preload("res://scripts/shapes.gd")

signal leave(retry: bool)

var round_num: int = 1
var match_level: int = 1
var xp: float = 0.0
var hull: float = 100.0
var hull_max: float = 100.0
var _regen_t: float = 0.0
var kills: int = 0
var _dmg_by: Dictionary = {}
var _kill_by: Dictionary = {}
var hull_lost: float = 0.0
var _low_round: int = 0
var gold_run: float = 0.0
var overclock: int = 0
var owned: Dictionary = {"rail": true}
var combos: Dictionary = {}
var _skewer_ids: Array = []
var _cracked_id: int = -1
var ranks: Dictionary = {}
var alive: bool = true
var menu_hold: bool = false
var dev_hold: bool = false
var pause_open: bool = false
var upgrade_open: bool = false
var pending_upgrades: int = 0
var clock: float = 0.0
var shake: float = 0.0
var banner: String = ""
var banner_life: float = 0.0
var intro_life: float = 0.0
var muzzle_life: float = 0.0
var space_seed: int = 1
var laser_on: bool = false
var laser_end: Vector2 = Vector2.ZERO
var laser_extra: Array[Vector2] = []

var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
var pulses: Array[Pulse] = []
var drones: Array[DroneUnit] = []
var arcs: Array = []
var shocks: Array = []
var floaters: Array = []

var _spawn_queue: Array = []
var _spawn_cd: float = 0.6
var _pack: bool = false
var _mark_left: int = 0
var _fuses: Array = []
var _between: bool = false
var _between_t: float = 0.0
var _acc: float = 0.0
var _next_id: int = 1
var _alive: int = 0
var _sim_t: float = 0.0
var _view_key := Vector4.ZERO
var _rail_cd: float = 0.15
var _missile_cd: float = 0.6
var _tesla_cd: float = 0.3
var _laser_id: int = -1
var _laser_focus: float = 0.0
var _laser_switch: float = 0.0
var _laser_tick: float = 0.0
var _pulse_cd: float = 0.4
var _tray_open: bool = true
var _field
var _hud: PanelContainer
var _pause_btn: Button
var _tray: PanelContainer
var _tray_row: GridContainer
var _tray_toggle: Button
var _card: PanelContainer
var _stat_label: Label
var _inspect := ""
var _chrome: float = -1.0
var event_mode: bool = false
var event_damage: float = 0.0
var event_tier: int = 0
var event_boss_id: int = -1
var _event_paid: bool = false
var _event_points: int = 0
var _haste: float = 1.0
var _view_cam: Dictionary = {}
var _view_w: float = 1280.0
var _hit_r: Dictionary = {}
var _player := Vector2.ZERO
var _max_range := 0.0
var _width := 0.0
var _ids: Dictionary = {}
var _upgrade_layer: Control
var _pause_layer: Control
var _over_layer: Control
var _hull_label: Label
var _meta_label: Label
var _act_label: Label
var _hull_fill: ColorRect
var _xp_fill: ColorRect
var _act_fill: ColorRect


class Enemy:
	var id: int
	var kind: String
	var x: float
	var y: float
	var hp: float
	var hp_max: float
	var defense: float
	var attack: float
	var weapon_range: float
	var radius: float
	var gold: float
	var xp: float
	var stun: float
	var stun_lock: float
	var shoot_cd: float
	var flash: float
	var shred: float
	var gone: bool
	var lane: float
	var wobble: float
	var sway: float
	var forward: float
	var side: float
	var event_boss: bool = false
	var bulk: float = 1.0
	var marked: bool = false
	var armed: bool = false
	var guard: float = 0.0
	var fuse: float = 0.0
	var vx: float = 0.0
	var host_id: int = -1
	var screen: Vector2 = Vector2.ZERO
	var screen_r: float = 0.0
	var num_at: float = -10.0
	var brand: float = 0.0


class Shot:
	var kind: String
	var x: float
	var y: float
	var ang: float
	var speed: float
	var traveled: float
	var max_range: float
	var dmg: float
	var pierce: int
	var hits: int
	var hit_ids: Array = []
	var target_id: int = -1
	var can_split: bool
	var split_rank: int
	var life: float
	var aoe: float
	var scale: float = 1.0
	var cruise: float = 0.0
	var los: float = 0.0
	var has_los: bool = false
	var trail: Array = []
	var wing: bool = false


class Pulse:
	var front: float
	var back: float
	var speed: float
	var dmg: float
	var slow: float
	var hit_ids: Array = []


class DroneUnit:
	var x: float
	var y: float
	var angle: float
	var hp: float
	var hp_max: float
	var alive: bool = true
	var respawn: float
	var shoot_cd: float
	var missile_cd: float
	var flash: float
	var lane: float


func _ready() -> void:
	_anchor_full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hull_max = hull_max_now()
	hull = hull_max
	if event_mode:
		Profile.event_loadout = true
		for weapon in ["missile", "laser", "tesla", "drone", "pulse"]:
			owned[weapon] = true
	elif not Profile.intro_seen:
		intro_life = 8.0
		Profile.mark_intro()
	space_seed = randi() | 1
	_build_ui()
	resized.connect(_layout_chrome)
	call_deferred("_layout_chrome")
	if event_mode:
		call_deferred("_start_event")
	else:
		call_deferred("_start_round", true)
	Sfx.unlock()


func _exit_tree() -> void:
	if event_mode:
		Profile.event_loadout = false


func _anchor_full(node: Control) -> void:
	# Anchors first. Godot keeps the old pixel edges when an anchor changes,
	# so offsets are cleared after or the control stays 0×0 in the corner.
	node.anchor_left = 0.0
	node.anchor_top = 0.0
	node.anchor_right = 1.0
	node.anchor_bottom = 1.0
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH


func _process(delta: float) -> void:
	clock += delta
	var speed := maxi(Balance.sim_speed, 1)
	if alive and not menu_hold and not dev_hold:
		_acc += minf(delta, 0.1) * float(speed)
		var guard := 0
		while _acc >= 1.0 / 60.0 and guard < 8:
			_acc -= 1.0 / 60.0
			_simulate(1.0 / 60.0)
			guard += 1
	else:
		_acc = 0.0
		banner_life = maxf(0.0, banner_life - delta)
		intro_life = maxf(0.0, intro_life - delta)
	_refresh_hud()
	if pending_upgrades > 0 and alive and not upgrade_open and not dev_hold and not pause_open:
		_open_upgrade()


func _regen_hull(dt: float) -> void:
	if hull >= hull_max:
		_regen_t = 0.0
		return
	_regen_t += dt
	var every := float(Balance.getv("player.regen_every"))
	if every <= 0.0:
		return
	var amount := float(Balance.getv("player.regen"))
	while _regen_t >= every and hull < hull_max:
		_regen_t -= every
		hull = minf(hull_max, hull + amount)


func player_pos() -> Vector2:
	return Vector2(float(Balance.getv("player.x")), float(Balance.getv("player.y")))


func hull_max_now() -> float:
	var base := Formulas.linear_level(float(Balance.getv("player.hull")), float(Balance.getv("player.hull_per_level")), match_level)
	return (base + float(Balance.getv("player.hull_per_act")) * float(maxi(Profile.act_level - 1, 0)) + Profile.plate_hull() + Profile.ship_hull()) * Alliances.hull_mul()


func defense_now() -> float:
	var base := Formulas.linear_level(float(Balance.getv("player.defense")), float(Balance.getv("player.defense_per_level")), match_level)
	return (base + float(Balance.getv("player.defense_per_act")) * float(maxi(Profile.act_level - 1, 0)) + Profile.plate_defense() + Profile.ship_armor()) * Alliances.defense_mul()


func pulse_length() -> float:
	var length := float(Balance.getv("pulse.length")) + Profile.pulse_length_bonus()
	length += float(Balance.getv("upgrades.pulse_length_per")) * float(rank("pulse_length"))
	return minf(length, 2500.0)


func pulse_slow() -> float:
	var base := float(Balance.getv("pulse.slow")) + Profile.pulse_drag_bonus()
	base = minf(base, float(Balance.getv("pulse.slow_base_cap")))
	base += float(Balance.getv("upgrades.pulse_slow_per")) * float(rank("pulse_slow"))
	return clampf(base, 0.0, float(Balance.getv("pulse.slow_cap")))


func rank(key: String) -> int:
	return int(ranks.get(key, 0))


func spawn_enemy(kind: String, at: Vector2 = Vector2(-1, -1), power: float = 1.0, from_wave: bool = true) -> void:
	var e := Enemy.new()
	e.id = _next_id
	_next_id += 1
	e.kind = kind
	var stats := "enemy." + kind + "_"
	e.hp_max = Formulas.enemy_hp(float(Balance.getv(stats + "hp")), float(Balance.getv(stats + "hp_per")), round_num)
	var hp_mult := Formulas.boss_hp_mult(round_num, int(Balance.getv("boss.every")), float(Balance.getv("boss.hp_bonus")))
	hp_mult *= Formulas.compound(
		float(Balance.getv("enemy.hp_curve")),
		round_num,
		float(Balance.getv("enemy.hp_grace")),
		float(Balance.getv("enemy.hp_bend"))
	)
	e.hp_max *= hp_mult
	e.hp = e.hp_max
	e.defense = Formulas.enemy_scaled(float(Balance.getv(stats + "def")), float(Balance.getv(stats + "def_pct")), round_num)
	e.defense *= Formulas.compound(
		float(Balance.getv("enemy.def_curve")),
		round_num,
		float(Balance.getv("enemy.def_grace")),
		float(Balance.getv("enemy.def_bend"))
	)
	e.forward = float(Balance.getv(stats + "speed"))
	e.side = float(Balance.getv(stats + "side"))
	e.attack = Formulas.enemy_scaled(float(Balance.getv(stats + "atk")), float(Balance.getv(stats + "atk_pct")), round_num)
	e.attack *= Formulas.compound(float(Balance.getv("enemy.atk_curve")), round_num)
	e.weapon_range = float(Balance.getv(stats + "range"))
	e.radius = float(Balance.getv(stats + "radius"))
	e.gold = float(Balance.getv(stats + "gold")) * power
	e.xp = float(Balance.getv(stats + "xp")) * power
	e.hp_max *= power
	e.hp = e.hp_max
	e.attack *= power
	e.bulk = clampf(power, 0.45, 1.0) if power < 0.99 else 1.0
	e.radius *= e.bulk
	e.shoot_cd = randf_range(0.4, 1.4)
	var width := float(Balance.getv("field.width"))
	var span := _approach_span()
	var margin := 56.0
	e.x = randf_range(margin, width - margin)
	e.lane = clampf(e.x + randf_range(-160.0, 160.0), margin, width - margin)
	e.wobble = randf() * TAU
	e.sway = randf_range(70.0, 180.0)
	e.y = randf_range(span.x, span.y)
	if at.x >= 0.0:
		e.x = clampf(at.x, margin, width - margin)
		e.y = at.y
		e.lane = e.x
	if from_wave and _pack and kind != "hex":
		e.x = clampf(width * 0.5 + randf_range(-90.0, 90.0), margin, width - margin)
		e.lane = e.x
		e.sway = randf_range(16.0, 42.0)
	if kind == "hex":
		e.x = width * 0.5
		e.lane = e.x
		e.sway = 36.0
	if from_wave and _mark_left > 0 and kind != "hex":
		_mark_left -= 1
		e.marked = true
		e.hp_max *= float(Balance.getv("enemy.mark_hp"))
		e.hp = e.hp_max
		e.gold *= float(Balance.getv("enemy.mark_pay"))
		e.xp *= float(Balance.getv("enemy.mark_pay"))
	enemies.append(e)
	_alive += 1


func _approach_span() -> Vector2:
	# Spawn at the far end so the full field length is the trip to the hull.
	var length := float(Balance.getv("field.length"))
	var player_y := player_pos().y
	var far := 60.0
	var band := minf(length * 0.07, maxf(player_y - 400.0, far + 80.0))
	return Vector2(far, maxf(band, far + 40.0))


func kill_all() -> void:
	for e in enemies:
		if not e.gone:
			kill_enemy(e, "dev")


func add_levels(count: int) -> void:
	for _i in count:
		if match_level >= int(Balance.getv("player.level_cap")):
			break
		match_level += 1
		if match_level % 2 == 0:
			pending_upgrades += 1
	sync_hull_max()


func set_round(value: int) -> void:
	round_num = maxi(value, 1)
	_spawn_queue.clear()
	_between = false
	_start_round(false)


func heal_full() -> void:
	sync_hull_max()
	hull = hull_max


func _start_round(reset_banner: bool) -> void:
	_build_wave()
	if reset_banner:
		if Formulas.is_boss_round(round_num, int(Balance.getv("boss.every"))):
			banner = "BOSS"
		elif _escort_round(round_num):
			banner = "ESCORT"
		elif _convoy_round(round_num):
			banner = "CONVOY"
		else:
			banner = "ROUND %d" % round_num
		banner_life = 1.6
	if _low_round == 0 and round_num >= 8 and hull_max > 1.0 and hull / hull_max <= 0.15:
		_low_round = round_num
	Profile.note_round(round_num)


func _build_wave() -> void:
	var list: Array = []
	for kind in ["circle", "triangle", "rect", "square", "diamond", "chevron", "cross", "mine"]:
		if kind == "chevron" and not Profile.weapon_unlocked("tesla"):
			continue
		var count := Formulas.wave_count(
			float(Balance.getv("waves.%s_base" % kind)),
			float(Balance.getv("waves.%s_per" % kind)),
			round_num,
			int(Balance.getv("waves.%s_from" % kind))
		)
		for _n in count:
			list.append(kind)
	if _escort_round(round_num):
		for i in list.size():
			if i % 4 != 0:
				list[i] = "rect"
		list.append("rect")
		list.append("rect")
	list.shuffle()
	if Formulas.is_boss_round(round_num, int(Balance.getv("boss.every"))):
		list.insert(0, "hex")
	_pack = _convoy_round(round_num)
	_mark_left = 1 if round_num >= int(Balance.getv("enemy.mark_from")) and not list.is_empty() else 0
	_spawn_queue = list
	var burst := mini(3, _spawn_queue.size())
	for _i in burst:
		spawn_enemy(str(_spawn_queue.pop_front()))
	_spawn_cd = float(Balance.getv("waves.spawn_interval"))


func _escort_round(round_num: int) -> bool:
	var every := int(Balance.getv("boss.every"))
	return every > 1 and round_num > 0 and (round_num + 1) % every == 0


func _convoy_round(round_num: int) -> bool:
	if round_num < 3 or round_num % 3 != 0:
		return false
	if Formulas.is_boss_round(round_num, int(Balance.getv("boss.every"))):
		return false
	return not _escort_round(round_num)


func _simulate(dt: float) -> void:
	if not alive:
		return
	_player = player_pos()
	_max_range = float(Balance.getv("field.max_range"))
	_width = float(Balance.getv("field.width"))
	_refresh_view()
	banner_life = maxf(0.0, banner_life - dt)
	intro_life = maxf(0.0, intro_life - dt)
	_regen_hull(dt)
	muzzle_life = maxf(0.0, muzzle_life - dt)
	shake = move_toward(shake, 0.0, dt * 36.0)
	if event_mode:
		pass
	elif _between:
		_between_t -= dt
		if _between_t <= 0.0:
			_between = false
			round_num += 1
			_start_round(true)
	else:
		_spawn_cd -= dt
		var interval := maxf(float(Balance.getv("waves.spawn_interval_min")), float(Balance.getv("waves.spawn_interval")) - float(Balance.getv("waves.spawn_interval_per")) * float(round_num - 1))
		if _spawn_cd <= 0.0 and not _spawn_queue.is_empty() and _living() < int(Balance.getv("waves.max_alive")):
			spawn_enemy(str(_spawn_queue.pop_front()))
			_spawn_cd = interval
	_index_enemies()
	_haste = 1.0 + float(Balance.getv("utility.overclock_pct")) * float(overclock)
	_sim_t += dt
	_weapons(dt)
	_cache_screens()
	_projectiles(dt)
	_pulses(dt)
	_drones(dt)
	_enemies(dt)
	_tick_fuses(dt)
	_separate(dt)
	_fx(dt)
	_keep_enemies()
	_keep_shots()
	if alive and not _between and _spawn_queue.is_empty() and _living() == 0:
		_between = true
		_between_t = float(Balance.getv("waves.between"))
		banner = "SECTOR CLEAR"
		banner_life = _between_t


func _living() -> int:
	return _alive


func _weapons(dt: float) -> void:
	_rail_cd -= dt
	if _rail_cd <= 0.0 and _try_rail():
		_rail_cd = _shot_interval("rail.rate", "rail.rate_per_level")
	if owned.get("missile", false):
		var step := dt
		if has_combo("painted") and _pulse_busy():
			step *= float(Balance.getv("combos.painted_rate"))
		_missile_cd -= step
		if _missile_cd <= 0.0 and _try_missile():
			var reload := Formulas.reload_time(float(Balance.getv("missile.reload")), float(Balance.getv("upgrades.missile_reload_sec")), rank("missile_reload"), float(Balance.getv("missile.reload_min")))
			_missile_cd = reload / _haste
	if owned.get("tesla", false):
		_tesla_cd -= dt
		if _tesla_cd <= 0.0 and _try_tesla():
			_tesla_cd = _shot_interval("tesla.rate", "tesla.rate_per_level")
	_laser(dt, _haste)
	_pulse(dt)


func _try_rail() -> bool:
	var reach := _reach("rail.range")
	var target := _aim_at(Profile.aim_for("rail"), _player, reach)
	if target == null:
		return false
	var muzzle := _rail_origin()
	var speed := float(Balance.getv("rail.speed")) * Profile.rail_speed_mult()
	var aim_at := _lead_point(target, muzzle, speed, Profile.rail_lead())
	var aim_world := aim_at - muzzle
	if aim_world.length_squared() < 1.0:
		aim_world = Vector2(0, -1)
	var shot := Shot.new()
	shot.kind = "rail"
	shot.x = muzzle.x
	shot.y = muzzle.y
	shot.ang = aim_world.angle()
	shot.speed = speed
	shot.max_range = reach
	shot.dmg = _damage("rail", "upgrades.rail_damage_pct")
	shot.pierce = rank("rail_pierce")
	shot.hit_ids = []
	shots.append(shot)
	Sfx.play("rail")
	muzzle_life = 0.1
	return true


func _rail_origin() -> Vector2:
	var view := Vector2.ZERO
	if _field != null:
		view = _field.size
	var sy := float(_view_cam.get("scale_y", 0.0))
	if view.x < 2.0 or sy < 0.00001:
		return _player
	var ahead := ScreenFit.ship_radius(view) * 1.46
	return _player + Vector2(0.0, -ahead / sy)


func _try_missile() -> bool:
	var reach := _missile_reach()
	var count := Profile.missile_count()
	var targets := _pick_distinct(Profile.aim_for("missile"), _player, reach, count, _locked_ids())
	if targets.is_empty():
		return false
	var speed := Profile.missile_speed()
	var dmg := _damage("missile")
	var aoe := float(Balance.getv("missile.aoe")) * pow(1.0 + float(Balance.getv("upgrades.missile_aoe_pct")), float(rank("missile_aoe")))
	for i in targets.size():
		var target: Enemy = targets[i]
		var shot := Shot.new()
		var slot := 0.5 if targets.size() <= 1 else float(i) / float(targets.size() - 1)
		var lateral := lerpf(-42.0, 42.0, slot) if targets.size() > 1 else 0.0
		var origin := _player + Vector2(lateral, -18.0)
		shot.kind = "missile"
		shot.x = origin.x
		shot.y = origin.y
		shot.ang = (_lead_point(target, origin, speed) - origin).angle()
		shot.speed = speed
		shot.max_range = reach
		shot.dmg = dmg
		shot.target_id = target.id
		shot.can_split = rank("missile_split") > 0
		shot.split_rank = rank("missile_split")
		shot.aoe = aoe
		shot.trail = []
		shots.append(shot)
	Sfx.play("missile")
	muzzle_life = 0.1
	return true


func _try_tesla() -> bool:
	var reach := _reach("tesla.range")
	var first := _aim_at(Profile.aim_for("tesla"), _player, reach)
	if first == null:
		return false
	var limit := Formulas.count_with_rank(int(Balance.getv("tesla.bounces")), int(Balance.getv("upgrades.tesla_targets_per")), rank("tesla_targets"))
	var chain: Array = [first]
	while chain.size() < limit:
		var last: Enemy = chain[chain.size() - 1]
		var nxt: Enemy = null
		var best := float(Balance.getv("tesla.bounce_link"))
		for e in enemies:
			if e.gone or chain.has(e) or not _in_front(e.y):
				continue
			if _player.distance_to(Vector2(e.x, e.y)) > reach:
				continue
			var dist := Vector2(last.x, last.y).distance_to(Vector2(e.x, e.y))
			if dist < best:
				best = dist
				nxt = e
		if nxt == null:
			break
		chain.append(nxt)
	var dmg := _damage("tesla", "upgrades.tesla_damage_pct")
	var pts: Array = [_player]
	for i in chain.size():
		var e: Enemy = chain[i]
		_apply_stun(e, Formulas.stun_duration(Profile.tesla_stun(), float(Balance.getv("tesla.stun_falloff")), i, float(Balance.getv("tesla.stun_min"))))
		deal(e, dmg, 0.0, "tesla")
		if has_combo("hot") and _inside_pulse(Vector2(e.x, e.y)):
			deal(e, _damage("pulse", "upgrades.pulse_damage_pct"), 0.0, "pulse")
		pts.append(Vector2(e.x, e.y))
	arcs.append({"pts": pts, "life": 0.14, "kind": "tesla"})
	Sfx.play("tesla")
	muzzle_life = 0.1
	return true


func _apply_stun(e: Enemy, seconds: float) -> void:
	if seconds <= 0.0 or e.stun_lock > 0.0:
		return
	e.stun = maxf(e.stun, seconds)
	e.stun_lock = float(Balance.getv("tesla.stun_gap"))


func _laser(dt: float, haste: float) -> void:
	laser_on = false
	laser_extra = []
	if not owned.get("laser", false):
		return
	var reach := _reach("laser.range")
	var current := _by_id(_laser_id)
	if current == null or current.gone or not _in_front(current.y) or _player.distance_to(Vector2(current.x, current.y)) > reach:
		_laser_switch -= dt
		if _laser_switch <= 0.0:
			var nxt := _aim_at(Profile.aim_for("laser"), _player, reach)
			_laser_id = nxt.id if nxt else -1
			_laser_focus = 0.0
			_laser_switch = float(Balance.getv("laser.retarget"))
		current = _by_id(_laser_id)
	if current == null or current.gone:
		return
	laser_on = true
	laser_end = Vector2(current.x, current.y)
	_laser_focus += dt
	var cap := Profile.laser_shred()
	current.shred = maxf(current.shred, minf(cap, _laser_focus / maxf(float(Balance.getv("laser.shred_time")), 0.05) * cap))
	_laser_tick += dt
	var interval := float(Balance.getv("laser.tick")) * pow(float(Balance.getv("upgrades.laser_rate_factor")), float(rank("laser_rate"))) / haste
	if has_combo("brand") and current.brand > 0.0:
		interval *= 0.5
	if _laser_tick < interval:
		return
	_laser_tick = 0.0
	var dmg := _damage("laser")
	deal(current, dmg, 0.0, "laser")
	Sfx.play("laser")
	muzzle_life = 0.08
	var extras := rank("laser_reflect")
	if extras <= 0:
		return
	var picks := _relay_list(Vector2(current.x, current.y), extras, reach, current.id) if has_combo("relay") else _nearest_list(Vector2(current.x, current.y), extras, reach, current.id)
	var mirrored := false
	for other in picks:
		laser_extra.append(Vector2(other.x, other.y))
		deal(other, dmg * 0.5, 0.0, "laser")
		if has_combo("mirror") and not mirrored:
			mirrored = true
			_drone_snap(other)


func _pulse(dt: float) -> void:
	if not owned.get("pulse", false):
		pulses.clear()
		return
	_pulse_cd -= dt
	if _pulse_cd > 0.0 or not pulses.is_empty() or not _any_ahead():
		return
	var wave := Pulse.new()
	var length := pulse_length()
	wave.back = _player.y
	wave.front = _player.y - length
	wave.speed = float(Balance.getv("pulse.speed"))
	wave.dmg = _damage("pulse", "upgrades.pulse_damage_pct")
	wave.slow = pulse_slow()
	wave.hit_ids = []
	pulses.append(wave)
	_pulse_cd = float(Balance.getv("pulse.reload")) / _haste
	Sfx.play("pulse")
	muzzle_life = 0.08


func _pulses(dt: float) -> void:
	var i := 0
	while i < pulses.size():
		var wave: Pulse = pulses[i]
		wave.front -= wave.speed * dt
		wave.back -= wave.speed * dt
		for e in enemies:
			if e.gone or wave.hit_ids.has(e.id):
				continue
			if not _wave_covers(wave, e.x, e.y):
				continue
			wave.hit_ids.append(e.id)
			deal(e, wave.dmg, 0.0, "pulse")
		if wave.back < 0.0:
			pulses.remove_at(i)
		else:
			i += 1


func _any_ahead() -> bool:
	for e in enemies:
		if not e.gone and _in_front(e.y):
			return true
	return false


func _projectiles(dt: float) -> void:
	# New shots spawned this step (split missiles) wait until the next step.
	var end := shots.size()
	var i := 0
	while i < end:
		var shot: Shot = shots[i]
		i += 1
		if shot.life < 0.0:
			continue
		if shot.kind == "rail":
			_step_rail(shot, dt)
		else:
			_step_missile(shot, dt)


func _step_rail(shot: Shot, dt: float) -> void:
	# Straight line. The aim was already led when the round left the muzzle.
	var prev := _advance(shot, dt)
	var expired := shot.traveled > shot.max_range or not _in_front(shot.y)
	var a := _project(prev)
	var b := _project(Vector2(shot.x, shot.y))
	for e in enemies:
		if e.gone or shot.hit_ids.has(e.id):
			continue
		if not _hits_segment(e, a, b):
			continue
		var mul := 1.0 if shot.hits == 0 else float(Balance.getv("upgrades.rail_pierce_mul"))
		shot.hits += 1
		shot.hit_ids.append(e.id)
		var hit := shot.dmg * mul
		deal(e, hit, Profile.rail_pen(), "rail")
		if has_combo("brand"):
			e.brand = float(Balance.getv("combos.brand_time"))
		if has_combo("cracked"):
			_cracked_id = e.id
		if has_combo("skewer") and shot.hits > 1:
			_skewer_ids = shot.hit_ids.duplicate()
		_static_jump(e, hit, shot.hit_ids)
		if shot.hits > shot.pierce:
			shot.life = -1.0
			return
	if expired:
		shot.life = -1.0


func _static_jump(from: Enemy, raw: float, already: Array) -> void:
	var jumps := rank("rail_static")
	if jumps <= 0 or raw <= 0.0:
		return
	var reach := float(Balance.getv("upgrades.rail_static_range"))
	var frac := float(Balance.getv("upgrades.rail_static_frac"))
	var origin := Vector2(from.x, from.y)
	var pool: Array = []
	for e in enemies:
		if e.gone or e == from or already.has(e.id):
			continue
		var dist := origin.distance_to(Vector2(e.x, e.y))
		if dist <= reach:
			pool.append(e)
	pool.sort_custom(func(a, b): return origin.distance_to(Vector2(a.x, a.y)) < origin.distance_to(Vector2(b.x, b.y)))
	if pool.size() > jumps:
		pool.resize(jumps)
	if pool.is_empty():
		return
	for e in pool:
		var ship: Enemy = e
		arcs.append({"pts": [origin, Vector2(ship.x, ship.y)], "life": 0.14, "kind": "static"})
		if has_combo("live"):
			_apply_stun(ship, float(Balance.getv("combos.live_stun")))
		deal(ship, raw * frac, Profile.rail_pen(), "rail")
	Sfx.play("tesla")


func _lead_point(e: Enemy, from: Vector2, speed: float, limit: float = 1.6) -> Vector2:
	var pos := Vector2(e.x, e.y)
	var t := from.distance_to(pos) / maxf(speed, 1.0)
	for _i in 3:
		t = from.distance_to(_predict_enemy(e, t)) / maxf(speed, 1.0)
	t = clampf(t, 0.0, limit)
	return _predict_enemy(e, t)


func _predict_enemy(e: Enemy, t: float) -> Vector2:
	var x := e.x
	var y := e.y
	var wobble := e.wobble
	var margin := 40.0
	var holding := e.weapon_range > 1.0 and (_player.y - y) <= e.weapon_range
	var drag := _pulse_drag(e)
	var rate := (0.35 if holding else 1.0) * drag
	var steps := mini(maxi(int(ceil(t / 0.05)), 1), 32)
	var step_dt := t / float(steps)
	for _i in steps:
		wobble += step_dt * 0.7 * rate
		var desired := clampf(e.lane + sin(wobble) * e.sway, margin, _width - margin)
		var delta := desired - x
		var step := e.side * step_dt * drag
		if absf(delta) <= step:
			x = desired
		else:
			x += signf(delta) * step
		x = clampf(x, margin, _width - margin)
		if holding:
			continue
		y += e.forward * step_dt * drag
		if e.weapon_range > 1.0 and (_player.y - y) <= e.weapon_range:
			holding = true
			rate = 0.35 * drag
	return Vector2(x, y)


func _step_missile(shot: Shot, dt: float) -> void:
	if shot.cruise <= 0.0:
		shot.cruise = shot.speed
	# The field is much taller than it is wide, so the same world speed
	# looks several times faster when a shot cuts across the lane.
	shot.speed = _paced_speed(shot.ang, shot.cruise)
	var target := _missile_target(shot)
	if target != null:
		_guide_missile(shot, target, dt)
	var prev := _advance(shot, dt)
	_mark_trail(shot)
	var pos := Vector2(shot.x, shot.y)
	if target != null and _missile_reached(shot, target, prev, pos):
		_detonate(shot, target)
		return
	if target == null:
		var a := _project(prev)
		var b := _project(pos)
		for e in enemies:
			if e.gone:
				continue
			if _hits_segment(e, a, b):
				_detonate(shot, e)
				return
	if shot.traveled > shot.max_range or pos.y > _player.y + 20.0:
		_detonate(shot, null)


func _guide_missile(shot: Shot, target: Enemy, dt: float) -> void:
	var pos := Vector2(shot.x, shot.y)
	var los_vec := Vector2(target.x, target.y) - pos
	if los_vec.length_squared() < 9.0:
		return
	var los := los_vec.angle()
	var lead := (_lead_point(target, pos, shot.speed) - pos).angle()
	var max_rate := maxf(float(Balance.getv("missile.turn")), 0.2)
	var gain := float(Balance.getv("missile.nav"))
	var los_rate := 0.0
	if shot.has_los:
		los_rate = clampf(angle_difference(shot.los, los) / maxf(dt, 0.0001), -14.0, 14.0)
	shot.los = los
	shot.has_los = true
	# Pursuit puts the nose on the intercept. Navigation adds turn while the ship slides.
	var pursuit := clampf(angle_difference(shot.ang, lead) * 8.0, -max_rate, max_rate)
	var nav := clampf(gain * los_rate, -max_rate, max_rate)
	shot.ang += clampf(pursuit + nav, -max_rate, max_rate) * dt


func _paced_speed(ang: float, cruise: float) -> float:
	var sx := float(_view_cam.get("scale_x", 1.0))
	var sy := float(_view_cam.get("scale_y", 1.0))
	if sx < 0.0001 or sy < 0.0001:
		return cruise
	var across := absf(cos(ang)) * sx
	var along := absf(sin(ang)) * sy
	var stretch := sqrt(across * across + along * along)
	return cruise * sy / maxf(stretch, 0.0001)


func _mark_trail(shot: Shot) -> void:
	if shot.trail == null:
		shot.trail = []
	shot.trail.append(Vector2(shot.x, shot.y))
	if shot.trail.size() > 10:
		shot.trail.pop_front()


func _missile_target(shot: Shot) -> Enemy:
	var target := _by_id(shot.target_id)
	if target != null and not target.gone and _in_front(target.y):
		return target
	var skip := _locked_ids(shot)
	var reach := maxf(80.0, shot.max_range - shot.traveled)
	var picks := _pick_distinct(Profile.aim_for("missile"), Vector2(shot.x, shot.y), reach, 1, skip)
	if picks.is_empty():
		shot.target_id = -1
		return null
	shot.target_id = picks[0].id
	return picks[0]


func _locked_ids(except: Shot = null) -> Dictionary:
	var skip := {}
	for other in shots:
		if other == except or other.life < 0.0 or other.kind != "missile" or other.target_id < 0:
			continue
		skip[other.target_id] = true
	return skip


func _pick_distinct(mode: String, origin: Vector2, reach: float, count: int, skip: Dictionary) -> Array:
	var pool: Array = []
	for e in enemies:
		if e.gone or skip.has(e.id) or not _in_front(e.y):
			continue
		if origin.distance_to(Vector2(e.x, e.y)) > reach:
			continue
		pool.append(e)
	pool.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return _aim_score(mode, a, origin, Vector2(a.x, a.y)) > _aim_score(mode, b, origin, Vector2(b.x, b.y))
	)
	if pool.size() > count:
		pool.resize(count)
	return pool


func _missile_reached(shot: Shot, target: Enemy, prev: Vector2, pos: Vector2) -> bool:
	if _hits_segment(target, _project(prev), _project(pos)):
		return true
	return pos.distance_to(Vector2(target.x, target.y)) <= 42.0


func _spawn_child(shot: Shot, direct: Enemy, extra: int, dmg: float, radius: float, kind: String, forced: Array = []) -> void:
	var reach := shot.max_range if kind == "drone_missile" else _missile_reach()
	var origin := Vector2(shot.x, shot.y)
	var taken := _locked_ids(shot)
	if direct != null:
		taken[direct.id] = true
	var use: Array = []
	for ship in forced:
		if use.size() >= extra:
			break
		if ship == null or ship.gone or taken.has(ship.id):
			continue
		use.append(ship)
		taken[ship.id] = true
	if use.size() < extra:
		for e in _pick_distinct(Profile.aim_for("missile"), origin, reach, extra - use.size(), taken):
			use.append(e)
	for tgt in use:
		var child := Shot.new()
		child.kind = kind
		child.x = origin.x
		child.y = origin.y
		var ship: Enemy = tgt
		child.target_id = ship.id
		child.ang = (Vector2(ship.x, ship.y) - origin).angle()
		if sin(child.ang) >= -0.05:
			child.ang = -PI * 0.5
		child.cruise = shot.cruise if shot.cruise > 0.0 else Profile.missile_speed()
		child.speed = child.cruise
		child.max_range = reach
		child.dmg = dmg
		child.can_split = false
		child.wing = false
		child.scale = 0.72
		child.aoe = radius
		child.trail = []
		shots.append(child)


func _detonate(shot: Shot, direct: Enemy) -> void:
	if shot.life < 0.0:
		return
	shot.life = -1.0
	if shot.kind == "drone_missile":
		if direct:
			deal(direct, shot.dmg, 0.0, "drone")
		shocks.append({"x": shot.x, "y": shot.y, "r": 36.0, "life": 0.16, "max": 0.16})
		if shot.wing:
			_spawn_child(shot, direct, 1, shot.dmg * 0.5, 36.0, "drone_missile")
		return
	var radius := shot.aoe if shot.aoe > 1.0 else float(Balance.getv("missile.aoe"))
	var edge := Profile.missile_edge()
	var wash := has_combo("wash") and _inside_pulse(Vector2(shot.x, shot.y))
	var skewer_hit := direct != null and _skewer_ids.has(direct.id)
	for e in enemies:
		if e.gone or not _in_front(e.y):
			continue
		var dist := Vector2(shot.x, shot.y).distance_to(Vector2(e.x, e.y))
		if dist > radius:
			continue
		var mul := lerpf(1.0, edge, dist / maxf(radius, 1.0))
		if wash and _inside_pulse(Vector2(e.x, e.y)):
			mul = 1.0
		if e.id == _cracked_id:
			mul = 1.0
		if skewer_hit and direct != null and e.id == direct.id:
			mul = 1.0
		deal(e, shot.dmg * mul, 0.0, "missile")
	shocks.append({"x": shot.x, "y": shot.y, "r": radius, "life": 0.28, "max": 0.28})
	_cracked_id = -1
	if shot.can_split and shot.split_rank > 0:
		var extra := int(Balance.getv("upgrades.missile_split_per")) * shot.split_rank
		var forced: Array = []
		if skewer_hit and direct != null:
			for id in _skewer_ids:
				if int(id) == direct.id:
					continue
				var ship := _by_id(int(id))
				if ship != null and not ship.gone:
					forced.append(ship)
		_spawn_child(shot, direct, extra, shot.dmg * float(Balance.getv("upgrades.missile_split_mul")), radius * 0.75, "missile", forced)
	if skewer_hit:
		_skewer_ids = []


func _drones(dt: float) -> void:
	if not owned.get("drone", false):
		drones.clear()
		return
	var want := Formulas.count_with_rank(int(Balance.getv("drone.count")), int(Balance.getv("upgrades.drone_count_per")), rank("drone_count"))
	while drones.size() < want:
		var unit := DroneUnit.new()
		unit.angle = TAU * float(drones.size()) / float(maxi(want, 1))
		unit.hp_max = Profile.drone_hull()
		unit.hp = unit.hp_max
		unit.shoot_cd = 0.15 * float(drones.size())
		unit.missile_cd = 0.8
		unit.lane = _drone_lane(drones.size(), maxi(want, 1))
		unit.x = _player.x
		unit.y = _player.y - 80.0
		drones.append(unit)
	var index := 0
	var shoot_every := _shot_interval("drone.rate", "drone.rate_per_level")
	var detect := _reach("drone.detect")
	var attack := minf(float(Balance.getv("drone.range")), detect)
	var fly := float(Balance.getv("drone.speed"))
	var orbit := float(Balance.getv("drone.orbit"))
	var defense := Profile.drone_defense()
	for unit in drones:
		if index >= want:
			break
		index += 1
		if not unit.alive:
			unit.respawn -= dt
			if unit.respawn <= 0.0:
				unit.alive = true
				unit.hp_max = Profile.drone_hull()
				unit.hp = unit.hp_max
				unit.x = _player.x
				unit.y = _player.y - 80.0
			else:
				continue
		unit.flash = maxf(0.0, unit.flash - dt)
		unit.lane = _drone_lane(index - 1, want)
		unit.angle += dt * orbit
		var pos := Vector2(unit.x, unit.y)
		var escort: bool = has_combo("escort") and bool(owned.get("pulse", false))
		if escort:
			var dest := _escort_point(index - 1, want)
			pos += (dest - pos).limit_length(fly * dt)
		else:
			var prey := _aim_at(Profile.aim_for("drone"), pos, detect, true)
			if prey != null:
				# Stay down-lane of the target so it remains in front of the nose.
				# As the ship advances, this point advances with it and the drone falls back.
				var standoff := attack * 0.72
				var slide := (unit.lane - _width * 0.5) * 0.12
				var hold := Vector2(clampf(prey.x + slide, 36.0, _width - 36.0), prey.y + standoff)
				pos += (hold - pos).limit_length(fly * dt)
			else:
				var orbit_at := Vector2(_player.x + cos(unit.angle) * 160.0, _player.y - 300.0 + sin(unit.angle * 1.7) * 90.0)
				pos += (orbit_at - pos).limit_length(fly * dt)
		pos.x = clampf(pos.x, 36.0, _width - 36.0)
		pos.y = clampf(pos.y, 48.0, _player.y - 36.0)
		unit.x = pos.x
		unit.y = pos.y
		var drone_at := _project(pos)
		var body := 8.0 * ScreenFit.px(_view_w, 1.0)
		for e in enemies:
			if e.gone:
				continue
			var reach := e.screen_r * 1.6 + body
			if drone_at.distance_squared_to(e.screen) > reach * reach:
				continue
			if Shapes.circle_hits(e.kind, e.screen, e.screen_r, drone_at, body):
				unit.hp -= Formulas.mitigate(e.attack, defense, 0.0) * dt
				unit.flash = 0.08
		if unit.hp <= 0.0:
			unit.alive = false
			unit.respawn = float(Balance.getv("drone.respawn"))
			continue
		unit.shoot_cd -= dt
		if unit.shoot_cd <= 0.0:
			var tgt := _pulse_target(pos, attack) if escort else _aim_at(Profile.aim_for("drone"), pos, detect, true, attack)
			if tgt:
				unit.shoot_cd = shoot_every
				deal(tgt, _damage("drone", "upgrades.drone_damage_pct"), 0.0, "drone")
				arcs.append({"pts": [pos, Vector2(tgt.x, tgt.y)], "life": 0.07, "kind": "drone"})
				Sfx.play("drone")
		var miss_rank := rank("drone_missiles")
		if miss_rank <= 0:
			continue
		unit.missile_cd -= dt
		if unit.missile_cd > 0.0:
			continue
		var burst := miss_rank * int(Balance.getv("upgrades.drone_missiles_per"))
		var picks := _pulse_targets(pos, attack, burst) if escort else _pick_distinct(Profile.aim_for("drone"), pos, attack, burst, {})
		if picks.is_empty():
			continue
		unit.missile_cd = float(Balance.getv("drone.missile_reload"))
		var missile_dmg := _damage("drone", "upgrades.drone_damage_pct") * float(Balance.getv("drone.missile_frac"))
		for tgt2 in picks:
			var shot := Shot.new()
			shot.kind = "drone_missile"
			shot.x = unit.x
			shot.y = unit.y
			shot.ang = (Vector2(tgt2.x, tgt2.y) - pos).angle()
			shot.speed = float(Balance.getv("missile.speed")) * 0.75
			shot.cruise = shot.speed
			shot.max_range = attack
			shot.dmg = missile_dmg
			shot.target_id = tgt2.id
			shot.trail = []
			shot.wing = has_combo("wing")
			shots.append(shot)


func _drone_lane(index: int, count: int) -> float:
	var margin := 80.0
	if count <= 1:
		return _width * 0.5
	return lerpf(margin, _width - margin, float(index) / float(count - 1))


func _enemies(dt: float) -> void:
	var line_y := _player.y
	var margin := 40.0
	var line_screen := _project(Vector2(0.0, line_y)).y
	for e in enemies:
		if e.gone:
			continue
		e.flash = maxf(0.0, e.flash - dt)
		e.brand = maxf(0.0, e.brand - dt)
		e.stun_lock = maxf(0.0, e.stun_lock - dt)
		if e.id != _laser_id:
			e.shred = maxf(0.0, e.shred - dt * 0.4)
		var stunned: bool = e.stun > 0.0
		e.guard = maxf(0.0, e.guard - dt)
		if stunned:
			e.stun -= dt
			continue
		if e.kind == "mine":
			_step_mine(e, dt, line_y, margin)
			continue
		if e.kind == "cross":
			_step_cross(e, dt, line_y)
			continue
		if e.event_boss:
			e.shoot_cd -= dt
			if e.shoot_cd <= 0.0:
				e.shoot_cd = maxf(0.38, 1.15 - float(event_tier) * 0.028)
				hurt(e.attack)
				arcs.append({"pts": [Vector2(e.x, e.y), Vector2(_player.x, line_y)], "life": 0.12, "kind": "enemy"})
			continue
		var drag := _pulse_drag(e)
		var gap: float = line_y - float(e.y)
		if e.weapon_range > 1.0 and gap <= e.weapon_range and gap > -e.radius:
			e.shoot_cd -= dt
			if e.shoot_cd <= 0.0 and _in_front(e.y):
				e.shoot_cd = float(Balance.getv("enemy.fire_interval"))
				hurt(e.attack)
				arcs.append({"pts": [Vector2(e.x, e.y), Vector2(e.x, line_y)], "life": 0.1, "kind": "enemy"})
			_weave(e, dt * drag, _width, margin, 0.35)
			continue
		_weave(e, dt * drag, _width, margin, 1.0)
		e.y += e.forward * dt * drag
		# The hull is the full width of the bottom edge. A ram lands when the
		# drawn shape, not the old world circle, touches that line.
		if e.weapon_range <= 1.0:
			var reach := _body_r(e)
			if _project(Vector2(e.x, e.y)).y + Shapes.shape_bottom(e.kind, reach) >= line_screen:
				hurt(e.attack)
				kill_enemy(e, "ram")


func _step_mine(e: Enemy, dt: float, line_y: float, margin: float) -> void:
	# An armed mine should settle so the blast spot is readable.
	var drag := _pulse_drag(e)
	_weave(e, dt * drag, _width, margin, 0.2 if e.armed else 0.55)
	if not e.armed:
		e.y += e.forward * dt * drag
		if e.y >= line_y * float(Balance.getv("enemy.mine_arm")):
			e.armed = true
			e.fuse = float(Balance.getv("enemy.mine_fuse"))
		return
	e.y += e.forward * 0.35 * dt * drag
	e.fuse -= dt
	if e.fuse <= 0.0:
		var at := Vector2(e.x, e.y)
		var atk := e.attack
		e.armed = false
		e.gone = true
		_alive -= 1
		_mine_blast(atk, at)


func _step_cross(e: Enemy, dt: float, line_y: float) -> void:
	var drag := _pulse_drag(e)
	var host := _locked_host(e)
	if host == null:
		e.y += e.forward * dt * drag
		_weave(e, dt * drag, _width, 40.0, 0.45)
	else:
		var dest := Vector2(host.x, host.y - 36.0)
		var pos := Vector2(e.x, e.y)
		var dist := pos.distance_to(dest)
		e.x = move_toward(e.x, dest.x, e.side * dt * drag)
		e.y = move_toward(e.y, dest.y, e.forward * dt * drag)
		e.vx = 0.0
		# Healing starts once it is actually on the ship, not from across the field.
		if dist <= 80.0:
			host.hp = minf(host.hp_max, host.hp + host.hp_max * _cross_heal_frac(host) * dt)
	e.x = clampf(e.x, 40.0, _width - 40.0)
	if e.y >= line_y:
		kill_enemy(e, "slip")


func _locked_host(e: Enemy) -> Enemy:
	var current := _by_id(e.host_id)
	if current != null and not current.gone and current.kind != "cross" and current.kind != "mine":
		var rival := _heal_host(e.id)
		# Stay put unless another ship is clearly fuller. A damage tick should not yank it.
		if rival == null or rival.id == current.id or rival.hp < current.hp * 1.35:
			return current
	var pick := _heal_host(e.id)
	e.host_id = pick.id if pick != null else -1
	return pick


func _cross_heal_frac(host: Enemy) -> float:
	var rate := float(Balance.getv("enemy.cross_heal"))
	if host.kind != "hex":
		return rate
	# A full 6% of the boss refills it faster than an early gun can hurt it.
	# The first boss gets a fraction of that rate. Later bosses climb back up.
	var every := maxi(int(Balance.getv("boss.every")), 1)
	var which := maxi(int(round_num) / every, 1)
	var start := float(Balance.getv("enemy.cross_boss_heal"))
	var step := float(Balance.getv("enemy.cross_boss_step"))
	return rate * clampf(start + step * float(which - 1), 0.0, 1.0)


func _heal_host(self_id: int) -> Enemy:
	var best: Enemy = null
	var best_hp := -1.0
	for e in enemies:
		if e.gone or e.id == self_id or e.kind == "cross" or e.kind == "mine":
			continue
		if e.hp > best_hp:
			best_hp = e.hp
			best = e
	return best


func _mine_blast(amount: float, at: Vector2) -> void:
	hurt(amount)
	arcs.append({"pts": [at, _player], "life": 0.22, "kind": "enemy"})
	shocks.append({"x": at.x, "y": at.y, "r": 90.0, "life": 0.28, "max": 0.28})


func _tick_fuses(dt: float) -> void:
	var write := 0
	for fuse in _fuses:
		fuse["t"] = float(fuse["t"]) - dt
		if float(fuse["t"]) <= 0.0:
			_mine_blast(float(fuse["atk"]), Vector2(float(fuse["x"]), float(fuse["y"])))
		else:
			_fuses[write] = fuse
			write += 1
	_fuses.resize(write)


func _split_diamond(e: Enemy) -> void:
	var scale := float(Balance.getv("enemy.diamond_split"))
	spawn_enemy("circle", Vector2(e.x - 46.0, e.y), scale, false)
	spawn_enemy("circle", Vector2(e.x + 46.0, e.y), scale, false)


func _refresh_view() -> void:
	var view := Vector2(1280, 720)
	if _field != null and _field.size.x > 4.0 and _field.size.y > 4.0:
		view = _field.size
	var world := Vector2(_width, float(Balance.getv("field.length")))
	var key := Vector4(view.x, view.y, world.x, world.y)
	if key == _view_key and not _hit_r.is_empty():
		return
	_view_key = key
	_view_w = view.x
	_view_cam = ScreenFit.fit_camera(view, world)
	_hit_r.clear()


func _project(world: Vector2) -> Vector2:
	return ScreenFit.project(_view_cam, world)


func _missile_reach() -> float:
	return minf(Profile.missile_reach(), _max_range)


func _reach(path: String) -> float:
	return minf(float(Balance.getv(path)), _max_range)


func _shot_interval(base_path: String, per_path: String) -> float:
	var rate := Formulas.rate_with_level(float(Balance.getv(base_path)), float(Balance.getv(per_path)), match_level) * _haste
	return 1.0 / maxf(rate, 0.05)


func _advance(shot: Shot, dt: float) -> Vector2:
	var prev := Vector2(shot.x, shot.y)
	var step := shot.speed * dt
	var dir := Vector2(cos(shot.ang), sin(shot.ang))
	shot.x += dir.x * step
	shot.y += dir.y * step
	shot.traveled += step
	return prev


func _cache_screens() -> void:
	for e in enemies:
		if e.gone:
			continue
		e.screen = _project(Vector2(e.x, e.y))
		e.screen_r = _body_r(e)


func _hits_segment(e: Enemy, a: Vector2, b: Vector2) -> bool:
	var center := e.screen
	var rad := e.screen_r
	if rad < 0.5:
		center = _project(Vector2(e.x, e.y))
		rad = _body_r(e)
	if not Shapes.segment_hits("circle", center, rad * 1.6, a, b):
		return false
	return Shapes.segment_hits(e.kind, center, rad, a, b)


func _index_enemies() -> void:
	_ids.clear()
	for e in enemies:
		_ids[e.id] = e


func _drone_sees(e: Enemy, origin: Vector2, detect: float) -> bool:
	if e.gone or not _in_front(e.y) or e.y > origin.y + 40.0:
		return false
	return _player.distance_to(Vector2(e.x, e.y)) <= detect


func _body_r(e: Enemy) -> float:
	return _icon_r(e.kind) * e.bulk


func _icon_r(kind: String) -> float:
	if not _hit_r.has(kind):
		_hit_r[kind] = Shapes.icon_radius(kind, _view_w)
	return float(_hit_r[kind])


func _weave(e: Enemy, dt: float, width: float, margin: float, rate: float) -> void:
	e.wobble += dt * 0.7 * rate
	var desired := clampf(e.lane + sin(e.wobble) * e.sway, margin, width - margin)
	var delta := desired - e.x
	# Side speed is the cap. Closing speed eases off as the ship reaches the weave
	# point, so it does not arrive at full speed and tick back the other way.
	var want := clampf(delta * 3.5, -e.side, e.side)
	e.vx = move_toward(e.vx, want, maxf(e.side, 40.0) * 2.5 * dt)
	e.x += e.vx * dt
	if e.x <= margin or e.x >= width - margin:
		e.x = clampf(e.x, margin, width - margin)
		e.vx = 0.0


func _separate(dt: float) -> void:
	var margin := 40.0
	var shove := {}
	var count := enemies.size()
	for i in count:
		var a: Enemy = enemies[i]
		if a.gone or a.kind == "cross":
			continue
		for j in range(i + 1, count):
			var b: Enemy = enemies[j]
			if b.gone or b.kind == "cross":
				continue
			var dy := b.y - a.y
			var min_d := (a.radius + b.radius) * 0.9
			if absf(dy) >= min_d:
				continue
			var dx := b.x - a.x
			if absf(dx) >= min_d:
				continue
			var dist := Vector2(dx, dy).length()
			if dist >= min_d or dist <= 0.01:
				continue
			var push := 1.0 if dx > 0.0 else -1.0
			if absf(dx) < 1.0:
				push = 1.0 if a.id < b.id else -1.0
			# Slide the lanes apart. Do not kick Y, or a shooter steps out of range and walks back in.
			var amount := minf(min_d - dist, 36.0) * dt * 0.85
			shove[a.id] = float(shove.get(a.id, 0.0)) - push * amount
			shove[b.id] = float(shove.get(b.id, 0.0)) + push * amount
	if shove.is_empty():
		return
	for e in enemies:
		if e.gone or not shove.has(e.id):
			continue
		var cap := maxf(e.side, 40.0) * dt * 0.65
		var nudge := clampf(float(shove[e.id]), -cap, cap)
		e.lane = clampf(e.lane + nudge, margin, _width - margin)


func _fx(dt: float) -> void:
	for floater in floaters:
		floater["y"] = float(floater["y"]) - 42.0 * dt
		floater["life"] = float(floater["life"]) - dt
	_keep_life(floaters)
	for shock in shocks:
		shock["life"] = float(shock["life"]) - dt
	_keep_life(shocks)
	for arc in arcs:
		arc["life"] = float(arc["life"]) - dt
	_keep_life(arcs)


func _keep_enemies() -> void:
	var write := 0
	for e in enemies:
		if not e.gone:
			enemies[write] = e
			write += 1
	enemies.resize(write)
	_alive = write


func _keep_shots() -> void:
	var write := 0
	for shot in shots:
		if shot.life >= 0.0:
			shots[write] = shot
			write += 1
	shots.resize(write)


func _keep_life(list: Array) -> void:
	var write := 0
	for item in list:
		if float(item["life"]) > 0.0:
			list[write] = item
			write += 1
	list.resize(write)


func deal(e: Enemy, raw: float, pen: float, cause: String) -> void:
	if e.gone or raw <= 0.0:
		return
	if e.kind == "chevron" and not e.event_boss and e.stun <= 0.0 and e.guard <= 0.0:
		e.guard = float(Balance.getv("enemy.chevron_block"))
		e.flash = 0.1
		_floater(e.x, e.y - e.radius, "BLOCK", UIKit.MUTED)
		return
	var defense := e.defense * (1.0 - clampf(e.shred, 0.0, 0.95))
	if e.stun > 0.0:
		var cond := rank("tesla_conductive")
		if cond > 0:
			raw *= 1.0 + float(Balance.getv("upgrades.tesla_conductive_pct")) * float(cond)
	var crit := false
	if cause == "rail" and randf() < Profile.rail_crit_chance():
		raw *= Profile.rail_crit_mult()
		crit = true
	raw *= 1.0 + Profile.hostile_bonus(e.kind)
	var dealt := Formulas.mitigate(raw, defense, pen)
	if e.event_boss:
		e.hp = 1.0
		e.hp_max = 1.0
		event_damage += dealt
		var tier := int(event_damage / 6000.0)
		if tier != event_tier:
			event_tier = tier
			e.defense = 4.0 + float(tier) * 2.4
			e.attack = 1.4 + float(tier) * 0.72
	else:
		e.hp -= dealt
	if cause != "" and cause != "dev":
		var bucket := "laser" if cause == "explode" else cause
		_dmg_by[bucket] = float(_dmg_by.get(bucket, 0.0)) + dealt
	e.flash = 0.1
	var spam := cause == "pulse" or cause == "laser" or cause == "drone"
	if not spam or _sim_t - e.num_at >= 0.22:
		if spam:
			e.num_at = _sim_t
		_floater(e.x, e.y - e.radius, str(int(round(dealt))), UIKit.AMBER if crit else UIKit.TEXT)
	if e.hp <= 0.0 and not e.event_boss:
		kill_enemy(e, cause)


func kill_enemy(e: Enemy, cause: String) -> void:
	if e.gone:
		return
	e.gone = true
	_alive -= 1
	e.hp = 0.0
	kills += 1
	_kill_by[e.kind] = int(_kill_by.get(e.kind, 0)) + 1
	var pay := e.gold + Profile.salvage_bonus()
	gold_run += pay
	Profile.add_gold(pay)
	Profile.add_act_xp(e.xp)
	_gain_xp(e.xp)
	Sfx.play("hit")
	shocks.append({"x": e.x, "y": e.y, "r": e.radius * 2.2, "life": 0.2, "max": 0.2})
	if e.kind == "mine" and e.armed and e.fuse > 0.0:
		_fuses.append({"t": e.fuse, "atk": e.attack, "x": e.x, "y": e.y})
		e.armed = false
	if e.kind == "diamond" and cause != "dev":
		_split_diamond(e)
	var burst := (cause == "laser" and rank("laser_explode") > 0) or (has_combo("cook") and _inside_pulse(Vector2(e.x, e.y)))
	if burst:
		_death_burst(e)


func hurt(amount: float) -> void:
	if not alive or Balance.god_mode:
		return
	var dealt := Formulas.mitigate(amount, defense_now(), 0.0)
	dealt *= 1.0 - Profile.damage_reduction()
	hull -= dealt
	hull_lost += dealt
	if Profile.shake:
		shake = maxf(shake, 7.0)
	_floater(_player.x, _player.y - 36.0, "-%d" % int(round(dealt)), UIKit.DANGER)
	Sfx.play("hull")
	if hull <= 0.0:
		hull = 0.0
		_die()


func sync_hull_max() -> void:
	var max_h := hull_max_now()
	if max_h > hull_max:
		hull += max_h - hull_max
	hull_max = max_h
	hull = clampf(hull, 0.0, maxf(hull_max, 1.0))


func _gain_xp(amount: float) -> void:
	var cap := int(Balance.getv("player.level_cap"))
	if match_level >= cap:
		return
	xp += amount
	while match_level < cap:
		var need := Formulas.xp_needed(float(Balance.getv("xp.match_base")), float(Balance.getv("xp.match_per_level")), match_level)
		if xp < need:
			break
		xp -= need
		match_level += 1
		sync_hull_max()
		if match_level % 2 == 0:
			pending_upgrades += 1
			Sfx.play("level")
	if match_level >= cap:
		xp = 0.0


func _die() -> void:
	if not alive:
		return
	alive = false
	menu_hold = true
	if event_mode:
		_close_event()
		banner = "ATTEMPT OVER"
		banner_life = 4.0
		Sfx.play("dead")
		_show_event_over()
		return
	banner = "HULL LOST"
	banner_life = 4.0
	Sfx.play("dead")
	Profile.note_round(round_num)
	Profile.record_run(_run_report())
	_show_gameover()


func _floater(x: float, y: float, text: String, color: Color) -> void:
	floaters.append({"x": x, "y": y, "text": text, "life": 0.7, "color": color})
	if floaters.size() > 40:
		floaters.pop_front()


func _in_front(y: float) -> bool:
	return y < _player.y - 8.0


func _by_id(id: int) -> Enemy:
	if id < 0 or not _ids.has(id):
		return null
	return _ids[id]


func _aim_at(mode: String, origin: Vector2, reach: float, drone: bool = false, attack: float = -1.0) -> Enemy:
	var best: Enemy = null
	var best_score := 0.0
	var found := false
	for e in enemies:
		var at := Vector2(e.x, e.y)
		if drone:
			if not _drone_sees(e, origin, reach):
				continue
			if attack >= 0.0 and origin.distance_to(at) > attack:
				continue
		elif e.gone or not _in_front(e.y) or origin.distance_to(at) > reach:
			continue
		var score := _aim_score(mode, e, origin, at)
		if not found or score > best_score:
			found = true
			best_score = score
			best = e
	return best


func _aim_score(mode: String, e: Enemy, origin: Vector2, at: Vector2) -> float:
	var dist := origin.distance_to(at)
	match mode:
		"closest":
			return -dist
		"furthest":
			return dist
		"weakest":
			return -e.hp
		"strongest":
			return e.hp
		"first":
			return -(_player.y - e.y)
		_:
			return _threat(e)


func _threat(e: Enemy) -> float:
	var gap := _player.y - e.y
	var lead := 0.35
	var score := 0.0
	if e.kind == "cross":
		# It does not shoot. Leaving it up is what keeps the tank alive.
		score = 28.0 / lead
	elif e.kind == "mine":
		if e.armed:
			score = 0.0
		else:
			var arm_gap := maxf(0.0, _player.y * float(Balance.getv("enemy.mine_arm")) - e.y)
			score = e.attack / maxf(lead, arm_gap / maxf(e.forward, 1.0))
	elif e.weapon_range > 1.0 and gap <= e.weapon_range:
		score = e.attack / lead
	else:
		var dist := maxf(0.0, gap - maxf(e.weapon_range, 0.0))
		score = e.attack / maxf(lead, dist / maxf(e.forward, 1.0))
	if e.marked and score > 0.0:
		score *= float(Balance.getv("enemy.mark_hp"))
	return score


func _nearest(origin: Vector2, reach: float) -> Enemy:
	var best: Enemy = null
	var best_d := reach
	for e in enemies:
		if e.gone or not _in_front(e.y):
			continue
		var dist := origin.distance_to(Vector2(e.x, e.y))
		if dist <= best_d:
			best_d = dist
			best = e
	return best


func _nearest_list(origin: Vector2, count: int, reach: float, ignore_id: int) -> Array:
	var pool: Array = []
	for e in enemies:
		if e.gone or e.id == ignore_id or not _in_front(e.y):
			continue
		if _player.distance_to(Vector2(e.x, e.y)) > reach:
			continue
		pool.append(e)
	pool.sort_custom(func(a, b): return origin.distance_to(Vector2(a.x, a.y)) < origin.distance_to(Vector2(b.x, b.y)))
	if pool.size() > count:
		pool.resize(count)
	return pool


func _damage(weapon: String, bonus_path: String = "") -> float:
	var dmg := Formulas.linear_level(float(Balance.getv(weapon + ".damage")), float(Balance.getv(weapon + ".damage_per_level")), match_level)
	dmg *= Profile.damage_multiplier(weapon)
	if not bonus_path.is_empty():
		dmg *= 1.0 + float(Balance.getv(bonus_path)) * float(rank(weapon + "_damage"))
	dmg *= Alliances.weapon_mul(weapon)
	return dmg


func _build_ui() -> void:
	_field = FieldView.new()
	_field.battle = self
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_field)
	_hud = PanelContainer.new()
	_hud.add_theme_stylebox_override("panel", UIKit.glass_box())
	add_child(_hud)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	_hud.add_child(col)
	_hull_label = UIKit.label("HULL", 16, UIKit.TEXT, true)
	col.add_child(_hull_label)
	_hull_fill = _bar(col, UIKit.DANGER)
	_meta_label = UIKit.label("", 14, UIKit.MUTED, true)
	col.add_child(_meta_label)
	_xp_fill = _bar(col, UIKit.CYAN)
	_act_label = UIKit.label("", 13, UIKit.AMBER, true)
	col.add_child(_act_label)
	_act_fill = _bar(col, UIKit.AMBER)
	_pass_through(_hud)
	_pause_btn = UIKit.button("SET", false)
	_pause_btn.custom_minimum_size = Vector2(64, 44)
	_pause_btn.pressed.connect(toggle_pause)
	add_child(_pause_btn)
	_build_tray()
	_layout_chrome()
	_pause_layer = _overlay()
	_upgrade_layer = _overlay()
	_over_layer = _overlay()
	_build_pause()


func _pass_through(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_pass_through(child)


func _bar(parent: Node, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.custom_minimum_size = Vector2(0, 6)
	bg.color = Color(1, 1, 1, 0.08)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.anchor_right = 0.0
	bg.add_child(fill)
	return fill


func _build_tray() -> void:
	var tray := PanelContainer.new()
	tray.name = "Tray"
	tray.mouse_filter = Control.MOUSE_FILTER_STOP
	tray.add_theme_stylebox_override("panel", UIKit.panel_box())
	add_child(tray)
	_tray = tray
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	tray.add_child(box)
	var toggle := UIKit.button("HIDE", false)
	toggle.custom_minimum_size = Vector2(0, UIKit.px(36))
	toggle.add_theme_font_size_override("font_size", int(round(UIKit.px(13.0))))
	toggle.pressed.connect(func() -> void:
		_tray_open = not _tray_open
		if not _tray_open:
			_inspect = ""
			_close_card()
		_tray_row.visible = _tray_open
		toggle.text = "HIDE" if _tray_open else "WEAPONS"
		_layout_chrome()
	)
	box.add_child(toggle)
	_tray_toggle = toggle
	_tray_row = GridContainer.new()
	_tray_row.columns = 3
	_tray_row.add_theme_constant_override("h_separation", 4)
	_tray_row.add_theme_constant_override("v_separation", 4)
	box.add_child(_tray_row)
	_refresh_tray()


func _refresh_tray() -> void:
	if _tray_row == null:
		return
	for child in _tray_row.get_children():
		child.queue_free()
	for kind in ["rail", "missile", "laser", "tesla", "drone", "pulse"]:
		_tray_row.add_child(_weapon_button(kind))


func _weapon_button(kind: String) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.clip_contents = true
	var side := _chrome_size()
	button.custom_minimum_size = Vector2(side, side)
	var glyph := Glyph.new()
	# Set this before the glyph enters the tree, or it assumes a 64px icon
	# and draws out of the slot onto its neighbors.
	glyph.custom_minimum_size = Vector2(side, side)
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.kind = kind
	glyph.dim = kind != "rail" and not owned.get(kind, false)
	glyph.picked = kind == _inspect
	button.add_child(glyph)
	button.pressed.connect(func() -> void:
		_toggle_inspect(kind)
	)
	return button


func _toggle_inspect(kind: String) -> void:
	if _inspect == kind:
		_inspect = ""
		_close_card()
	else:
		_inspect = kind
		_open_card(kind)
	_refresh_tray()
	_layout_chrome()
	call_deferred("_layout_chrome")


func _close_card() -> void:
	if _card != null:
		_card.queue_free()
	_card = null
	_stat_label = null


func _open_card(kind: String) -> void:
	_close_card()
	var card := PanelContainer.new()
	card.name = "WeaponCard"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", UIKit.panel_box())
	card.custom_minimum_size = Vector2(UIKit.px(250), 0)
	add_child(card)
	_card = card
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var title := UIKit.label(_weapon_name(kind).to_upper(), 16, UIKit.AMBER, true, true)
	col.add_child(title)
	_stat_label = UIKit.label("", 13, UIKit.TEXT, true)
	_stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stat_label.custom_minimum_size = Vector2(UIKit.px(230), 0)
	col.add_child(_stat_label)
	_fill_stats()
	if not owned.get(kind, false):
		return
	if kind == "pulse":
		col.add_child(UIKit.label("Hits each ship once, and slows whatever the wave covers.", 13, UIKit.MUTED, true))
		return
	col.add_child(UIKit.label("TARGET", 12, UIKit.MUTED, true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	col.add_child(grid)
	for pair in [["closest", "CLOSE"], ["furthest", "FAR"], ["weakest", "WEAK"], ["strongest", "STRONG"], ["first", "FIRST"], ["threat", "THREAT"]]:
		grid.add_child(_aim_button(kind, str(pair[0]), str(pair[1])))


func _aim_button(kind: String, mode: String, label: String) -> Button:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(UIKit.px(74), UIKit.px(30))
	button.add_theme_font_override("font", UIKit.font_mono())
	button.add_theme_font_size_override("font_size", int(round(UIKit.px(11.0))))
	var on := Profile.aim_for(kind) == mode
	var box := StyleBoxFlat.new()
	box.bg_color = UIKit.PANEL
	box.border_color = UIKit.AMBER if on else UIKit.LINE
	box.set_border_width_all(2 if on else 1)
	box.set_corner_radius_all(2)
	box.content_margin_left = 4
	box.content_margin_right = 4
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", box)
	button.add_theme_stylebox_override("pressed", box)
	button.add_theme_color_override("font_color", UIKit.AMBER if on else UIKit.TEXT)
	button.pressed.connect(func() -> void:
		Profile.set_aim(kind, mode)
		if kind == "laser":
			_laser_id = -1
			_laser_switch = 0.0
		_open_card(kind)
		call_deferred("_layout_chrome")
	)
	return button


func _fill_stats() -> void:
	if _stat_label == null or _inspect == "":
		return
	_stat_label.text = _stat_text(_inspect)


func _stat_text(kind: String) -> String:
	if not owned.get(kind, false):
		if kind == "rail":
			return "Fitted."
		return "Not fitted.\nUnlocks at act %d." % int(Balance.getv("unlock." + kind))
	match kind:
		"rail":
			var rate := 1.0 / _shot_interval("rail.rate", "rail.rate_per_level")
			var text := "DAMAGE  %d\nRATE  %.2f /s\nRANGE  %d\nPIERCE  %d" % [int(round(_damage("rail", "upgrades.rail_damage_pct"))), rate, int(_reach("rail.range")), rank("rail_pierce")]
			if rank("rail_static") > 0:
				text += "\nSTATIC  %d%%" % int(round(float(Balance.getv("upgrades.rail_static_frac")) * 100.0))
			text += "\nCRIT  %.1f%%\nx%.2f" % [Profile.rail_crit_chance() * 100.0, Profile.rail_crit_mult()]
			return text
		"missile":
			var reload := Formulas.reload_time(float(Balance.getv("missile.reload")), float(Balance.getv("upgrades.missile_reload_sec")), rank("missile_reload"), float(Balance.getv("missile.reload_min"))) / _haste
			var text := "DAMAGE  %d\nRELOAD  %.2fs\nRANGE  %d\nSPEED  %d\nCOUNT  %d\nBLAST  %d" % [int(round(_damage("missile"))), reload, int(_missile_reach()), int(Profile.missile_speed()), Profile.missile_count(), int(round(float(Balance.getv("missile.aoe")) * pow(1.0 + float(Balance.getv("upgrades.missile_aoe_pct")), float(rank("missile_aoe")))))]
			text += "\nLOCKS  one ship each"
			if rank("missile_split") > 0:
				text += "\nSPLIT  %d" % (int(Balance.getv("upgrades.missile_split_per")) * rank("missile_split"))
			return text
		"laser":
			var interval := float(Balance.getv("laser.tick")) * pow(float(Balance.getv("upgrades.laser_rate_factor")), float(rank("laser_rate"))) / _haste
			return "DAMAGE  %d / tick\nRATE  %.2f /s\nRANGE  %d\nSHRED  %d%%" % [int(round(_damage("laser"))), 1.0 / maxf(interval, 0.05), int(_reach("laser.range")), int(round(Profile.laser_shred() * 100.0))]
		"tesla":
			var rate := 1.0 / _shot_interval("tesla.rate", "tesla.rate_per_level")
			var arcs := Formulas.count_with_rank(int(Balance.getv("tesla.bounces")), int(Balance.getv("upgrades.tesla_targets_per")), rank("tesla_targets"))
			return "DAMAGE  %d\nRATE  %.2f /s\nRANGE  %d\nSTUN  %.1fs\nARCS  %d" % [int(round(_damage("tesla", "upgrades.tesla_damage_pct"))), rate, int(_reach("tesla.range")), Profile.tesla_stun(), arcs]
		"drone":
			var rate := 1.0 / _shot_interval("drone.rate", "drone.rate_per_level")
			var count := Formulas.count_with_rank(int(Balance.getv("drone.count")), int(Balance.getv("upgrades.drone_count_per")), rank("drone_count"))
			return "DAMAGE  %d\nRATE  %.2f /s\nDRONES  %d\nDETECT  %d\nATTACK  %d" % [int(round(_damage("drone", "upgrades.drone_damage_pct"))), rate, count, int(_reach("drone.detect")), int(minf(float(Balance.getv("drone.range")), _reach("drone.detect")))]
		"pulse":
			var reload := float(Balance.getv("pulse.reload")) / _haste
			return "DAMAGE  %d\nRELOAD  %.2fs\nLENGTH  %d\nSPEED  %d\nSLOW  %d%%" % [int(round(_damage("pulse", "upgrades.pulse_damage_pct"))), reload, int(pulse_length()), int(Balance.getv("pulse.speed")), int(round(pulse_slow() * 100.0))]
	return ""


func _chrome_size() -> float:
	var w := size.x if size.x > 2.0 else get_viewport_rect().size.x
	var h := size.y if size.y > 2.0 else get_viewport_rect().size.y
	var s := ScreenFit.px(w, 1.0)
	if h > w * 1.15:
		return clampf((w - 48.0) / 8.0, 36.0 * s, 46.0 * s)
	return clampf(w / 36.0, 28.0 * s, 40.0 * s)


func _layout_chrome() -> void:
	if _field == null or _tray == null or _hud == null:
		return
	_anchor_full(self)
	var h := size.y if size.y > 2.0 else get_viewport_rect().size.y
	var w := size.x if size.x > 2.0 else get_viewport_rect().size.x
	var s := ScreenFit.px(w, 1.0)
	var portrait := h > w * 1.15
	_span(_field, 0.0, 1.0, 0.0, 0.0)
	var pad := 10.0 * s
	_pin_corner(_tray, pad, pad)
	if _card != null and is_instance_valid(_card):
		var tray_size := _tray.get_combined_minimum_size()
		var card_size := _card.get_combined_minimum_size()
		var gap := 8.0
		var room := w - pad * 3.0 - tray_size.x
		_card.anchor_left = 0.0
		_card.anchor_right = 0.0
		_card.anchor_top = 1.0
		_card.anchor_bottom = 1.0
		if card_size.x + gap < room:
			_card.offset_left = pad + tray_size.x + gap
			_card.offset_right = _card.offset_left + card_size.x
			_card.offset_bottom = -pad
			_card.offset_top = -pad - card_size.y
		else:
			var card_w := minf(card_size.x, w - pad * 2.0)
			_card.offset_left = pad
			_card.offset_right = pad + card_w
			_card.offset_bottom = -pad - tray_size.y - gap
			_card.offset_top = _card.offset_bottom - card_size.y
	var btn_w := maxf(64.0 * s, _pause_btn.custom_minimum_size.x if _pause_btn != null else 64.0)
	var max_box := maxf(w - pad * 3.0 - btn_w, 120.0)
	var box_w := clampf(w * (0.58 if portrait else 0.42), 180.0 * s, minf(300.0 * s if portrait else 340.0 * s, max_box))
	if portrait:
		var glass := UIKit.glass_box()
		glass.bg_color.a = 0.9
		glass.border_color.a = 0.85
		_hud.add_theme_stylebox_override("panel", glass)
	_hud.anchor_left = 0.0
	_hud.anchor_right = 0.0
	_hud.anchor_top = 0.0
	_hud.anchor_bottom = 0.0
	_hud.offset_left = pad
	_hud.offset_top = pad
	_hud.offset_right = pad + box_w
	_hud.offset_bottom = pad + _hud.get_combined_minimum_size().y
	if _pause_btn != null:
		var bw := maxf(64.0 * s, _pause_btn.custom_minimum_size.x)
		var bh := maxf(44.0 * s, _pause_btn.custom_minimum_size.y)
		_pause_btn.anchor_left = 1.0
		_pause_btn.anchor_right = 1.0
		_pause_btn.anchor_top = 0.0
		_pause_btn.anchor_bottom = 0.0
		_pause_btn.offset_right = -pad
		_pause_btn.offset_left = -pad - bw
		_pause_btn.offset_top = pad
		_pause_btn.offset_bottom = pad + bh
	# Field fills to the top. The readout sits over it and does not take a row.
	move_child(_field, 0)
	for node in [_hud, _pause_btn, _tray, _card, _pause_layer, _upgrade_layer, _over_layer]:
		if node != null and node.get_parent() == self:
			move_child(node, get_child_count() - 1)
	var side := _chrome_size()
	if absf(side - _chrome) > 0.5:
		_chrome = side
		_refresh_tray()
		_pin_corner(_tray, pad, pad)


func _pin_corner(node: Control, left: float, bottom: float) -> void:
	var box := node.get_combined_minimum_size()
	node.anchor_left = 0.0
	node.anchor_right = 0.0
	node.anchor_top = 1.0
	node.anchor_bottom = 1.0
	node.offset_left = left
	node.offset_right = left + box.x
	node.offset_bottom = -bottom
	node.offset_top = -bottom - box.y


func _span(node: Control, top_anchor: float, bottom_anchor: float, top_off: float, bottom_off: float) -> void:
	node.anchor_left = 0.0
	node.anchor_right = 1.0
	node.anchor_top = top_anchor
	node.anchor_bottom = bottom_anchor
	node.offset_left = 0.0
	node.offset_right = 0.0
	node.offset_top = top_off
	node.offset_bottom = bottom_off


func _overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.visible = false
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	return layer


func toggle_pause() -> void:
	if not alive or upgrade_open:
		return
	pause_open = not pause_open
	menu_hold = pause_open
	_pause_layer.visible = pause_open
	if pause_open:
		var act := _pause_layer.find_child("ActReadout", true, false)
		if act is Label:
			act.text = Profile.act_line()
		var fill := _pause_layer.find_child("ActFill", true, false)
		if fill is ColorRect:
			fill.anchor_right = Profile.act_ratio()


func _build_pause() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(center)
	var box := VBoxContainer.new()
	var w := get_viewport_rect().size.x
	box.custom_minimum_size = Vector2(clampf(w - 48.0, 260.0, 440.0), 0)
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	box.add_child(UIKit.label("HOLDING", 28, UIKit.AMBER, false, true))
	box.add_child(UIKit.label("The field is paused. Gold already earned stays with you.", 16, UIKit.MUTED))
	var act := UIKit.label(Profile.act_line(), 16, UIKit.AMBER, true)
	act.name = "ActReadout"
	box.add_child(act)
	var act_bar := UIKit.progress_bar(Profile.act_ratio(), UIKit.AMBER)
	var act_fill := act_bar.get_node("Fill")
	act_fill.name = "ActFill"
	box.add_child(act_bar)
	box.add_child(UIKit.label(Profile.act_title(), 16, UIKit.AMBER, false, true))
	box.add_child(UIKit.label(Profile.act_lore(), 15, UIKit.MUTED))
	box.add_child(UIKit.label("Sound", 16, UIKit.MUTED))
	box.add_child(UIKit.volume_row())
	box.add_child(UIKit.label("Music", 16, UIKit.MUTED))
	box.add_child(UIKit.volume_row("music"))
	var resume := UIKit.button("RESUME", true)
	resume.pressed.connect(toggle_pause)
	box.add_child(resume)
	var abandon := UIKit.button("ABANDON RUN", false)
	abandon.pressed.connect(_abandon)
	box.add_child(abandon)


func _open_upgrade() -> void:
	if upgrade_open or pending_upgrades <= 0:
		return
	upgrade_open = true
	menu_hold = true
	pause_open = false
	_pause_layer.visible = false
	for child in _upgrade_layer.get_children():
		if not (child is ColorRect):
			child.queue_free()
	var view := get_viewport_rect().size
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(clampf(view.x - 48.0, 260.0, 520.0), 0)
	col.add_child(UIKit.label("CHOOSE AN UPGRADE", 26, UIKit.AMBER, false, true))
	col.add_child(UIKit.label("Level %d. Three offers, one pick." % match_level, 16, UIKit.MUTED))
	for card in _roll_cards():
		var button := UIKit.button(card["title"] + "\n" + card["body"], false)
		button.custom_minimum_size = Vector2(0, ScreenFit.px(view.x, 56.0))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_pick.bind(card["id"]))
		col.add_child(button)
	if view.y > view.x * 1.15:
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.offset_left = 16
		center.offset_right = -16
		center.offset_top = 24
		center.offset_bottom = -24
		_upgrade_layer.add_child(center)
		center.add_child(col)
	else:
		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_right", 16)
		margin.add_theme_constant_override("margin_top", 24)
		margin.add_theme_constant_override("margin_bottom", 24)
		_upgrade_layer.add_child(margin)
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		margin.add_child(scroll)
		var center := CenterContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(center)
		center.add_child(col)
	_upgrade_layer.visible = true


func _pick(card_id: String) -> void:
	_apply_card(card_id)
	pending_upgrades = maxi(pending_upgrades - 1, 0)
	upgrade_open = false
	_upgrade_layer.visible = false
	menu_hold = false
	Sfx.play("ui")
	_refresh_tray()


func has_combo(id: String) -> bool:
	return bool(combos.get(id, false))


func _inside_pulse(at: Vector2) -> bool:
	for wave in pulses:
		if _wave_covers(wave, at.x, at.y):
			return true
	return false


func _wave_covers(wave: Pulse, x: float, y: float) -> bool:
	return y >= wave.front and y <= wave.back


func _pulse_drag(e: Enemy) -> float:
	var slow := 0.0
	for wave in pulses:
		if _wave_covers(wave, e.x, e.y):
			slow = maxf(slow, wave.slow)
	return 1.0 - slow


func _pulse_busy() -> bool:
	for e in enemies:
		if not e.gone and _inside_pulse(Vector2(e.x, e.y)):
			return true
	return false


func _pulse_target(origin: Vector2, attack: float) -> Enemy:
	var found := _pulse_targets(origin, attack, 1)
	return found[0] if not found.is_empty() else null


func _pulse_targets(origin: Vector2, attack: float, count: int) -> Array:
	var pool: Array = []
	for e in enemies:
		if e.gone or not _inside_pulse(Vector2(e.x, e.y)):
			continue
		if origin.distance_to(Vector2(e.x, e.y)) > attack:
			continue
		pool.append(e)
	pool.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return origin.distance_to(Vector2(a.x, a.y)) < origin.distance_to(Vector2(b.x, b.y))
	)
	if pool.size() > count:
		pool.resize(count)
	return pool


func _escort_point(index: int, count: int) -> Vector2:
	var side := -1.0 if index % 2 == 0 else 1.0
	if count <= 1:
		side = 0.0
	var y := _player.y - pulse_length() * 0.5
	if not pulses.is_empty():
		var wave: Pulse = pulses[0]
		y = (wave.front + wave.back) * 0.5
	var x := _width * 0.5 + side * (_width * 0.5 - 70.0)
	return Vector2(clampf(x, 36.0, _width - 36.0), y)


func _relay_list(origin: Vector2, count: int, reach: float, ignore_id: int) -> Array:
	var pool: Array = []
	for e in enemies:
		if e.gone or e.id == ignore_id or not _in_front(e.y):
			continue
		if _player.distance_to(Vector2(e.x, e.y)) > reach:
			continue
		pool.append(e)
	pool.sort_custom(func(a, b):
		var a_stun := 0 if a.stun > 0.0 else 1
		var b_stun := 0 if b.stun > 0.0 else 1
		if a_stun != b_stun:
			return a_stun < b_stun
		return origin.distance_to(Vector2(a.x, a.y)) < origin.distance_to(Vector2(b.x, b.y))
	)
	if pool.size() > count:
		pool.resize(count)
	return pool


func _drone_snap(target: Enemy) -> void:
	for unit in drones:
		if not unit.alive:
			continue
		deal(target, _damage("drone", "upgrades.drone_damage_pct"), 0.0, "drone")
		arcs.append({"pts": [Vector2(unit.x, unit.y), Vector2(target.x, target.y)], "life": 0.07, "kind": "drone"})
		return


func _death_burst(e: Enemy) -> void:
	var radius := float(Balance.getv("laser.explode_radius"))
	var raw := e.hp_max * float(Balance.getv("laser.explode_hp_frac"))
	for other in enemies:
		if other == e or other.gone:
			continue
		if Vector2(other.x, other.y).distance_to(Vector2(e.x, e.y)) <= radius:
			deal(other, raw, 0.0, "explode")
	shocks.append({"x": e.x, "y": e.y, "r": radius, "life": 0.25, "max": 0.25})


func _offer_combos(pool: Array) -> void:
	for spec in Combos.all():
		var id := str(spec["id"])
		if not Profile.combos.has(id) or has_combo(id):
			continue
		if rank(str(spec["a"])) < int(Balance.getv("upgrades." + str(spec["a"]) + "_max")):
			continue
		if rank(str(spec["b"])) < int(Balance.getv("upgrades." + str(spec["b"]) + "_max")):
			continue
		if str(spec["left"]) != "rail" and not owned.get(str(spec["left"]), false):
			continue
		if str(spec["right"]) != "rail" and not owned.get(str(spec["right"]), false):
			continue
		pool.append({"id": "combo_" + id, "title": str(spec["title"]), "body": str(spec["detail"]), "weight": 4})


func _roll_cards() -> Array:
	var pool: Array = []
	for weapon in ["missile", "laser", "tesla", "drone", "pulse"]:
		if Profile.weapon_unlocked(weapon) and not owned.get(weapon, false):
			pool.append({"id": "acq_" + weapon, "title": "ARM " + _weapon_name(weapon).to_upper(), "body": _acquire_body(weapon), "weight": 5})
	_add_upgrade(pool, "rail_damage", "rail", "RAIL DAMAGE", "Damage +15% for the railgun.", int(Balance.getv("upgrades.rail_damage_max")))
	_add_upgrade(pool, "rail_pierce", "rail", "PIERCE", "Bolts continue into another ship at half damage.", int(Balance.getv("upgrades.rail_pierce_max")))
	_add_upgrade(pool, "rail_static", "rail", "STATIC", "The round is charged. On a hit it jumps to one nearby ship for 25% damage.", int(Balance.getv("upgrades.rail_static_max")))
	_add_upgrade(pool, "missile_aoe", "missile", "WIDER BLAST", "Explosion radius +15%.", int(Balance.getv("upgrades.missile_aoe_max")))
	_add_upgrade(pool, "missile_reload", "missile", "FASTER RELOAD", "Missiles reload 0.55 seconds faster.", int(Balance.getv("upgrades.missile_reload_max")))
	_add_upgrade(pool, "missile_split", "missile", "SPLIT", "On impact, extra missiles break away. Each one locks a different ship, a little smaller, at half damage.", int(Balance.getv("upgrades.missile_split_max")))
	_add_upgrade(pool, "laser_rate", "laser", "FASTER BEAM", "The laser ticks damage more often.", int(Balance.getv("upgrades.laser_rate_max")))
	_add_upgrade(pool, "laser_reflect", "laser", "REFLECT", "The beam jumps to another ship at half damage.", int(Balance.getv("upgrades.laser_reflect_max")))
	_add_upgrade(pool, "laser_explode", "laser", "DETONATE", "Ships destroyed by the laser burst for 18% of their hull.", int(Balance.getv("upgrades.laser_explode_max")))
	_add_upgrade(pool, "tesla_damage", "tesla", "TESLA DAMAGE", "Zap damage +12%.", int(Balance.getv("upgrades.tesla_damage_max")))
	_add_upgrade(pool, "tesla_targets", "tesla", "MORE ARCS", "The chain hits 1 more ship.", int(Balance.getv("upgrades.tesla_targets_max")))
	_add_upgrade(pool, "tesla_conductive", "tesla", "CONDUCTIVE", "While a ship is stunned, every weapon hits it 15% harder.", int(Balance.getv("upgrades.tesla_conductive_max")))
	_add_upgrade(pool, "drone_damage", "drone", "DRONE DAMAGE", "Each drone hits 12% harder.", int(Balance.getv("upgrades.drone_damage_max")))
	_add_upgrade(pool, "drone_count", "drone", "MORE DRONES", "Launch 1 more drone.", int(Balance.getv("upgrades.drone_count_max")))
	_add_upgrade(pool, "drone_missiles", "drone", "DRONE MISSILES", "Each drone gains a missile every 2 seconds.", int(Balance.getv("upgrades.drone_missiles_max")))
	_add_upgrade(pool, "pulse_damage", "pulse", "HEAVIER PULSE", "The wave hits harder on contact.", int(Balance.getv("upgrades.pulse_damage_max")))
	_add_upgrade(pool, "pulse_length", "pulse", "LONGER WAVE", "The wave is 250 longer.", int(Balance.getv("upgrades.pulse_length_max")))
	_add_upgrade(pool, "pulse_slow", "pulse", "HEAVIER WAKE", "Ships in the wave are slowed a further 5%.", int(Balance.getv("upgrades.pulse_slow_max")))
	_offer_combos(pool)
	if pool.size() < 3:
		pool.append({"id": "util_heal", "title": "PATCH THE HULL", "body": "Restore %d%% of max hull." % int(float(Balance.getv("utility.heal_frac")) * 100.0), "weight": 2})
		pool.append({"id": "util_gold", "title": "SCAVENGE", "body": "Bank bonus gold for research.", "weight": 2})
		if overclock < int(Balance.getv("utility.overclock_max")):
			pool.append({"id": "util_overclock", "title": "OVERCLOCK", "body": "All weapons fire 8% faster for the rest of the run.", "weight": 2})
	var chosen: Array = []
	var working := pool.duplicate()
	while chosen.size() < 3 and not working.is_empty():
		var total := 0
		for card in working:
			total += int(card["weight"])
		var roll := randi() % maxi(total, 1)
		var acc := 0
		var index := 0
		for i in working.size():
			acc += int(working[i]["weight"])
			if roll < acc:
				index = i
				break
		chosen.append(working[index])
		working.remove_at(index)
	return chosen


func _add_upgrade(pool: Array, key: String, weapon: String, title: String, body: String, max_rank: int) -> void:
	if weapon != "rail" and not owned.get(weapon, false):
		return
	if rank(key) >= max_rank:
		return
	pool.append({
		"id": "up_" + key,
		"title": "%s  %d/%d" % [title, rank(key) + 1, max_rank],
		"body": body,
		"weight": 2,
	})


func _apply_card(card_id: String) -> void:
	if card_id.begins_with("acq_"):
		var weapon := card_id.trim_prefix("acq_")
		owned[weapon] = true
		banner = _weapon_name(weapon).to_upper() + " ONLINE"
		banner_life = 1.6
		return
	if card_id.begins_with("up_"):
		var key := card_id.trim_prefix("up_")
		ranks[key] = rank(key) + 1
		banner = key.replace("_", " ").to_upper()
		banner_life = 1.1
		return
	if card_id.begins_with("combo_"):
		var combo_id := card_id.trim_prefix("combo_")
		combos[combo_id] = true
		banner = str(Combos.get_spec(combo_id).get("title", "COMBO"))
		banner_life = 1.6
		return
	match card_id:
		"util_heal":
			sync_hull_max()
			hull = minf(hull_max, hull + hull_max * float(Balance.getv("utility.heal_frac")))
		"util_gold":
			var bonus := float(Balance.getv("utility.gold")) + float(round_num)
			gold_run += bonus
			Profile.add_gold(bonus)
		"util_overclock":
			overclock = mini(overclock + 1, int(Balance.getv("utility.overclock_max")))


func _run_report() -> Dictionary:
	var only_rail := true
	var fitted := 1
	for weapon in ["missile", "laser", "tesla", "drone", "pulse"]:
		if owned.get(weapon, false):
			only_rail = false
			fitted += 1
	return {
		"kills": _kill_by.duplicate(),
		"damage": _dmg_by.duplicate(),
		"round": round_num,
		"level": match_level,
		"kills_n": kills,
		"gold": int(gold_run),
		"hull_lost": int(round(hull_lost)),
		"rail_only": only_rail,
		"full_fit": fitted >= 6,
		"low_hull": _low_round > 0 and round_num > _low_round,
	}


func _show_gameover() -> void:
	_clear_over()
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -190
	box.offset_right = 190
	box.offset_top = -250
	box.offset_bottom = 300
	box.add_theme_constant_override("separation", 8)
	_over_layer.add_child(box)
	box.add_child(UIKit.label("LINE BROKEN", 30, UIKit.DANGER, false, true))
	box.add_child(UIKit.label("Round %d    Level %d" % [round_num, match_level], 18, UIKit.TEXT, true))
	box.add_child(UIKit.label("Score %s" % _score_text(_run_score_now()), 18, UIKit.AMBER, true))
	box.add_child(UIKit.label("%d kills    %d gold banked" % [kills, int(gold_run)], 16, UIKit.MUTED, true))
	box.add_child(UIKit.label(Profile.act_line(), 16, UIKit.AMBER, true))
	box.add_child(UIKit.progress_bar(Profile.act_ratio(), UIKit.AMBER))
	box.add_child(UIKit.label(Profile.act_title(), 16, UIKit.AMBER, false, true))
	box.add_child(UIKit.label(Profile.act_lore(), 15, UIKit.MUTED))
	box.add_child(UIKit.label(Profile.next_unlock_label(), 16, UIKit.MUTED))
	box.add_child(UIKit.label(Profile.mastery_label(), 16, UIKit.MUTED))
	if not Profile.recent_feats.is_empty():
		var gained := 0
		var names: PackedStringArray = []
		for spec in Profile.recent_feats:
			gained += int(spec["points"])
			names.append(str(spec["title"]))
		Profile.recent_feats.clear()
		box.add_child(UIKit.label("+%d feat points" % gained, 16, UIKit.AMBER, true))
		box.add_child(UIKit.label(", ".join(names), 15, UIKit.TEXT))
	var stats := UIKit.button("RUN STATS", false)
	stats.pressed.connect(_show_run_stats)
	box.add_child(stats)
	var again := UIKit.button("DEPLOY AGAIN", true)
	again.pressed.connect(func() -> void: leave.emit(true))
	box.add_child(again)
	var menu := UIKit.button("MAIN SCREEN", false)
	menu.pressed.connect(func() -> void: leave.emit(false))
	box.add_child(menu)
	_over_layer.visible = true


func _show_run_stats() -> void:
	_clear_over()
	var view := get_viewport_rect().size
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	var edge := 16
	margin.add_theme_constant_override("margin_left", edge)
	margin.add_theme_constant_override("margin_right", edge)
	margin.add_theme_constant_override("margin_top", edge)
	margin.add_theme_constant_override("margin_bottom", edge)
	_over_layer.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(clampf(view.x - 48.0, 260.0, 420.0), 0)
	center.add_child(col)
	col.add_child(UIKit.label("RUN STATS", 26, UIKit.AMBER, false, true))
	col.add_child(UIKit.label("Round %d    Level %d" % [round_num, match_level], 16, UIKit.MUTED, true))
	col.add_child(UIKit.label("Score %s" % _score_text(_run_score_now()), 16, UIKit.AMBER, true))
	col.add_child(UIKit.label("DAMAGE", 16, UIKit.AMBER, false, true))
	for weapon in ["rail", "missile", "laser", "tesla", "drone", "pulse"]:
		var dealt := int(round(float(_dmg_by.get(weapon, 0.0))))
		if dealt <= 0 and weapon != "rail" and not owned.get(weapon, false):
			continue
		col.add_child(UIKit.label(_stat_row(_weapon_name(weapon), dealt), 16, UIKit.TEXT, true))
	col.add_child(UIKit.label("KILLS", 16, UIKit.AMBER, false, true))
	var any_kill := false
	for kind in ["circle", "triangle", "square", "rect", "diamond", "chevron", "cross", "mine", "hex"]:
		var count := int(_kill_by.get(kind, 0))
		if count <= 0:
			continue
		any_kill = true
		col.add_child(UIKit.label(_stat_row(_kind_name(kind), count), 16, UIKit.TEXT, true))
	if not any_kill:
		col.add_child(UIKit.label("None", 16, UIKit.MUTED, true))
	col.add_child(UIKit.label(_stat_row("Hull lost", int(round(hull_lost))), 16, UIKit.DANGER, true))
	col.add_child(UIKit.label(_stat_row("Gold", int(gold_run)), 16, UIKit.AMBER, true))
	var back := UIKit.button("BACK", false)
	back.pressed.connect(_show_gameover)
	col.add_child(back)
	_over_layer.visible = true


func _clear_over() -> void:
	for child in _over_layer.get_children():
		if not (child is ColorRect):
			child.queue_free()


func _run_score_now() -> float:
	var total := 0.0
	for kind in _kill_by:
		total += Formulas.hostile_score(str(kind)) * float(_kill_by[kind])
	return snappedf(total, 0.01)


func _score_text(n: float) -> String:
	var whole := int(floor(n + 0.0000001))
	var frac := int(round((n - float(whole)) * 100.0))
	if frac >= 100:
		whole += 1
		frac = 0
	return "%s.%02d" % [_commas(whole), frac]


func _event_bar() -> float:
	return fposmod(event_damage, 6000.0) / 6000.0


func _start_event() -> void:
	_player = player_pos()
	_width = float(Balance.getv("field.width"))
	var kind := Alliances.event_kind()
	var e := Enemy.new()
	e.id = _next_id
	_next_id += 1
	e.kind = kind
	e.event_boss = true
	e.hp = 1.0
	e.hp_max = 1.0
	e.defense = 4.0
	e.attack = 1.4
	e.forward = 0.0
	e.side = 0.0
	e.weapon_range = 9000.0
	e.radius = 90.0
	e.bulk = 5.0
	e.x = _width * 0.5
	e.lane = e.x
	e.sway = 0.0
	e.y = maxf(180.0, _player.y - minf(3400.0, _player.y * 0.46))
	e.shoot_cd = 1.4
	e.wobble = 0.0
	enemies.append(e)
	_alive += 1
	event_boss_id = e.id
	banner = "WEEKLY %s" % Formulas.hostile_name(kind).to_upper()
	banner_life = 2.2


func _close_event() -> void:
	if _event_paid:
		return
	_event_paid = true
	_event_points = Alliances.finish_attempt(event_damage)
	Profile.event_loadout = false


func _abandon() -> void:
	if event_mode:
		_close_event()
		leave.emit(false)
		return
	Profile.note_round(round_num)
	Profile.record_run(_run_report())
	leave.emit(false)


func _show_event_over() -> void:
	_clear_over()
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -190
	box.offset_right = 190
	box.offset_top = -180
	box.offset_bottom = 220
	box.add_theme_constant_override("separation", 8)
	_over_layer.add_child(box)
	box.add_child(UIKit.label("ATTEMPT OVER", 28, UIKit.AMBER, false, true))
	box.add_child(UIKit.label("Damage %s" % _commas(int(event_damage)), 18, UIKit.TEXT, true))
	box.add_child(UIKit.label("Alliance points +%d" % _event_points, 16, UIKit.AMBER, true))
	var left := Alliances.event_state()
	box.add_child(UIKit.label("Challenges left today  %d" % int(left.get("tries_left", 0)), 15, UIKit.MUTED, true))
	if int(left.get("tries_left", 0)) > 0:
		var again := UIKit.button("NEXT CHALLENGE", true)
		again.pressed.connect(func() -> void: leave.emit(true))
		box.add_child(again)
	var back := UIKit.button("EVENT", false)
	back.pressed.connect(func() -> void: leave.emit(false))
	box.add_child(back)
	_over_layer.visible = true


func _stat_row(label: String, value: int) -> String:
	return "%s  %s" % [label, _commas(value)]


func _commas(value: int) -> String:
	var sign := "-" if value < 0 else ""
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3, 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return sign + digits + out


func _kind_name(kind: String) -> String:
	match kind:
		"rect":
			return "Rectangle"
		"hex":
			return "Hex"
		_:
			return kind.capitalize()


func _refresh_hud() -> void:
	if _hull_label == null:
		return
	sync_hull_max()
	_hull_label.text = "HULL %d/%d" % [int(ceil(hull)), int(ceil(hull_max))]
	if event_mode:
		_meta_label.text = "DAMAGE %s   TIER %d" % [_commas(int(event_damage)), event_tier + 1]
		_act_label.text = "ALL RESEARCH ONLINE"
		_hull_fill.anchor_right = clampf(hull / maxf(hull_max, 1.0), 0.0, 1.0)
		_xp_fill.anchor_right = _event_bar()
		_act_fill.anchor_right = 0.0
		_fill_stats()
		return
	var need := Formulas.xp_needed(float(Balance.getv("xp.match_base")), float(Balance.getv("xp.match_per_level")), match_level)
	_meta_label.text = "LV %d   ROUND %d   GOLD %d" % [match_level, round_num, int(gold_run)]
	_act_label.text = Profile.act_line()
	_hull_fill.anchor_right = clampf(hull / maxf(hull_max, 1.0), 0.0, 1.0)
	_xp_fill.anchor_right = 1.0 if match_level >= int(Balance.getv("player.level_cap")) else clampf(xp / maxf(need, 1.0), 0.0, 1.0)
	_act_fill.anchor_right = Profile.act_ratio()
	_fill_stats()


func _weapon_name(id: String) -> String:
	match id:
		"rail":
			return "Railgun"
		"missile":
			return "Missiles"
		"laser":
			return "Laser"
		"tesla":
			return "Tesla"
		"drone":
			return "Drones"
		"pulse":
			return "Pulse"
	return id


func _acquire_body(id: String) -> String:
	match id:
		"missile":
			return "Slow heavy blasts. Weak early, brutal once they level."
		"laser":
			return "Holds a beam, shreds defense, ticks every quarter second."
		"tesla":
			return "Chains between ships and stuns the first hardest."
		"drone":
			return "Two escorts to start. Fast, light, and upgradable."
		"pulse":
			return "A wave across the lane. Light damage the moment it touches a ship, and a slow while the wave covers it."
	return ""
