extends Control
## Screen router: main menu, research, settings, field notes, and the battle.
## The battle itself is scripts/battle.gd.
const UIKit = preload("res://scripts/ui_kit.gd")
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
	row.add_theme_constant_override("separation", 8)
	row.add_child(_home_status())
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
	var tall := _portrait()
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
	var kinds: Array[String] =["rail", "missile", "laser", "tesla", "drone", "flame"]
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
	root.add_child(_menu_button("RESEARCH", false, show_research, button_w, button_h, button_font))
	root.add_child(_menu_button("FEATS", false, show_feats, button_w, button_h, button_font))
	root.add_child(_menu_button("COMBOS", false, show_combos, button_w, button_h, button_font))
	root.add_child(_menu_button("FIELD NOTES", false, show_notes, button_w, button_h, button_font))
	var extra := UIKit.label(Profile.next_unlock_label(), 16 if tall else 13, UIKit.MUTED)
	extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(extra)
	if tall:
		root.add_child(_flex_spacer(1.0))
func _home_status() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_box())
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	var tall := _portrait()
	var inner := _usable_width() - UIKit.px(148.0)
	inner = clampf(inner, UIKit.px(150.0), UIKit.px(240.0))
	if tall:
		panel.custom_minimum_size = Vector2(inner, 0)
		col.add_child(UIKit.label("ACT %02d" % Profile.act_level, 14, UIKit.AMBER, true))
	else:
		col.add_child(UIKit.label(Profile.act_line(), 13, UIKit.AMBER, true))
	var bar := UIKit.progress_bar(Profile.act_ratio(), UIKit.AMBER)
	bar.custom_minimum_size = Vector2(inner if tall else UIKit.px(168), UIKit.px(8))
	col.add_child(bar)
	if tall:
		var xp := UIKit.label("%s / %s XP" %[_commas(Profile.act_into), _commas(Profile.act_need)], 12, UIKit.AMBER, true)
		xp.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(xp)
	col.add_child(UIKit.label("GOLD %d" % int(Profile.gold), 14, UIKit.TEXT, true))
	col.add_child(UIKit.label("BEST ROUND %d" % Profile.best_round, 14, UIKit.TEXT, true))
	col.add_child(UIKit.label("POINTS %d" % Profile.feat_points, 14, UIKit.AMBER, true))
	return panel
func _menu_button(text: String, primary: bool, action: Callable, width: float = 176.0, height: float = 40.0, font: float = 15.0) -> Button:
	var node := UIKit.button(text, primary)
	node.custom_minimum_size = Vector2(UIKit.px(width), UIKit.px(height))
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.add_theme_font_size_override("font_size", int(round(UIKit.px(font))))
	node.pressed.connect(action)
	return node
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
func _toggle_combo(id: String) -> void:
	Profile.toggle_combo(id)
	Sfx.unlock()
	Sfx.play("ui")
	show_combos()
func show_notes() -> void:
	_page = "notes"
	_built_w = get_viewport_rect().size.x
	_clear()
	var root := _column()
	_back_row(root, "FIELD NOTES")
	var list := _scroll_list(root, 420.0, 14)
	var dir := DirAccess.open("res://notes")
	if dir == null:
		list.add_child(UIKit.label("Notes folder missing from the export.", 16, UIKit.DANGER))
		return
	var files := dir.get_files()
	files.sort()
	for file_name in files:
		if not str(file_name).ends_with(".txt"):
			continue
		var text := FileAccess.get_file_as_string("res://notes/" + str(file_name))
		list.add_child(UIKit.label(str(file_name), 14, UIKit.AMBER, true))
		list.add_child(UIKit.label(text.strip_edges(), 16, UIKit.TEXT))
func _on_leave(retry: bool) -> void:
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
			"notes":
				show_notes()
			"feats":
				show_feats()
			"combos":
				show_combos()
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
	var kinds: Array[String] = ["rail", "missile", "laser", "tesla", "drone", "flame", "ship"]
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
	if track_id.begins_with("flame"):
		return "flame"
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
		"flame":
			return "FLAMETHROWER"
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
		["flame", "Flamethrower damage", line],
		["flame_reach", "Flame reach", "Adds %d range per rank, %d ranks. The match card still stops at %d." %[int(Balance.getv("research.flame_per")), int(Balance.getv("research.flame_cap")), int(Balance.getv("flame.range_cap"))]],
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
