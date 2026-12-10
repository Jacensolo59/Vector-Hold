extends Control
## Screen router: main menu, research, settings, hostiles, and the battle.
## The battle itself is scripts/battle.gd.
const UIKit = preload("res://scripts/ui_kit.gd")
const Formulas = preload("res://scripts/formulas.gd")
const Starfield = preload("res://scripts/starfield.gd")
const ShipBadge = preload("res://scripts/ship_badge.gd")
const Glyph = preload("res://scripts/weapon_glyph.gd")
const ResearchIcon = preload("res://scripts/research_icon.gd")
const Battle = preload("res://scripts/battle.gd")
const Achievements = preload("res://scripts/achievements.gd")
const Combos = preload("res://scripts/combos.gd")
const Dev = preload("res://scripts/dev_console.gd")
var _screen: Control
var _battle
var _dev
var _confirm: Control
var _page := "menu"
var _alliance_error := ""
var _alliance_note := ""
var _alliance_sort := "rank"
var _event_clock: Label
var _event_fight := false
var _avatar_open := false
var _referral_copied := false
var _referral_error := ""
var _pilot_tab := "act"
var _runs_tab := "best"
var _run_open := -1
var _built_w := 0.0
var _research_weapon := "rail"
var _research_open := ""
var _research_gold: Label
var _research_detail: PanelContainer
var _research_detail_title: Label
var _research_detail_body: Label
var _research_detail_cost: Label
var _research_buy: Button
var _research_cards := {}
var _hostile_kind := "circle"
var _hostile_hover := ""
var _hostile_title: Label
var _hostile_role: Label
var _hostile_kills: Label
var _hostile_score: Label
var _hostile_bank: Label
var _hostile_damage: Label
var _hostile_next: Label
var _hostile_fill: ColorRect
var _hostile_boxes := {}
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var theme := Theme.new()
	theme.default_font = UIKit.font_body()
	theme.default_font_size = int(round(UIKit.px(18.0)))
	self.theme = theme
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UIKit.BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var stars := Starfield.new()
	stars.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(stars)
	_screen = Control.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_dev = Dev.new()
	add_child(_dev)
	get_tree().root.size_changed.connect(_on_fit_changed)
	if ScreenFit.has_signal("changed"):
		ScreenFit.changed.connect(_on_fit_changed)
	show_menu()
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _battle and is_instance_valid(_battle) and _battle.alive:
			_battle.toggle_pause()
