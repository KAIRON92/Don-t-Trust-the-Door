class_name LevelMapView
extends Control

## Level Map: 10 themed chapter cards, 100 individual level buttons with lock/clear/gold/time,
## and "Levels 101–200 — Coming Soon" milestone card until pack_002 is installed.

signal back_pressed()
signal level_selected(level_id: int)

var _selected_chapter: int = 1
var _chapter_box: VBoxContainer
var _level_grid: GridContainer
var _chapter_title: Label
var _chapter_sub: Label
var _progress_lbl: Label
var _coming_soon_lbl: Label

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var lv := GameApp.levels.get_level(GameApp.active_level_id)
	if lv != null:
		_selected_chapter = lv.chapter_id
	_build_ui()
	refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color("#F1EFEA")
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 36
	top.offset_right = -36
	top.offset_top = 22
	top.offset_bottom = 64
	add_child(top)

	var back := Button.new()
	back.text = "←  BACK"
	UiTheme.style_button(back, Color(1, 1, 1, 0.85), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 8, 13)
	back.pressed.connect(func(): GameApp.play_sfx("ui_click"); back_pressed.emit())
	top.add_child(back)

	var title := UiTheme.make_label("LEVEL MAP  ·  10 CHAPTERS", 20, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	_progress_lbl = UiTheme.make_label("0 / 100", 15, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	_progress_lbl.custom_minimum_size = Vector2(140, 0)
	top.add_child(_progress_lbl)

	var body := HBoxContainer.new()
	body.set_anchors_preset(PRESET_FULL_RECT)
	body.offset_left = 36
	body.offset_right = -36
	body.offset_top = 82
	body.offset_bottom = -28
	body.add_theme_constant_override("separation", 24)
	add_child(body)

	# Left: scrollable chapter cards
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	_chapter_box = VBoxContainer.new()
	_chapter_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_chapter_box)

	# Right: chapter detail & 10 level nodes
	var right_card := PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#FAF9F6"), Color(0, 0, 0, 0.08), 14, 1))
	body.add_child(right_card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	right_card.add_child(m)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 14)
	m.add_child(rvb)

	_chapter_title = UiTheme.make_label("", 26, GameConstants.COL_TEXT_DARK)
	rvb.add_child(_chapter_title)
	_chapter_sub = UiTheme.make_label("", 14, GameConstants.COL_TEXT_MUTED)
	rvb.add_child(_chapter_sub)

	_level_grid = GridContainer.new()
	_level_grid.columns = 5
	_level_grid.add_theme_constant_override("h_separation", 14)
	_level_grid.add_theme_constant_override("v_separation", 14)
	_level_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(_level_grid)

	_coming_soon_lbl = UiTheme.make_label("", 13, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	rvb.add_child(_coming_soon_lbl)

func refresh() -> void:
	var manifest := GameApp.levels.manifest
	if manifest == null:
		return
	_progress_lbl.text = "%d / %d CLEARED" % [GameApp.progression.get_completed_count(), GameApp.levels.get_total_loaded()]

	for c in _chapter_box.get_children():
		c.queue_free()
	for ch in manifest.chapters:
		var cid := int(ch["chapter_id"])
		var s_id := int(ch["start_level"])
		var e_id := int(ch["end_level"])
		var clr := GameApp.progression.get_chapter_completed_count(s_id, e_id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(332, 54)
		btn.text = "%02d  %s   (%d/%d)" % [cid, str(ch["name"]).to_upper(), clr, e_id - s_id + 1]
		var sel := (cid == _selected_chapter)
		var bg := GameConstants.COL_PLAYER if sel else Color("#FAF9F6")
		var fg := Color("#F4F2EE") if sel else GameConstants.COL_TEXT_DARK
		UiTheme.style_button(btn, bg, fg, Color(str(ch.get("accent", "#2FA69B"))) if sel else Color(0, 0, 0, 0.1), 10, 13)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func():
			_selected_chapter = cid
			GameApp.play_sfx("ui_click")
			refresh()
		)
		_chapter_box.add_child(btn)

	# Coming Soon card (only honest placeholder until pack_002 is installed)
	if GameApp.progression.should_show_coming_soon(manifest):
		var cs_panel := PanelContainer.new()
		cs_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#E9E6DF"), Color(0, 0, 0, 0.08), 10, 1))
		var cs_lbl := UiTheme.make_label(manifest.next_pack_label, 12, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		cs_lbl.custom_minimum_size = Vector2(0, 44)
		cs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cs_panel.add_child(cs_lbl)
		_chapter_box.add_child(cs_panel)

	var active_ch := manifest.get_chapter(_selected_chapter)
	_chapter_title.text = "CHAPTER %02d  ·  %s" % [_selected_chapter, str(active_ch.get("name", "")).to_upper()]
	_chapter_sub.text = str(active_ch.get("subtitle", ""))

	for c in _level_grid.get_children():
		c.queue_free()
	var s_lv := int(active_ch.get("start_level", 1))
	var e_lv := int(active_ch.get("end_level", 10))
	for lid in range(s_lv, e_lv + 1):
		var lv := GameApp.levels.get_level(lid)
		var unlocked := GameApp.progression.is_level_unlocked(lid)
		var rec := GameApp.progression.get_record(lid)
		var done := not rec.is_empty()
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, 92)
		var badge := "★ GOLD" if bool(rec.get("gold", false)) else ("✓ CLEAR" if done else ("PLAY" if unlocked else "LOCKED"))
		var time_str := GameConstants.format_time_precise(float(rec["best_time"])) if done else ""
		var lv_name := lv.name if lv != null else "Level %d" % lid
		btn.text = "%02d\n%s\n%s %s" % [lid, lv_name, badge, time_str]
		btn.disabled = not unlocked
		var bg := Color("#EBF5DF") if done else (Color("#FFFFFF") if unlocked else Color("#ECEAE4"))
		var border := Color("#4E8E1E") if done else Color(0, 0, 0, 0.14)
		UiTheme.style_button(btn, bg, GameConstants.COL_TEXT_DARK, border, 10, 12)
		btn.pressed.connect(func():
			GameApp.play_sfx("ui_click")
			level_selected.emit(lid)
		)
		_level_grid.add_child(btn)

	if GameApp.progression.is_pack_milestone_reached(manifest):
		_coming_soon_lbl.text = "MILESTONE CLEARED!  %s" % manifest.next_pack_label
	else:
		_coming_soon_lbl.text = "Clear Level %d to finish Launch Campaign. All levels are solvable offline with Runner." % manifest.end_level_id
