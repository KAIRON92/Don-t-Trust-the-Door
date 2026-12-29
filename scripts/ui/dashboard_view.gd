class_name DashboardView
extends Control

## Clean original game-native Main Dashboard.
## Persistent live animated character showcase center, PLAY/CONTINUE, current level,
## coins & inventory summary, and Settings modal. Zero web-dashboard look!

signal play_pressed(level_id: int)
signal open_map()
signal open_characters()
signal open_inventory()

var _t: float = 0.0
var _settings_open: bool = false
var _coins_label: Label
var _inv_label: Label
var _level_label: Label
var _play_btn: Button
var _settings_panel: PanelContainer

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	refresh()

func _build_ui() -> void:
	# Top bar (minimalist, clean negative space)
	var top := HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 40
	top.offset_right = -40
	top.offset_top = 26
	top.offset_bottom = 72
	add_child(top)

	var left_info := HBoxContainer.new()
	left_info.add_theme_constant_override("separation", 18)
	top.add_child(left_info)

	_coins_label = UiTheme.make_label("COINS  0", 16, GameConstants.COL_TEXT_DARK)
	left_info.add_child(_coins_label)
	_inv_label = UiTheme.make_label("REVIVES  2   SHIELD  1", 14, GameConstants.COL_TEXT_MUTED)
	left_info.add_child(_inv_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var settings_btn := Button.new()
	settings_btn.text = "SETTINGS"
	UiTheme.style_button(settings_btn, Color(1, 1, 1, 0.72), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 8, 13)
	settings_btn.pressed.connect(func():
		GameApp.play_sfx("ui_click")
		_toggle_settings(true)
	)
	top.add_child(settings_btn)

	# Bottom navigation dock (game-native, clean silhouette framing)
	var dock := VBoxContainer.new()
	dock.set_anchors_preset(PRESET_CENTER_BOTTOM)
	dock.offset_left = -380
	dock.offset_right = 380
	dock.offset_top = -170
	dock.offset_bottom = -32
	dock.add_theme_constant_override("separation", 14)
	dock.alignment = BoxContainer.ALIGNMENT_END
	add_child(dock)

	var play_row := HBoxContainer.new()
	play_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_child(play_row)

	_play_btn = Button.new()
	_play_btn.custom_minimum_size = Vector2(300, 56)
	UiTheme.style_button(_play_btn, GameConstants.COL_PLAYER, Color("#F4F2EE"), Color("#4E8E1E"), 12, 20)
	_play_btn.pressed.connect(func():
		GameApp.play_sfx("ui_click")
		play_pressed.emit(GameApp.active_level_id)
	)
	play_row.add_child(_play_btn)

	var nav_row := HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 14)
	dock.add_child(nav_row)

	var map_btn := Button.new()
	map_btn.text = "LEVEL MAP"
	map_btn.custom_minimum_size = Vector2(165, 42)
	UiTheme.style_button(map_btn, Color(1, 1, 1, 0.85), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 10, 14)
	map_btn.pressed.connect(func():
		GameApp.play_sfx("ui_click")
		open_map.emit()
	)
	nav_row.add_child(map_btn)

	var char_btn := Button.new()
	char_btn.text = "CHARACTERS"
	char_btn.custom_minimum_size = Vector2(165, 42)
	UiTheme.style_button(char_btn, Color(1, 1, 1, 0.85), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 10, 14)
	char_btn.pressed.connect(func():
		GameApp.play_sfx("ui_click")
		open_characters.emit()
	)
	nav_row.add_child(char_btn)

	var shop_btn := Button.new()
	shop_btn.text = "ITEMS / SHOP"
	shop_btn.custom_minimum_size = Vector2(165, 42)
	UiTheme.style_button(shop_btn, Color(1, 1, 1, 0.85), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 10, 14)
	shop_btn.pressed.connect(func():
		GameApp.play_sfx("ui_click")
		open_inventory.emit()
	)
	nav_row.add_child(shop_btn)

	_level_label = UiTheme.make_label("", 13, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	dock.add_child(_level_label)

	_build_settings_panel()

func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_preset(PRESET_CENTER)
	_settings_panel.offset_left = -220
	_settings_panel.offset_right = 220
	_settings_panel.offset_top = -195
	_settings_panel.offset_bottom = 195
	_settings_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#FAF9F6"), Color(0, 0, 0, 0.14), 14, 1))
	add_child(_settings_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	_settings_panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	vb.add_child(UiTheme.make_label("SETTINGS", 20, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER))

	var rm := CheckButton.new()
	rm.text = "Reduced Motion"
	rm.button_pressed = bool(GameApp.settings.get("reduced_motion", false))
	rm.toggled.connect(func(v): GameApp.settings["reduced_motion"] = v; GameApp.save_user_data())
	vb.add_child(rm)

	var hap := CheckButton.new()
	hap.text = "Haptics (Android)"
	hap.button_pressed = bool(GameApp.settings.get("haptics", true))
	hap.toggled.connect(func(v): GameApp.settings["haptics"] = v; GameApp.save_user_data())
	vb.add_child(hap)

	var skip_i := CheckButton.new()
	skip_i.text = "Skip Intro Animation"
	skip_i.button_pressed = bool(GameApp.settings.get("skip_intro", false))
	skip_i.toggled.connect(func(v): GameApp.settings["skip_intro"] = v; GameApp.save_user_data())
	vb.add_child(skip_i)

	vb.add_child(UiTheme.make_label("Sound Effects Volume", 13, GameConstants.COL_TEXT_MUTED))
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = float(GameApp.settings.get("sfx_volume", 0.75))
	vol.value_changed.connect(func(v): GameApp.settings["sfx_volume"] = v; GameApp.save_user_data())
	vb.add_child(vol)

	vb.add_child(UiTheme.make_label("Touch Controls Opacity", 13, GameConstants.COL_TEXT_MUTED))
	var opac := HSlider.new()
	opac.min_value = 0.35
	opac.max_value = 1.0
	opac.step = 0.05
	opac.value = float(GameApp.settings.get("control_opacity", 0.85))
	opac.value_changed.connect(func(v): GameApp.settings["control_opacity"] = v; GameApp.save_user_data())
	vb.add_child(opac)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var reset_btn := Button.new()
	reset_btn.text = "RESET SAVE"
	UiTheme.style_button(reset_btn, Color("#F2DEDB"), GameConstants.COL_DANGER, Color(0.75, 0.25, 0.22, 0.3), 8, 12)
	reset_btn.pressed.connect(func():
		GameApp.reset_progress()
		refresh()
		_toggle_settings(false)
	)
	btn_row.add_child(reset_btn)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	UiTheme.style_button(close_btn, GameConstants.COL_PLAYER, Color("#F4F2EE"), Color.TRANSPARENT, 8, 13)
	close_btn.pressed.connect(func():
		GameApp.play_sfx("ui_click")
		_toggle_settings(false)
	)
	btn_row.add_child(close_btn)

func _toggle_settings(open: bool) -> void:
	_settings_open = open
	_settings_panel.visible = open

func refresh() -> void:
	var lid := clampi(GameApp.active_level_id, 1, maxi(1, GameApp.levels.get_max_level_id()))
	var lv := GameApp.levels.get_level(lid)
	var is_new := GameApp.progression.get_completed_count() == 0
	_play_btn.text = ("PLAY  LEVEL %02d" % lid) if is_new else ("CONTINUE  LEVEL %02d" % lid)
	_coins_label.text = "COINS  %d" % GameApp.inventory.coins
	_inv_label.text = "REVIVES  %d   ·   SHIELD  %d   ·   SLOW  %d" % [
		GameApp.inventory.get_item_qty("revive"),
		GameApp.inventory.get_item_qty("shield"),
		GameApp.inventory.get_item_qty("slow_time")
	]
	var total_lv := GameApp.levels.get_total_loaded()
	var cleared := GameApp.progression.get_completed_count()
	var lv_name := lv.name if lv != null else ""
	_level_label.text = "%s   ·   %d / %d CLEARED   ·   CHARACTER: %s" % [
		lv_name.to_upper(),
		cleared,
		total_lv,
		GameApp.characters.get_selected().display_name.to_upper()
	]
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if not bool(GameApp.settings.get("reduced_motion", false)):
		queue_redraw()

func _draw() -> void:
	var sz := size
	var s := minf(sz.x / 1280.0, sz.y / 720.0)
	var ox := (sz.x - 1280.0 * s) * 0.5
	var oy := (sz.y - 720.0 * s) * 0.5
	var ch := GameApp.levels.get_chapter_for_level(GameApp.active_level_id)
	DrawHelpers.draw_chapter_background(self, Rect2(Vector2.ZERO, sz), ch, _t)

	draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))

	var text_col := Color(str(ch.get("text", "#262629")))
	var floor_top := Color(str(ch.get("floor_top", "#9A9894")))
	var floor_face := Color(str(ch.get("floor_face", "#85837F")))

	# Title mark with flanking hairlines (clean reference signature)
	DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 640.0, 140.0, "DON'T TRUST THE DOOR", 34, text_col, 7.0)
	var line_col := Color(text_col.r, text_col.g, text_col.b, 0.35)
	draw_line(Vector2(290, 128), Vector2(380, 128), line_col, 1.5)
	draw_line(Vector2(900, 128), Vector2(990, 128), line_col, 1.5)

	# Suspended subtle platform + cables in background
	DrawHelpers.draw_suspended_platform(self, Rect2(510, 250, 260, 26), floor_top, floor_face, 0.0)

	# Showcase stage floor
	DrawHelpers.draw_bevel_block(self, Rect2(-260, 490, 1800, 380), floor_top, floor_face, false)

	# Live EXIT door on right of showcase stage
	DrawHelpers.draw_exit_door(self, ThemeDB.fallback_font, Vector2(920, 490), ch, true, _t, "EXIT", false)

	# Amber floor switch & suspicious rising block
	draw_rect(Rect2(675, 484, 52, 6), Color(str(ch.get("signal", "#D86F45"))))
	var block_h := 36.0 + maxf(0.0, sin(_t * 1.4)) * 38.0
	DrawHelpers.draw_bevel_block(self, Rect2(745, 490 - block_h, 58, block_h), floor_top, floor_face, true)

	# Persistent live animated preview of selected character
	var ch_def := GameApp.characters.get_selected()
	var skin := GameApp.catalog.get_skin(GameApp.inventory.equipped_skin)
	var accent := Color(str(skin.get("accent_color", ch_def.accent_color.to_html())))
	var bob_x := 465.0 + sin(_t * 1.1) * 42.0
	var vel_x := cos(_t * 1.1) * 42.0
	DrawHelpers.draw_player_silhouette(
		self,
		Vector2(bob_x, 490.0),
		1.0 if vel_x >= -5.0 else -1.0,
		_t * 10.0,
		true,
		Vector2(vel_x, 0.0),
		ch_def.body_color,
		accent,
		ch_def.silhouette,
		1.55,
		ch_def.ability_id == "shield",
		_t
	)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