func show_menu() -> void:
	Profile.recent_feats.clear()
	_page = "menu"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column(10)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 8)
	var title := UIKit.label("VECTOR HOLD", 36, UIKit.TEXT, false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	var ver := str(ProjectSettings.get_setting("application/config/version", "1.0.1"))
	var ver_label := UIKit.label("v" + ver, 12, UIKit.MUTED, true)
	ver_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(ver_label)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(_usable_width(), 0)
	row.add_theme_constant_override("separation", 8)
	var tall := _portrait()
	var avatar_side := UIKit.px(78.0 if tall else 64.0)
	row.add_child(_avatar_button(avatar_side, func() -> void:
		_avatar_open = false
		_referral_copied = false
		_referral_error = ""
		_pilot_tab = "act"
		_run_open = -1
		show_pilot()
	))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var dev := _small_button("DEV")
	dev.pressed.connect(_dev.toggle)
	row.add_child(dev)
	var gear := _small_button("SET")
	gear.pressed.connect(show_settings)
	row.add_child(gear)
	root.add_child(row)
	if tall:
		for btn in[dev, gear]:
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		root.add_child(_flex_spacer(0.6))
	var ship := ShipBadge.new()
	var ship_w := 160.0 if tall else 120.0
	var ship_h := 150.0 if tall else 112.0
	ship.custom_minimum_size = Vector2(UIKit.px(ship_w), UIKit.px(ship_h))
	ship.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(ship)
	var glyphs := HBoxContainer.new()
	glyphs.alignment = BoxContainer.ALIGNMENT_CENTER
	glyphs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var kinds: Array[String] =["rail", "missile", "laser", "tesla", "drone", "pulse"]
	var gap := UIKit.px(6.0 if tall else 4.0)
	glyphs.add_theme_constant_override("separation", int(gap))
	root.add_child(glyphs)
	var glyph_side := UIKit.px(64.0)
	if tall:
		var usable := _usable_width()
		glyph_side = floor((usable - gap * float(kinds.size() - 1)) / float(kinds.size()))
		glyph_side = clampf(glyph_side, UIKit.px(34.0), UIKit.px(58.0))
	for kind in kinds:
		var icon := Glyph.new()
		icon.kind = kind
		icon.dim = not Profile.weapon_unlocked(kind)
		if tall:
			icon.custom_minimum_size = Vector2(glyph_side, glyph_side)
		glyphs.add_child(icon)
	root.add_child(_lore_block())
	var button_w := minf(220.0, _usable_width() / maxf(UIKit.px(1.0), 0.01)) if tall else 176.0
	var button_h := 58.0 if tall else 40.0
	var button_font := 20.0 if tall else 15.0
	root.add_child(_menu_button("DEPLOY", true, show_battle, button_w, button_h, button_font))
	var extra := UIKit.label(Profile.next_unlock_label(), 16 if tall else 13, UIKit.MUTED)
	extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(extra)
	if tall:
		root.add_child(_flex_spacer(1.0))
	root.add_child(_dock_clearance())
	_pin_home_dock()
func _avatar_button(side: float, action: Callable, index: int = -1) -> Button:
	var node := Button.new()
	node.focus_mode = Control.FOCUS_ALL
	node.tooltip_text = Profile.callsign
	node.clip_contents = true
	node.custom_minimum_size = Vector2(side, side)
	var plain := _square_style(false)
	var hot := _square_style(true)
	node.add_theme_stylebox_override("normal", plain)
	node.add_theme_stylebox_override("hover", hot)
	node.add_theme_stylebox_override("pressed", hot)
	node.add_theme_stylebox_override("focus", plain)
	var face := TextureRect.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	var inset := UIKit.px(3.0)
	face.offset_left = inset
	face.offset_top = inset
	face.offset_right = -inset
	face.offset_bottom = -inset
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var which := Profile.avatar if index < 0 else index
	face.texture = load("res://avatars/pilot_%02d.jpg" % which)
	node.add_child(face)
	node.pressed.connect(action)
	return node
func show_pilot() -> void:
	_page = "pilot"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_back_row(root, "ACT")
	var side := minf(UIKit.px(168.0), _usable_width() * 0.46)
	var face := _avatar_button(side, func() -> void:
		_avatar_open = not _avatar_open
		show_pilot()
	)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(face)
	var hint := UIKit.label("Tap the portrait to change it.", 14, UIKit.MUTED, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	if _avatar_open:
		root.add_child(_avatar_picker())
	root.add_child(UIKit.label("NAME", 13, UIKit.AMBER, true))
	var name := _alliance_field("Pilot name", Profile.callsign, Alliances.CALLSIGN_MAX)
	var apply_name := func() -> void:
		Profile.set_callsign(name.text)
		Sfx.unlock()
		Sfx.play("ui")
		show_pilot()
	name.text_submitted.connect(func(_t: String) -> void: apply_name.call())
	root.add_child(name)
	var save_name := UIKit.button("SAVE NAME", false)
	save_name.pressed.connect(apply_name)
	root.add_child(save_name)
	var score := UIKit.label("SCORE %s" % _points(Profile.score_total), 16, UIKit.AMBER, true)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(score)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", int(UIKit.px(8)))
	tabs.add_child(_text_tab("ACT", _pilot_tab == "act", func() -> void:
		_pilot_tab = "act"
		show_pilot()
	))
	tabs.add_child(_text_tab("RUNS", _pilot_tab == "runs", func() -> void:
		_pilot_tab = "runs"
		show_pilot()
	))
	root.add_child(tabs)
	if _pilot_tab == "runs":
		_fill_runs(root)
		return
	var title := UIKit.label(Profile.act_title(), 22, UIKit.AMBER, false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	var level := UIKit.label("ACT %02d" % Profile.act_level, 16, UIKit.TEXT, true)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(level)
	var lore := UIKit.label(Profile.act_lore(), 15, UIKit.MUTED)
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lore)
	var bar := UIKit.progress_bar(Profile.act_ratio(), UIKit.AMBER)
	bar.custom_minimum_size = Vector2(_usable_width(), UIKit.px(12))
	root.add_child(bar)
	var xp := UIKit.label("%s / %s XP" % [_commas(Profile.act_into), _commas(Profile.act_need)], 14, UIKit.AMBER, true)
	xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(xp)
	root.add_child(UIKit.label("GOLD %d" % int(Profile.gold), 15, UIKit.TEXT, true))
	root.add_child(UIKit.label("BEST ROUND %d" % Profile.best_round, 15, UIKit.TEXT, true))
	root.add_child(UIKit.label("POINTS %d" % Profile.feat_points, 15, UIKit.AMBER, true))
	root.add_child(_referral_box())
func _referral_box() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	panel.custom_minimum_size = Vector2(_usable_width(), 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(UIKit.label("REFERRAL", 13, UIKit.AMBER, true))
	var code := UIKit.label(Referrals.grouped(Profile.referral_code), 18, UIKit.TEXT, true)
	code.add_theme_font_override("font", UIKit.font_mono())
	col.add_child(code)
	var copy := UIKit.button("COPIED" if _referral_copied else "COPY", _referral_copied)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Profile.referral_code)
		_referral_copied = true
		_referral_error = ""
		Sfx.unlock()
		Sfx.play("ui")
		show_pilot()
	)
	col.add_child(copy)
	if Referrals.redeemed != "":
		col.add_child(UIKit.label("Using %s" % Referrals.grouped(Referrals.redeemed), 14, UIKit.MUTED, true))
	else:
		var field := _alliance_field("Enter a 15 digit code", "", Referrals.CODE_LEN + 2)
		col.add_child(field)
		var apply := UIKit.button("SAVE CODE", false)
		apply.pressed.connect(func() -> void:
			_referral_error = Referrals.redeem(field.text)
			if _referral_error == "":
				Sfx.unlock()
				Sfx.play("ui")
			show_pilot()
		)
		col.add_child(apply)
	if _referral_error != "":
		col.add_child(UIKit.label(_referral_error, 14, UIKit.DANGER))
	col.add_child(UIKit.label("Saved on this device. A match does not use it until multiplayer can check codes.", 13, UIKit.MUTED))
	return panel


func _text_tab(text: String, on: bool, action: Callable) -> Button:
	var node := UIKit.button(text, on)
	node.custom_minimum_size = Vector2(UIKit.px(132), UIKit.px(44))
	node.pressed.connect(action)
	return node


func _fill_runs(root: VBoxContainer) -> void:
	var sub := HBoxContainer.new()
	sub.alignment = BoxContainer.ALIGNMENT_CENTER
	sub.add_theme_constant_override("separation", int(UIKit.px(8)))
	sub.add_child(_text_tab("BEST", _runs_tab == "best", func() -> void:
		_runs_tab = "best"
		_run_open = -1
		show_pilot()
	))
	sub.add_child(_text_tab("TOP 10", _runs_tab == "list", func() -> void:
		_runs_tab = "list"
		show_pilot()
	))
	root.add_child(sub)
	if Profile.runs.is_empty():
		var empty := UIKit.label("No finished runs yet. The hull has to break before a run is kept.", 15, UIKit.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(empty)
		return
	if _runs_tab == "best":
		root.add_child(_run_card(Profile.runs[0]))
		return
	var list := _scroll_list(root, 360.0, 8)
	for index in Profile.runs.size():
		var run: Dictionary = Profile.runs[index]
		var chosen := index
		var head := UIKit.button("%d   Round %d   %s" % [chosen + 1, int(run.get("round", 0)), _points(float(run.get("score", 0.0)))], _run_open == chosen)
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.pressed.connect(_toggle_run.bind(chosen))
		list.add_child(head)
		if _run_open == chosen:
			list.add_child(_run_card(run))


func _toggle_run(index: int) -> void:
	_run_open = -1 if _run_open == index else index
	show_pilot()


func _run_card(run: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	panel.custom_minimum_size = Vector2(_usable_width(), 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	col.add_child(UIKit.label("Round %d    Level %d" % [int(run.get("round", 0)), int(run.get("level", 1))], 16, UIKit.TEXT, true))
	col.add_child(UIKit.label("Score %s" % _points(float(run.get("score", 0.0))), 16, UIKit.AMBER, true))
	col.add_child(UIKit.label("%d kills    %d gold" % [int(run.get("kills_n", 0)), int(run.get("gold", 0))], 15, UIKit.MUTED, true))
	col.add_child(UIKit.label("DAMAGE", 14, UIKit.AMBER, false, true))
	var damage: Dictionary = run.get("damage", {})
	var any_damage := false
	for weapon in ["rail", "missile", "laser", "tesla", "drone", "pulse"]:
		var dealt := int(round(float(damage.get(weapon, 0.0))))
		if dealt <= 0:
			continue
		any_damage = true
		col.add_child(UIKit.label("%s  %s" % [_weapon_word(weapon), _commas(float(dealt))], 15, UIKit.TEXT, true))
	if not any_damage:
		col.add_child(UIKit.label("None", 15, UIKit.MUTED, true))
	col.add_child(UIKit.label("KILLS", 14, UIKit.AMBER, false, true))
	var kills: Dictionary = run.get("kills", {})
	var any_kill := false
	for kind in ["circle", "triangle", "square", "rect", "diamond", "chevron", "cross", "mine", "hex"]:
		var count := int(kills.get(kind, 0))
		if count <= 0:
			continue
		any_kill = true
		col.add_child(UIKit.label("%s  %d" % [_kind_word(kind), count], 15, UIKit.TEXT, true))
	if not any_kill:
		col.add_child(UIKit.label("None", 15, UIKit.MUTED, true))
	col.add_child(UIKit.label("Hull lost  %s" % _commas(float(run.get("hull_lost", 0))), 15, UIKit.DANGER, true))
	return panel


func _weapon_word(id: String) -> String:
	match id:
		"rail":
			return "Railgun"
		"pulse":
			return "Pulse"
		_:
			return id.capitalize()


func _kind_word(kind: String) -> String:
	match kind:
		"rect":
			return "Rectangle"
		"hex":
			return "Hex"
		_:
			return kind.capitalize()
func _avatar_picker() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", int(UIKit.px(8)))
	grid.add_theme_constant_override("v_separation", int(UIKit.px(8)))
	var cell := minf(UIKit.px(96.0), (_usable_width() - UIKit.px(20)) / 3.0)
	for index in 6:
		var chosen := index
		var pick := _avatar_button(cell, _choose_avatar.bind(chosen), chosen)
		if chosen == Profile.avatar:
			var mark := _square_style(true)
			pick.add_theme_stylebox_override("normal", mark)
		grid.add_child(pick)
	return grid
func _choose_avatar(index: int) -> void:
	Profile.set_avatar(index)
	_avatar_open = false
	Sfx.unlock()
	Sfx.play("ui")
	show_pilot()
func _menu_button(text: String, primary: bool, action: Callable, width: float = 176.0, height: float = 40.0, font: float = 15.0) -> Button:
	var node := UIKit.button(text, primary)
	node.custom_minimum_size = Vector2(UIKit.px(width), UIKit.px(height))
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.add_theme_font_size_override("font_size", int(round(UIKit.px(font))))
	node.pressed.connect(action)
	return node


func _dock_clearance() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, UIKit.px(108.0))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _pin_home_dock() -> void:
	var pad := UIKit.px(18.0)
	var gap := UIKit.px(14.0)
	var split := UIKit.px(40.0)
	var view_w := get_viewport_rect().size.x
	var side := (view_w - pad * 2.0 - split - gap * 3.0) / 5.0
	side = clampf(side, UIKit.px(48.0), UIKit.px(84.0))
	var dock := Control.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 0.0
	dock.offset_right = 0.0
	dock.offset_bottom = -pad
	dock.offset_top = -(pad + side)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hunt := _mark_button("hostiles", "Hostiles", show_hostiles, side)
	hunt.anchor_left = 1.0
	hunt.anchor_right = 1.0
	hunt.anchor_top = 0.0
	hunt.anchor_bottom = 1.0
	hunt.offset_left = -(pad + side)
	hunt.offset_right = -pad
	hunt.offset_top = 0.0
	hunt.offset_bottom = 0.0
	dock.add_child(hunt)
	var row := HBoxContainer.new()
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 0.0
	row.anchor_bottom = 1.0
	row.offset_left = pad
	row.offset_right = -(pad + side + split)
	row.offset_top = 0.0
	row.offset_bottom = 0.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(gap))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_mark_button("research", "Research", show_research, side))
	row.add_child(_mark_button("feats", "Feats", show_feats, side))
	row.add_child(_mark_button("combos", "Combos", show_combos, side))
	row.add_child(_mark_button("alliance", "Alliance", show_alliances, side))
	dock.add_child(row)
	_screen.add_child(dock)


func _mark_button(mark: String, tip: String, action: Callable, side: float) -> Button:
	var node := Button.new()
	node.focus_mode = Control.FOCUS_ALL
	node.tooltip_text = tip
	node.custom_minimum_size = Vector2(side, side)
	var style := _square_style(false)
	var hot := _square_style(true)
	node.add_theme_stylebox_override("normal", style)
	node.add_theme_stylebox_override("hover", hot)
	node.add_theme_stylebox_override("pressed", hot)
	node.add_theme_stylebox_override("focus", style)
	var icon := HomeMark.new()
	icon.mark = mark
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(icon)
	node.pressed.connect(action)
	return node


func _square_style(hot: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("101826") if not hot else Color("172433")
	box.border_color = UIKit.AMBER if hot else UIKit.LINE
	box.set_border_width_all(2 if hot else 1)
	box.set_corner_radius_all(6)
	return box
func _usable_width() -> float:
	return maxf(get_viewport_rect().size.x - 48.0, 220.0)
func _commas(n: float) -> String:
	var raw := str(int(round(n)))
	var out := ""
	var count := 0
	for i in range(raw.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = raw[i] + out
		count += 1
	return out
func _portrait() -> bool:
	var view := get_viewport_rect().size
	return view.y > view.x * 1.15
func _flex_spacer(weight: float) -> Control:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.size_flags_stretch_ratio = weight
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap
func _small_button(text: String) -> Button:
	var node := UIKit.button(text, false)
	var side := 44.0 if _portrait() else 34.0
	node.custom_minimum_size = Vector2(UIKit.px(72.0 if _portrait() else 56.0), UIKit.px(side))
	node.add_theme_font_size_override("font_size", int(round(UIKit.px(16.0 if _portrait() else 13.0))))
	return node
func show_battle() -> void:
	if Profile.combos.size() != 4:
		show_combos()
		return
	_page = "battle"
	_built_w = get_viewport_rect().size.x
	_clear()
	Sfx.unlock()
	_battle = Battle.new()
	_battle.leave.connect(_on_leave)
	_screen.add_child(_battle)
	_dev.battle_ref = _battle
func show_research() -> void:
	_page = "research"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_back_row(root, "RESEARCH")
	root.add_child(UIKit.label("Gold %d" % int(Profile.gold), 16, UIKit.AMBER, true))
	_research_gold = root.get_child(root.get_child_count() - 1)
	root.add_child(_research_tabs())
	var title := UIKit.label(_weapon_title(_research_weapon), 18, UIKit.TEXT, false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	root.add_child(_research_board())


func show_settings() -> void:
	_page = "settings"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_back_row(root, "SETTINGS")
	var display := UIKit.label(ScreenFit.describe(), 16, UIKit.TEXT, true)
	display.name = "DisplayReadout"
	root.add_child(display)
	root.add_child(UIKit.label("Resolution", 16, UIKit.MUTED))
	root.add_child(_resolution_menu())
	root.add_child(UIKit.label("Auto matches the monitor. A listed size resizes the desktop window. The browser preview stays with the page.", 16, UIKit.MUTED))
	root.add_child(UIKit.label("Sound", 16, UIKit.MUTED))
	root.add_child(UIKit.volume_row())
	root.add_child(UIKit.label("Music", 16, UIKit.MUTED))
	root.add_child(UIKit.volume_row("music"))
	var shake := CheckButton.new()
	shake.text = "Screen shake"
	shake.button_pressed = Profile.shake
	shake.add_theme_font_override("font", UIKit.font_body())
	shake.add_theme_font_size_override("font_size", int(round(UIKit.px(18.0))))
	UIKit._paint(shake, UIKit.TEXT)
	shake.toggled.connect(func(on: bool) -> void:
		Profile.shake = on
		Profile.save()
	)
	root.add_child(shake)
	root.add_child(UIKit.label("PC: F1 or ` opens the balance console. Esc pauses a run.", 16, UIKit.MUTED))
	var reset := UIKit.button("RESET PROGRESS", false)
	reset.pressed.connect(_ask_reset)
	root.add_child(reset)
func _resolution_menu() -> OptionButton:
	var menu := OptionButton.new()
	menu.custom_minimum_size = Vector2(0, UIKit.px(52))
	menu.focus_mode = Control.FOCUS_ALL
	menu.add_theme_font_override("font", UIKit.font_mono())
	menu.add_theme_font_size_override("font_size", int(round(UIKit.px(18.0))))
	menu.add_theme_color_override("font_color", UIKit.TEXT)
	menu.add_theme_color_override("font_hover_color", UIKit.AMBER)
	menu.add_theme_color_override("font_pressed_color", UIKit.AMBER)
	menu.add_theme_color_override("font_focus_color", UIKit.TEXT)
	var box := StyleBoxFlat.new()
	box.bg_color = UIKit.PANEL
	box.border_color = UIKit.LINE
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.content_margin_left = UIKit.px(14)
	box.content_margin_right = UIKit.px(14)
	box.content_margin_top = UIKit.px(8)
	box.content_margin_bottom = UIKit.px(8)
	menu.add_theme_stylebox_override("normal", box)
	menu.add_theme_stylebox_override("hover", box)
	menu.add_theme_stylebox_override("pressed", box)
	menu.add_theme_stylebox_override("focus", box)
	menu.add_item("Auto(this display)")
	menu.set_item_metadata(0, "auto")
	var selected := 0
	var index := 1
	for size in ScreenFit.monitor_presets():
		var key := ScreenFit.preset_key(size)
		menu.add_item(key.replace("x", "\u00d7"))
		menu.set_item_metadata(index, key)
		if key == Profile.resolution:
			selected = index
		index += 1
	var popup := menu.get_popup()
	popup.add_theme_font_override("font", UIKit.font_mono())
	popup.add_theme_font_size_override("font_size", int(round(UIKit.px(16.0))))
	popup.add_theme_color_override("font_color", UIKit.TEXT)
	popup.add_theme_color_override("font_hover_color", UIKit.AMBER)
	menu.select(selected)
	menu.item_selected.connect(func(which: int) -> void:
		ScreenFit.apply_resolution(str(menu.get_item_metadata(which)), true)
		Sfx.unlock()
		Sfx.play("ui")
	)
	return menu
func show_feats() -> void:
	_page = "feats"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_back_row(root, "ACHIEVEMENTS")
	var bank := UIKit.label("%d points saved for special upgrades." % Profile.feat_points, 16, UIKit.AMBER, true)
	bank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(bank)
	var done := 0
	var specs: Array = Achievements.all()
	for spec in specs:
		if bool(Profile.feats.get(str(spec["id"]), false)):
			done += 1
	var progress := UIKit.label("%d / %d complete" % [done, specs.size()], 14, UIKit.MUTED, true)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(progress)
	var list := _scroll_list(root, 420.0, 10)
	for spec in specs:
		var earned := bool(Profile.feats.get(str(spec["id"]), false))
		list.add_child(UIKit.label(str(spec["title"]), 16, UIKit.AMBER if earned else UIKit.TEXT, false, true))
		list.add_child(UIKit.label(str(spec["detail"]), 15, UIKit.MUTED if earned else UIKit.TEXT))
		var mark := "DONE  +%d" % int(spec["points"]) if earned else "%d points" % int(spec["points"])
		list.add_child(UIKit.label(mark, 14, UIKit.AMBER if earned else UIKit.MUTED, true))
func show_combos() -> void:
	_page = "combos"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_back_row(root, "COMBOS")
	var count := Profile.combos.size()
	var head := UIKit.label("Pick 4 for the next run. %d / 4 selected." % count, 16, UIKit.AMBER if count == 4 else UIKit.TEXT, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(head)
	var hint := UIKit.label("A combo can appear only after both of its upgrades are maxed.", 14, UIKit.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	var list := _scroll_list(root, 420.0, 8)
	for spec in Combos.all():
		var id := str(spec["id"])
		var on := Profile.combos.has(id)
		var button := UIKit.button("%s%s\n%s" % [spec["title"], "  ON" if on else "", spec["detail"]], on)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, UIKit.px(72))
		button.pressed.connect(_toggle_combo.bind(id))
		list.add_child(button)
	if count == 4:
		root.add_child(_menu_button("DEPLOY", true, show_battle, 176.0, 44.0, 16.0))
func show_alliances() -> void:
	_page = "alliances"
	_built_w = get_viewport_rect().size.x
	_clear()
	Alliances.sync_self()
	var root := _column()
	_back_row(root, "ALLIANCE")
	var found := Alliances.current()
	if found.is_empty():
		_alliance_found(root)
		return
	var login: Dictionary = Alliances.claim_login()
	var title := UIKit.label("[%s]  %s" % [found["tag"], found["name"]], 20, UIKit.AMBER, false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	var charter := str(found.get("charter", ""))
	if charter != "":
		var line := UIKit.label(charter, 15, UIKit.MUTED)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(line)
	var role := UIKit.label(_rank_name(Alliances.my_role()), 14, UIKit.TEXT, true)
	role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(role)
	var bank := UIKit.label("ALLIANCE POINTS  %s" % _commas(float(Alliances.points())), 18, UIKit.AMBER, true)
	bank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(bank)
	var daily := "Daily login +%d  ·  day %d" % [int(login.get("pay", 0)), int(login.get("streak", 0))]
	if bool(login.get("claimed", false)):
		daily = "Daily login claimed  ·  day %d  ·  next %d" % [int(login.get("streak", 0)), int(login.get("next", 5))]
	var daily_label := UIKit.label(daily, 14, UIKit.MUTED, true)
	daily_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(daily_label)
	root.add_child(_menu_button("MEMBERS", false, show_alliance_members, 176.0, 44.0, 16.0))
	root.add_child(_menu_button("UPGRADES", false, show_alliance_upgrades, 176.0, 44.0, 16.0))
	root.add_child(_menu_button("EVENT", true, show_alliance_event, 176.0, 44.0, 16.0))
	var leave := UIKit.button("LEAVE", false)
	leave.pressed.connect(func() -> void:
		Alliances.leave()
		Sfx.unlock()
		Sfx.play("ui")
		show_alliances()
	)
	root.add_child(leave)
func _alliance_found(root: VBoxContainer) -> void:
	if Profile.alliance_tag != "":
		var missing := UIKit.label("The saved tag %s is not on this device." % Profile.alliance_tag, 15, UIKit.DANGER)
		root.add_child(missing)
		var clear := UIKit.button("CLEAR TAG", false)
		clear.pressed.connect(func() -> void:
			Alliances.leave()
			show_alliances()
		)
		root.add_child(clear)
	var intro := UIKit.label("A tag is 2 to 4 letters or numbers. The roster stays on this device until a sync exists.", 15, UIKit.MUTED)
	root.add_child(intro)
	if _alliance_note != "":
		root.add_child(UIKit.label(_alliance_note, 15, UIKit.AMBER))
	if _alliance_error != "":
		root.add_child(UIKit.label(_alliance_error, 15, UIKit.DANGER))
	var callsign := _alliance_field("Callsign", Profile.callsign, Alliances.CALLSIGN_MAX)
	root.add_child(UIKit.label("CALLSIGN", 13, UIKit.AMBER, true))
	root.add_child(callsign)
	root.add_child(UIKit.label("FOUND", 13, UIKit.AMBER, true))
	var tag := _alliance_field("Tag", "", Alliances.TAG_MAX)
	var name := _alliance_field("Name", "", Alliances.NAME_MAX)
	var charter := _alliance_field("Charter, optional", "", Alliances.CHARTER_MAX)
	root.add_child(tag)
	root.add_child(name)
	root.add_child(charter)
	var create := UIKit.button("CREATE", true)
	create.pressed.connect(func() -> void:
		_alliance_error = Alliances.create(tag.text, name.text, charter.text, callsign.text)
		if _alliance_error == "":
			Sfx.unlock()
			Sfx.play("ui")
		show_alliances()
	)
	root.add_child(create)
	root.add_child(UIKit.label("JOIN", 13, UIKit.AMBER, true))
	var join_tag := _alliance_field("Existing tag", "", Alliances.TAG_MAX)
	root.add_child(join_tag)
	var join := UIKit.button("JOIN", false)
	join.pressed.connect(func() -> void:
		var result := Alliances.join(join_tag.text, callsign.text)
		if result == "REQUEST":
			_alliance_error = ""
			_alliance_note = "Request sent. A host, vice host, or officer has to accept it."
			Sfx.unlock()
			Sfx.play("ui")
		elif result == "":
			_alliance_error = ""
			_alliance_note = ""
			Sfx.unlock()
			Sfx.play("ui")
		else:
			_alliance_error = result
		show_alliances()
	)
	root.add_child(join)
func _alliance_field(placeholder: String, text: String, limit: int) -> LineEdit:
	var edit := UIKit.line_edit()
	edit.placeholder_text = placeholder
	edit.text = text
	edit.max_length = limit
	edit.custom_minimum_size = Vector2(_usable_width(), UIKit.px(48))
	return edit
func _toggle_combo(id: String) -> void:
	Profile.toggle_combo(id)
	Sfx.unlock()
	Sfx.play("ui")
	show_combos()


func show_alliance_members() -> void:
	if Alliances.current().is_empty():
		show_alliances()
		return
	_page = "members"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_sub_back(root, "MEMBERS", show_alliances)
	var sorts := HBoxContainer.new()
	sorts.alignment = BoxContainer.ALIGNMENT_CENTER
	sorts.add_theme_constant_override("separation", int(UIKit.px(6)))
	for key in ["rank", "act", "name", "score"]:
		var label: String = "RANK" if str(key) == "rank" else str(key).to_upper()
		var tab := UIKit.button(label, _alliance_sort == key)
		tab.custom_minimum_size = Vector2(UIKit.px(72), UIKit.px(40))
		tab.pressed.connect(_set_member_sort.bind(key))
		sorts.add_child(tab)
	root.add_child(sorts)
	if _alliance_error != "":
		root.add_child(UIKit.label(_alliance_error, 14, UIKit.DANGER))
	var list := _scroll_list(root, 420.0, 8)
	for row in Alliances.roster(_alliance_sort):
		list.add_child(_member_card(row))
	if Alliances.can_accept():
		list.add_child(UIKit.label("WAITING", 14, UIKit.AMBER, false, true))
		var waiting := Alliances.pending_rows()
		if waiting.is_empty():
			list.add_child(UIKit.label("No pilots waiting.", 14, UIKit.MUTED, true))
		for ask in waiting:
			list.add_child(_pending_card(ask))


func _set_member_sort(key: String) -> void:
	_alliance_sort = key
	show_alliance_members()


func _member_card(row: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	col.add_child(UIKit.label("%s    %s" % [row.get("callsign", "Pilot"), _rank_name(str(row.get("role", "member")))], 16, UIKit.TEXT, false, true))
	col.add_child(UIKit.label("Act %d    Score %s" % [int(row.get("act", 1)), _points(float(row.get("score", 0.0)))], 14, UIKit.MUTED, true))
	var pilot_id := str(row.get("id", ""))
	if pilot_id == Profile.pilot_id:
		return panel
	var me := Alliances.my_role()
	var target := str(row.get("role", "member"))
	if me == "host" and target != "host":
		var vice := UIKit.button("SET VICE HOST", target == "vice")
		vice.pressed.connect(_set_member_role.bind(pilot_id, "vice"))
		col.add_child(vice)
	if (me == "host" or me == "vice") and target != "host" and not (me == "vice" and target == "vice"):
		var officer := UIKit.button("SET OFFICER", target == "officer")
		officer.pressed.connect(_set_member_role.bind(pilot_id, "officer"))
		col.add_child(officer)
		if target != "member":
			var member := UIKit.button("SET MEMBER", false)
			member.pressed.connect(_set_member_role.bind(pilot_id, "member"))
			col.add_child(member)
	return panel


func _pending_card(row: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	col.add_child(UIKit.label(str(row.get("callsign", "Pilot")), 16, UIKit.TEXT, false, true))
	col.add_child(UIKit.label("Act %d    Score %s" % [int(row.get("act", 1)), _points(float(row.get("score", 0.0)))], 14, UIKit.MUTED, true))
	var pilot_id := str(row.get("id", ""))
	var accept := UIKit.button("ACCEPT", true)
	accept.pressed.connect(_accept_pending.bind(pilot_id))
	col.add_child(accept)
	var reject := UIKit.button("REJECT", false)
	reject.pressed.connect(_reject_pending.bind(pilot_id))
	col.add_child(reject)
	return panel


func _set_member_role(pilot_id: String, role: String) -> void:
	_alliance_error = Alliances.set_role(pilot_id, role)
	Sfx.unlock()
	Sfx.play("ui")
	show_alliance_members()


func _accept_pending(pilot_id: String) -> void:
	_alliance_error = Alliances.accept_request(pilot_id)
	Sfx.unlock()
	Sfx.play("ui")
	show_alliance_members()


func _reject_pending(pilot_id: String) -> void:
	Alliances.reject_request(pilot_id)
	show_alliance_members()


func _buy_upgrade(key: String) -> void:
	_alliance_error = Alliances.buy_upgrade(key)
	Sfx.unlock()
	Sfx.play("ui")
	show_alliance_upgrades()


func show_alliance_upgrades() -> void:
	if Alliances.current().is_empty():
		show_alliances()
		return
	_page = "upgrades"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_sub_back(root, "UPGRADES", show_alliances)
	var bank := UIKit.label("POINTS  %s" % _commas(float(Alliances.points())), 16, UIKit.AMBER, true)
	bank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(bank)
	if _alliance_error != "":
		root.add_child(UIKit.label(_alliance_error, 14, UIKit.DANGER))
	var list := _scroll_list(root, 460.0, 8)
	for key in Alliances.UPGRADE_KEYS:
		list.add_child(_upgrade_card(key))


func _upgrade_card(key: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var level := Alliances.upgrade_level(key)
	var bonus := Alliances.upgrade_bonus(key) * 100.0
	col.add_child(UIKit.label(_upgrade_name(key), 16, UIKit.TEXT, false, true))
	col.add_child(UIKit.label("Lv %d / %d    +%.1f%%" % [level, Alliances.UPGRADE_CAP, bonus], 14, UIKit.MUTED, true))
	if level >= Alliances.UPGRADE_CAP:
		col.add_child(UIKit.label("Finished", 14, UIKit.AMBER, true))
		return panel
	var cost := Alliances.upgrade_cost(level)
	var buy := UIKit.button("BUY  %d" % cost, Alliances.points() >= cost)
	buy.disabled = Alliances.points() < cost
	buy.pressed.connect(_buy_upgrade.bind(key))
	col.add_child(buy)
	return panel


func show_alliance_event() -> void:
	if Alliances.current().is_empty():
		show_alliances()
		return
	_page = "event"
	_built_w = get_viewport_rect().size.x
	_event_clock = null
	_clear()
	var root := _column()
	_sub_back(root, "EVENT", show_alliances)
	var state := Alliances.event_state()
	var heading := UIKit.label("WEEKLY BOSS", 18, UIKit.AMBER, false, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(heading)
	var mark := BossMark.new()
	mark.kind = str(state.get("kind", "circle"))
	mark.custom_minimum_size = Vector2(UIKit.px(150), UIKit.px(150))
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(mark)
	var name := UIKit.label("%s    %s" % [state.get("name", ""), state.get("role", "")], 16, UIKit.TEXT, true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(name)
	if bool(state.get("sunday", false)):
		var lead := UIKit.label("SUNDAY COUNTDOWN", 14, UIKit.AMBER, true)
		lead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(lead)
	_event_clock = UIKit.label("", 20, UIKit.AMBER, true)
	_event_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_clock.text = _event_clock_text(state)
	root.add_child(_event_clock)
	root.add_child(UIKit.label("Your damage  %s" % _commas(float(state.get("damage", 0.0))), 15, UIKit.TEXT, true))
	root.add_child(UIKit.label("Best attempt  %s" % _commas(float(state.get("best", 0.0))), 15, UIKit.MUTED, true))
	root.add_child(UIKit.label("Challenges left today  %d" % int(state.get("tries_left", 0)), 15, UIKit.TEXT, true))
	if _alliance_error != "":
		root.add_child(UIKit.label(_alliance_error, 14, UIKit.DANGER))
	var fight := UIKit.button("USE CHALLENGE", bool(state.get("live", false)) and int(state.get("tries_left", 0)) > 0)
	fight.disabled = not bool(state.get("live", false)) or int(state.get("tries_left", 0)) <= 0
	fight.pressed.connect(show_event_battle)
	root.add_child(fight)
	root.add_child(_menu_button("LEADERBOARD", false, show_alliance_board, 176.0, 44.0, 16.0))


func show_alliance_board() -> void:
	if Alliances.current().is_empty():
		show_alliances()
		return
	_page = "board"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_sub_back(root, "LEADERBOARD", show_alliance_event)
	root.add_child(UIKit.label("Weekly damage. Placement points are paid when the event ends.", 14, UIKit.MUTED))
	var list := _scroll_list(root, 420.0, 8)
	var rows := Alliances.leaderboard()
	if rows.is_empty():
		list.add_child(UIKit.label("No roster.", 15, UIKit.MUTED, true))
		return
	for row in rows:
		var prize := int(row.get("prize", 0))
		var prize_text := "    +%d" % prize if prize > 0 else ""
		var color := UIKit.AMBER if bool(row.get("me", false)) else UIKit.TEXT
		list.add_child(UIKit.label("%d  %s" % [int(row.get("place", 0)), row.get("callsign", "Pilot")], 16, color, false, true))
		list.add_child(UIKit.label("Damage %s%s" % [_commas(float(row.get("damage", 0.0))), prize_text], 14, UIKit.MUTED, true))


func show_event_battle() -> void:
	if Profile.combos.size() != 4:
		show_combos()
		return
	var err := Alliances.spend_attempt()
	if err != "":
		_alliance_error = err
		show_alliance_event()
		return
	_alliance_error = ""
	_event_fight = true
	_page = "battle"
	_built_w = get_viewport_rect().size.x
	_clear()
	Sfx.unlock()
	_battle = Battle.new()
	_battle.event_mode = true
	_battle.leave.connect(_on_leave)
	_screen.add_child(_battle)
	_dev.battle_ref = _battle


func _sub_back(parent: VBoxContainer, title: String, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var back := UIKit.button("BACK", false)
	back.custom_minimum_size = Vector2(UIKit.px(88), UIKit.px(44))
	back.pressed.connect(action)
	row.add_child(back)
	var label := UIKit.label(title, 24, UIKit.TEXT, false, true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)


func _rank_name(role: String) -> String:
	match role:
		"host":
			return "HOST"
		"vice":
			return "VICE HOST"
		"officer":
			return "OFFICER"
		_:
			return "MEMBER"


func _upgrade_name(key: String) -> String:
	match key:
		"rail":
			return "Railgun damage"
		"missile":
			return "Missile damage"
		"laser":
			return "Laser damage"
		"tesla":
			return "Tesla damage"
		"drone":
			return "Drone damage"
		"pulse":
			return "Pulse damage"
		"hull":
			return "Hull"
		"defense":
			return "Defense"
		_:
			return key


func _event_clock_text(state: Dictionary) -> String:
	var seconds := int(state.get("left", 0))
	var days := seconds / 86400
	var hours := (seconds % 86400) / 3600
	var minutes := (seconds % 3600) / 60
	var secs := seconds % 60
	var clock := "%02d:%02d:%02d" % [hours, minutes, secs]
	if days > 0:
		clock = "%dd %s" % [days, clock]
	if bool(state.get("live", false)):
		return "ENDS  " + clock
	return "STARTS  " + clock


func _process(_delta: float) -> void:
	if _event_clock == null or not is_instance_valid(_event_clock):
		_event_clock = null
		return
	_event_clock.text = _event_clock_text(Alliances.event_state())


func show_hostiles() -> void:
	_page = "hostiles"
	_built_w = get_viewport_rect().size.x
	_hostile_hover = ""
	_clear()
	var root := _column()
	_back_row(root, "HOSTILES")
	root.add_child(_enemies_tab())
	var grid := GridContainer.new()
	grid.columns = 3 if _portrait() else 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", int(UIKit.px(10)))
	grid.add_theme_constant_override("v_separation", int(UIKit.px(10)))
	root.add_child(grid)
	var gaps := float(grid.columns - 1) * UIKit.px(10)
	var cell: float = floor((_usable_width() - gaps) / float(grid.columns))
	cell = clampf(cell, UIKit.px(72.0), UIKit.px(120.0))
	_hostile_boxes = {}
	for kind in Formulas.hostile_kinds():
		var ship := str(kind)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_ALL
		button.tooltip_text = Formulas.hostile_name(ship)
		button.custom_minimum_size = Vector2(cell, cell)
		button.clip_contents = true
		var face := HostileMark.new()
		face.kind = ship
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		button.add_child(face)
		button.mouse_entered.connect(_hover_hostile.bind(ship))
		button.mouse_exited.connect(_leave_hostile.bind(ship))
		button.pressed.connect(_pin_hostile.bind(ship))
		grid.add_child(button)
		_hostile_boxes[ship] = button
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	panel.custom_minimum_size = Vector2(_usable_width(), 0)
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	_hostile_title = UIKit.label("", 22, UIKit.AMBER, false, true)
	_hostile_role = UIKit.label("", 14, UIKit.MUTED, true)
	_hostile_kills = UIKit.label("", 16, UIKit.TEXT, true)
	_hostile_score = UIKit.label("", 16, UIKit.TEXT, true)
	_hostile_bank = UIKit.label("", 15, UIKit.MUTED, true)
	_hostile_damage = UIKit.label("", 16, UIKit.AMBER, true)
	_hostile_next = UIKit.label("", 15, UIKit.TEXT, true)
	col.add_child(_hostile_title)
	col.add_child(_hostile_role)
	col.add_child(_hostile_kills)
	col.add_child(_hostile_score)
	col.add_child(_hostile_bank)
	col.add_child(_hostile_damage)
	col.add_child(_hostile_next)
	var bar := UIKit.progress_bar(0.0, UIKit.CYAN)
	bar.custom_minimum_size = Vector2(_usable_width() - UIKit.px(28), UIKit.px(10))
	_hostile_fill = bar.get_node("Fill")
	col.add_child(bar)
	var note := UIKit.label("Each step is 0.1% more damage against this ship, up to 10%. Easy ships take more kills, and every step costs more than the last.", 14, UIKit.MUTED)
	col.add_child(note)
	_show_hostile(_hostile_kind)


func _enemies_tab() -> Button:
	var tab := Button.new()
	tab.text = "ENEMIES"
	tab.focus_mode = Control.FOCUS_NONE
	tab.custom_minimum_size = Vector2(UIKit.px(148), UIKit.px(40))
	tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var box := StyleBoxFlat.new()
	box.bg_color = Color("101826")
	box.border_color = UIKit.AMBER
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.content_margin_left = 14
	box.content_margin_right = 14
	tab.add_theme_stylebox_override("normal", box)
	tab.add_theme_stylebox_override("hover", box)
	tab.add_theme_stylebox_override("pressed", box)
	tab.add_theme_font_override("font", UIKit.font_bold())
	tab.add_theme_font_size_override("font_size", int(round(UIKit.px(15.0))))
	tab.add_theme_color_override("font_color", UIKit.AMBER)
	return tab


func _hover_hostile(kind: String) -> void:
	_hostile_hover = kind
	_show_hostile(kind)


func _leave_hostile(kind: String) -> void:
	if _hostile_hover != kind:
		return
	_hostile_hover = ""
	_show_hostile(_hostile_kind)


func _pin_hostile(kind: String) -> void:
	_hostile_kind = kind
	_hostile_hover = kind
	Sfx.unlock()
	Sfx.play("ui")
	_show_hostile(kind)


func _show_hostile(kind: String) -> void:
	if _hostile_title == null or not is_instance_valid(_hostile_title):
		return
	var kills := int(Profile.life_kills.get(kind, 0))
	var state := Formulas.hostile_state(kills, kind)
	var steps := int(state["steps"])
	var score := Formulas.hostile_score(kind)
	_hostile_title.text = Formulas.hostile_name(kind).to_upper()
	_hostile_role.text = Formulas.hostile_role(kind)
	_hostile_kills.text = "KILLS  %s" % _commas(float(kills))
	_hostile_score.text = "SCORE  %s each" % _points(score)
	_hostile_bank.text = "FROM THIS SHIP  %s" % _points(float(kills) * score)
	_hostile_damage.text = "DAMAGE  %s  /  10%%" % _points(float(steps) * 0.1)
	if bool(state["capped"]):
		_hostile_next.text = "Cap reached. This ship takes 10% more damage."
		_hostile_fill.anchor_right = 1.0
	else:
		var into := int(state["into"])
		var need := int(state["need"])
		_hostile_next.text = "NEXT +0.1%%   %s / %s kills" % [_commas(float(into)), _commas(float(need))]
		_hostile_fill.anchor_right = clampf(float(into) / float(maxi(need, 1)), 0.0, 1.0)
	for key in _hostile_boxes:
		var button: Button = _hostile_boxes[key]
		if not is_instance_valid(button):
			continue
		var hot := str(key) == kind
		var style := _square_style(hot)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
		button.add_theme_stylebox_override("focus", style)


func _points(n: float) -> String:
	var negative := n < 0.0
	var abs_n := absf(n)
	var whole := int(floor(abs_n + 0.0000001))
	var frac := int(round((abs_n - float(whole)) * 100.0))
	if frac >= 100:
		whole += 1
		frac = 0
	var text := "%s.%02d" % [_commas(float(whole)), frac]
	return "-" + text if negative else text

func _on_leave(retry: bool) -> void:
	var event := _event_fight
	_event_fight = false
	Profile.event_loadout = false
	if event:
		if retry:
			show_event_battle()
		else:
			show_alliance_event()
		return
	if retry:
		show_battle()
	else:
		show_menu()
func _on_fit_changed() -> void:
	_fit_columns()
	if _screen == null:
		return
	var w := get_viewport_rect().size.x
	if _page != "battle" and absf(w - _built_w) > 24.0:
		match _page:
			"research":
				show_research()
			"settings":
				show_settings()
			"hostiles":
				show_hostiles()
			"feats":
				show_feats()
			"combos":
				show_combos()
			"alliances":
				show_alliances()
			"members":
				show_alliance_members()
			"upgrades":
				show_alliance_upgrades()
			"event":
				show_alliance_event()
			"board":
				show_alliance_board()
			"pilot":
				show_pilot()
			_:
				show_menu()
		return
	var readout := _screen.find_child("DisplayReadout", true, false)
	if readout is Label:
		readout.text = ScreenFit.describe()
func _clear() -> void:
	_dev.battle_ref = null
	_battle = null
	for child in _screen.get_children():
		child.queue_free()
func _lore_block() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var title := UIKit.label(Profile.act_title(), 18, UIKit.AMBER, false, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var lore := UIKit.label(Profile.act_lore(), 16, UIKit.MUTED)
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var width := get_viewport_rect().size.x
	lore.custom_minimum_size = Vector2(clampf(width - 64.0, 180.0, minf(560.0, _usable_width())), 0)
	box.add_child(lore)
	return box
func _column(top_gap: float = 0.0) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = top_gap
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.clip_contents = true
	_screen.add_child(scroll)
	var margin := MarginContainer.new()
	var width := get_viewport_rect().size.x
	margin.custom_minimum_size = Vector2(width, 0)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	_fit_columns()
	return col
func _fit_columns() -> void:
	if _screen == null:
		return
	var view := get_viewport_rect().size
	var width := view.x
	var col_w := ScreenFit.column_width(width)
	for scroll in _screen.get_children():
		if not(scroll is ScrollContainer):
			continue
		for margin in scroll.get_children():
			if not(margin is MarginContainer):
				continue
			margin.custom_minimum_size = Vector2(width, 0)
			for col in margin.get_children():
				if col is VBoxContainer:
					var h := 0.0
					if _page == "menu" and view.y > view.x * 1.15:
						h = maxf(view.y - 8.0, 0.0)
					col.custom_minimum_size = Vector2(col_w, h)
func _scroll_list(parent: Node, min_h: float, gap: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, UIKit.px(min_h))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", gap)
	scroll.add_child(list)
	return list
func _back_row(parent: VBoxContainer, title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var back := UIKit.button("BACK", false)
	back.custom_minimum_size = Vector2(UIKit.px(88), UIKit.px(44))
	back.pressed.connect(show_menu)
	row.add_child(back)
	var label := UIKit.label(title, 24, UIKit.TEXT, false, true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
func _research_tabs() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, UIKit.px(72))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", int(UIKit.px(6)))
	scroll.add_child(row)
	var kinds: Array[String] = ["rail", "missile", "laser", "tesla", "drone", "pulse", "ship"]
	var side := clampf((_usable_width() - UIKit.px(6) * float(kinds.size() - 1)) / float(kinds.size()), UIKit.px(36), UIKit.px(58))
	for kind in kinds:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.flat = true
		button.clip_contents = true
		button.custom_minimum_size = Vector2(side, side)
		var glyph := Glyph.new()
		glyph.custom_minimum_size = Vector2(side, side)
		glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.kind = kind
		glyph.dim = kind != "ship" and not Profile.weapon_unlocked(kind)
		glyph.picked = kind == _research_weapon
		button.add_child(glyph)
		button.pressed.connect(_pick_research.bind(kind))
		row.add_child(button)
	return scroll
func _pick_research(kind: String) -> void:
	_research_weapon = kind
	_research_open = ""
	Sfx.unlock()
	Sfx.play("ui")
	show_research()
func _track_weapon(track_id: String) -> String:
	if track_id == "hull" or track_id == "salvage" or track_id.begins_with("ship"):
		return "ship"
	if track_id.begins_with("rail"):
		return "rail"
	if track_id.begins_with("missile"):
		return "missile"
	if track_id.begins_with("laser"):
		return "laser"
	if track_id.begins_with("tesla"):
		return "tesla"
	if track_id.begins_with("drone"):
		return "drone"
	if track_id.begins_with("pulse"):
		return "pulse"
	return track_id
func _weapon_title(kind: String) -> String:
	match kind:
		"rail":
			return "RAILGUN"
		"missile":
			return "MISSILES"
		"laser":
			return "LASER"
		"tesla":
			return "TESLA"
		"drone":
			return "DRONES"
		"pulse":
			return "PULSE"
		"ship":
			return "SHIP"
	return kind.to_upper()
func _tracks() -> Array:
	var dmg: float = snappedf(float(Balance.getv("research.damage_per")) * 100.0, 0.01)
	var cap := int(Balance.getv("research.damage_cap"))
	var pen: float = snappedf(float(Balance.getv("research.pen_per")) * 100.0, 0.01)
	var pen_cap := int(Balance.getv("research.pen_cap"))
	var edge_cap := int(Balance.getv("research.edge_cap"))
	var edge0 := int(round(float(Balance.getv("research.edge_base")) * 100.0))
	var edge_end := int(round((float(Balance.getv("research.edge_base")) + float(Balance.getv("research.edge_per")) * float(edge_cap)) * 100.0))
	var line := "%s%% more damage per rank. Cap %d. The price climbs, so spread purchases or sink one weapon." %[dmg, cap]
	var speed_end := int(round(float(Balance.getv("research.overcharge_speed")) * float(Balance.getv("research.overcharge_cap")) * 100.0))
	var lead_end := snappedf(float(Balance.getv("research.lead_base")) + float(Balance.getv("research.overcharge_lead")) * float(Balance.getv("research.overcharge_cap")), 0.01)
	var fuel_end := int(Balance.getv("research.fuel_max"))
	var shred_end := int(round(float(Balance.getv("research.focus_max")) * 100.0))
	var stun_end := snappedf(float(Balance.getv("research.grip_max")), 0.01)
	return [
		["rail", "Railgun damage", line],
		["rail_pen", "Railgun penetration", "%s%% defense ignored per rank. Cap %d. This is how the railgun keeps up with tanks." %[pen, pen_cap]],
		["rail_overcharge", "Rail overcharge", "Bolt speed and lead time. Cap %d. Speed reaches +%d%%. Lead reaches %ss. The shot still flies straight." %[int(Balance.getv("research.overcharge_cap")), speed_end, lead_end]],
		["rail_crit", "Rail crit chance", "Each rank adds 0.2% crit chance. Starts at 0%. Caps at 50%."],
		["rail_crit_dmg", "Rail crit damage", "A crit starts at x1.25. Each rank adds 0.05, up to x2.5."],
		["missile", "Missile damage", line],
		["missile_edge", "Missile edge", "Blasts keep more of their damage at the rim. %d%% climbs to %d%%." %[edge0, edge_end]],
		["missile_fuel", "Missile fuel", "Range climbs from %d toward %d. It never matches the railgun." %[int(Balance.getv("missile.range")), fuel_end]],
		["missile_thrust", "Missile speed", "Flight speed +%d per rank, %d ranks. The first rank costs %d gold, and the price climbs fast. Split missiles keep the same speed." %[int(Balance.getv("research.thrust_per")), int(Balance.getv("research.thrust_cap")), int(Balance.getv("research.thrust_start"))]],
		["missile_salvo", "More missiles", "One more missile in each volley. Starts at 1 and stops at %d. The first rank costs %d gold." %[int(Balance.getv("research.salvo_max")), int(Balance.getv("research.salvo_start"))]],
		["laser", "Laser damage", line],
		["laser_focus", "Laser focus", "A held beam strips more defense, from %d%% toward %d%%." %[int(round(float(Balance.getv("laser.shred_cap")) * 100.0)), shred_end]],
		["tesla", "Tesla damage", line],
		["tesla_grip", "Tesla grip", "The first stun climbs from %.1fs toward %ss." %[float(Balance.getv("tesla.stun")), stun_end]],
		["drone", "Drone damage", line],
		["drone_wing", "Drone wing", "Each rank adds hull and defense to the escorts. It does not add drones."],
		["pulse", "Pulse damage", line],
		["pulse_length", "Pulse length", "Adds %d to the wave per rank, %d ranks. The match card adds 250 more, three times." %[int(Balance.getv("research.length_per")), int(Balance.getv("research.length_cap"))]],
		["pulse_drag", "Pulse drag", "Adds %d%% to the base slow per rank. The base slow stops at %d%%. Match ranks add more on top." %[int(round(float(Balance.getv("research.drag_per")) * 100.0)), int(round(float(Balance.getv("pulse.slow_base_cap")) * 100.0))]],
		["hull", "Hull plating", "A little hull and defense per rank. One rank is smaller than one act."],
		["ship_hull", "Health", "Adds 0.75 hull per rank. Cap %d." % int(Balance.getv("research.bulk_cap"))],
		["ship_armor", "Flat defense", "Adds 0.5 defense per rank. Cap %d. This is added before a hit is reduced." % int(Balance.getv("research.armor_cap"))],
		["ship_ward", "Damage reduction", "Each rank removes 0.10% of the damage that gets through defense. Cap %d%%." % int(round(float(Balance.getv("research.ward_max")) * 100.0))],
		["salvage", "Salvage", "Each rank adds %s gold to every kill. Cap %d. It does not make this run stronger." %[Balance.getv("research.salvage_per"), int(Balance.getv("research.salvage_cap"))]],
	]
func _research_board() -> VBoxContainer:
	_research_cards.clear()
	var board := VBoxContainer.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", int(UIKit.px(14)))
	var tracks: Array = []
	for track in _tracks():
		if _track_weapon(str(track[0])) == _research_weapon:
			tracks.append(track)
	var side := UIKit.px(176.0)
	var gap := int(UIKit.px(14.0))
	var col_w := ScreenFit.column_width(get_viewport_rect().size.x)
	var columns := maxi(1, int(col_w / (side + float(gap))))
	columns = mini(columns, maxi(tracks.size(), 1))
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.add_child(center)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	center.add_child(grid)
	for track in tracks:
		grid.add_child(_research_card(track, side))
	_research_detail = PanelContainer.new()
	_research_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_research_detail.add_theme_stylebox_override("panel", UIKit.panel_box())
	_research_detail.visible = false
	board.add_child(_research_detail)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UIKit.px(6)))
	_research_detail.add_child(col)
	_research_detail_title = UIKit.label("", 20, UIKit.TEXT, false, true)
	_research_detail_body = UIKit.label("", 16, UIKit.MUTED)
	_research_detail_cost = UIKit.label("", 16, UIKit.AMBER, true)
	col.add_child(_research_detail_title)
	col.add_child(_research_detail_body)
	col.add_child(_research_detail_cost)
	_research_buy = UIKit.button("BUY", true)
	_research_buy.pressed.connect(_buy_open_research)
	col.add_child(_research_buy)
	_paint_research()
	return board


func _research_card(track: Array, side: float) -> Button:
	var id := str(track[0])
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.flat = false
	card.clip_contents = true
	card.custom_minimum_size = Vector2(side, side * 1.15)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", int(UIKit.px(2)))
	card.add_child(box)
	var icon := ResearchIcon.new()
	icon.track = id
	icon.custom_minimum_size = Vector2(UIKit.px(92), UIKit.px(92))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var rank := UIKit.label("", 15, UIKit.TEXT, true)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cost := UIKit.label("", 15, UIKit.AMBER, true)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rank)
	box.add_child(cost)
	card.mouse_entered.connect(_hover_research.bind(id))
	card.pressed.connect(_hover_research.bind(id))
	_research_cards[id] = {"button": card, "rank": rank, "cost": cost, "icon": icon, "title": str(track[1]), "body": str(track[2])}
	return card


func _card_style(hot: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("0e1624")
	box.border_color = UIKit.AMBER if hot else UIKit.LINE
	box.set_border_width_all(2 if hot else 1)
	box.set_corner_radius_all(6)
	box.content_margin_left = UIKit.px(8)
	box.content_margin_right = UIKit.px(8)
	box.content_margin_top = UIKit.px(10)
	box.content_margin_bottom = UIKit.px(10)
	return box


func _hover_research(id: String) -> void:
	if _research_open == id:
		return
	_research_open = id
	_paint_research()


func _buy_open_research() -> void:
	if _research_open.is_empty():
		return
	if Profile.buy(_research_open):
		Sfx.unlock()
		Sfx.play("ui")
		_paint_research()


func _paint_research() -> void:
	if _research_gold != null and is_instance_valid(_research_gold):
		_research_gold.text = "Gold %d" % int(Profile.gold)
	for id in _research_cards:
		var card: Dictionary = _research_cards[id]
		var unlocked := Profile.track_unlocked(id)
		var rank := Profile.research_rank(id)
		var cap := Profile.research_cap(id)
		var hot: bool = id == _research_open
		var button: Button = card["button"]
		var style := _card_style(hot)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
		button.add_theme_stylebox_override("focus", style)
		var icon: ResearchIcon = card["icon"]
		icon.dim = not unlocked
		var rank_label: Label = card["rank"]
		var cost_label: Label = card["cost"]
		if not unlocked:
			rank_label.text = "LOCKED"
			rank_label.add_theme_color_override("font_color", UIKit.MUTED)
			cost_label.text = ""
		elif rank >= cap:
			rank_label.text = "%d / %d" % [rank, cap]
			rank_label.add_theme_color_override("font_color", UIKit.TEXT)
			cost_label.text = "MAX"
			cost_label.add_theme_color_override("font_color", UIKit.MUTED)
		else:
			rank_label.text = "%d / %d" % [rank, cap]
			rank_label.add_theme_color_override("font_color", UIKit.TEXT)
			cost_label.text = "%d GOLD" % Profile.research_cost(id)
			cost_label.add_theme_color_override("font_color", UIKit.AMBER if Profile.can_buy(id) else UIKit.MUTED)
	if _research_detail == null or not is_instance_valid(_research_detail):
		return
	var open := str(_research_open)
	if not _research_cards.has(open):
		_research_detail.visible = false
		return
	var shown: Dictionary = _research_cards[open]
	_research_detail.visible = true
	_research_detail_title.text = str(shown["title"])
	_research_detail_body.text = str(shown["body"])
	var unlocked_open := Profile.track_unlocked(open)
	var rank_open := Profile.research_rank(open)
	var cap_open := Profile.research_cap(open)
	if not unlocked_open:
		_research_detail_cost.text = "Locked until the act unlocks this weapon."
		_research_buy.visible = false
	elif rank_open >= cap_open:
		_research_detail_cost.text = "MAXED"
		_research_buy.visible = false
	else:
		_research_detail_cost.text = "NEXT   %d GOLD" % Profile.research_cost(open)
		_research_buy.visible = true
		_research_buy.disabled = not Profile.can_buy(open)


func _ask_reset() -> void:
	if _confirm and is_instance_valid(_confirm):
		_confirm.queue_free()
	_confirm = Control.new()
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.65)
	_confirm.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -170
	box.offset_right = 170
	box.offset_top = -90
	box.offset_bottom = 90
	box.add_theme_constant_override("separation", 8)
	_confirm.add_child(box)
	box.add_child(UIKit.label("Erase gold, act level, and research on this device?", 16, UIKit.TEXT))
	var yes := UIKit.button("ERASE", true)
	yes.pressed.connect(func() -> void:
		Profile.reset_progress()
		_confirm.queue_free()
		show_settings()
	)
	box.add_child(yes)
	var no := UIKit.button("CANCEL", false)
	no.pressed.connect(func() -> void: _confirm.queue_free())
	box.add_child(no)


class HomeMark extends Control:
	const Kit = preload("res://scripts/ui_kit.gd")
	var mark := "research":
		set(value):
			mark = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.32
		if radius < 4.0:
			return
		var col := Kit.CYAN
		var accent := Kit.AMBER
		var w := maxf(1.6, radius * 0.1)
		match mark:
			"feats":
				_medal(center, radius, accent, w)
			"combos":
				_link(center, radius, col, accent, w)
			"alliance":
				_pennant(center, radius, col, accent, w)
			"hostiles":
				_hostiles(center, radius, col, accent, w)
			_:
				_flask(center, radius, col, accent, w)

	func _flask(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
		draw_line(center + Vector2(-radius * 0.28, -radius * 0.78), center + Vector2(radius * 0.28, -radius * 0.78), col, w, true)
		draw_line(center + Vector2(-radius * 0.16, -radius * 0.78), center + Vector2(-radius * 0.16, -radius * 0.28), col, w, true)
		draw_line(center + Vector2(radius * 0.16, -radius * 0.78), center + Vector2(radius * 0.16, -radius * 0.28), col, w, true)
		var mouth := center + Vector2(-radius * 0.18, -radius * 0.22)
		var body := PackedVector2Array([
			mouth,
			center + Vector2(radius * 0.18, -radius * 0.22),
			center + Vector2(radius * 0.58, radius * 0.42),
			center + Vector2(radius * 0.46, radius * 0.68),
			center + Vector2(-radius * 0.46, radius * 0.68),
			center + Vector2(-radius * 0.58, radius * 0.42),
			mouth,
		])
		draw_polyline(body, col, w, true)
		draw_line(center + Vector2(-radius * 0.4, radius * 0.22), center + Vector2(radius * 0.4, radius * 0.22), accent, w, true)
		draw_arc(center + Vector2(radius * 0.12, -radius * 0.02), radius * 0.1, 0, TAU, 12, accent, w * 0.7, true)

	func _medal(center: Vector2, radius: float, accent: Color, w: float) -> void:
		var hub := center + Vector2(0, -radius * 0.12)
		draw_arc(hub, radius * 0.46, 0, TAU, 24, accent, w, true)
		var star := PackedVector2Array()
		for i in 10:
			var ang := -PI * 0.5 + float(i) * PI / 5.0
			var reach := radius * (0.26 if i % 2 == 0 else 0.11)
			star.append(hub + Vector2(cos(ang), sin(ang)) * reach)
		draw_colored_polygon(star, accent)
		draw_line(center + Vector2(-radius * 0.24, radius * 0.28), center + Vector2(0, radius * 0.72), accent, w, true)
		draw_line(center + Vector2(radius * 0.24, radius * 0.28), center + Vector2(0, radius * 0.72), accent, w, true)

	func _pennant(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
		var pole := center + Vector2(-radius * 0.48, 0)
		draw_line(pole + Vector2(0, -radius * 0.72), pole + Vector2(0, radius * 0.72), col, w, true)
		var hoist := pole + Vector2(radius * 0.08, -radius * 0.48)
		var fly := center + Vector2(radius * 0.7, -radius * 0.08)
		var foot := pole + Vector2(radius * 0.08, radius * 0.28)
		draw_polyline(PackedVector2Array([hoist, fly, foot, hoist]), accent, w, true)
		var ship := center + Vector2(radius * 0.02, -radius * 0.1)
		draw_polyline(PackedVector2Array([
			ship + Vector2(0, -radius * 0.22),
			ship + Vector2(-radius * 0.16, radius * 0.16),
			ship + Vector2(radius * 0.16, radius * 0.16),
			ship + Vector2(0, -radius * 0.22),
		]), col, w * 0.75, true)

	func _link(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
		draw_arc(center + Vector2(-radius * 0.32, 0), radius * 0.42, -PI * 0.55, PI * 0.55, 18, col, w, true)
		draw_arc(center + Vector2(-radius * 0.32, 0), radius * 0.42, PI * 0.75, PI * 1.25, 10, col, w, true)
		draw_arc(center + Vector2(radius * 0.32, 0), radius * 0.42, PI * 0.45, PI * 1.55, 18, accent, w, true)
		draw_arc(center + Vector2(radius * 0.32, 0), radius * 0.42, -PI * 0.25, PI * 0.25, 10, accent, w, true)

	func _hostiles(center: Vector2, radius: float, col: Color, accent: Color, w: float) -> void:
		var half := radius * 0.78
		draw_polyline(PackedVector2Array([
			center + Vector2(-half, -half),
			center + Vector2(half, -half),
			center + Vector2(half, half),
			center + Vector2(-half, half),
			center + Vector2(-half, -half),
		]), col, w, true)
		var tip := center + Vector2(0, -radius * 0.42)
		var left := center + Vector2(-radius * 0.36, radius * 0.34)
		var right := center + Vector2(radius * 0.36, radius * 0.34)
		draw_polyline(PackedVector2Array([tip, left, right, tip]), accent, w * 0.85, true)


class HostileMark extends Control:
	const ShapesScript = preload("res://scripts/shapes.gd")
	var kind := "circle":
		set(value):
			kind = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.30
		if radius < 4.0:
			return
		ShapesScript.draw_enemy(self, kind, center, radius, ShapesScript.enemy_color(kind))


class BossMark extends Control:
	const ShapesScript = preload("res://scripts/shapes.gd")
	var kind := "circle":
		set(value):
			kind = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.38
		if radius < 4.0:
			return
		ShapesScript.draw_enemy(self, kind, center, radius, ShapesScript.enemy_color(kind))

