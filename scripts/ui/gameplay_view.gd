class_name GameplayView
extends Control

## Live 2.5D minimalist gameplay view matching APPROVED_VISUAL_REFERENCE.png.
## Renders GameSession at fixed 60 Hz ticks, handles simultaneous multi-touch controls,
## flowing physics scarf, dissolve particles, chapter themes, blackout halos,
## Pause, Failure (fast free TRY AGAIN + optional Revive), and Level Clear / Level 100 milestone.

signal exit_to_dashboard()
signal exit_to_map()
signal load_next_level(level_id: int)

var session: GameSession = GameSession.new()
var input_router: InputRouter = InputRouter.new()

var _chapter: Dictionary = {}
var _t: float = 0.0
var _accum: float = 0.0
var _cam_x: float = 0.0
var _shake: float = 0.0
var _banner_alpha: float = 1.0
var _scarf_pts: Array[Vector2] = []
var _particles: Array[Dictionary] = []
var _active_touches: Dictionary = {} # touch_index -> control_name

# Overlays
var _pause_overlay: PanelContainer
var _fail_overlay: PanelContainer
var _clear_overlay: PanelContainer
var _fail_reason_lbl: Label
var _fail_revive_btn: Button
var _fail_ad_btn: Button
var _clear_title_lbl: Label
var _clear_stats_lbl: Label
var _clear_reward_lbl: Label
var _clear_milestone_lbl: Label
var _clear_next_btn: Button
var _pause_btn: Button
var _hint_active_lbl: Label
var _last_clear_result: Dictionary = {}

# Touch button virtual layout (bottom corners, landscape safe-area aware)
var _btn_left := Vector2(96, 632)
var _btn_right := Vector2(216, 632)
var _btn_jump := Vector2(1176, 632)
var _btn_ability := Vector2(1062, 632)
var _btn_radius := 44.0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	session.sfx_requested.connect(func(n): GameApp.play_sfx(n))
	session.died.connect(_on_died)
	session.cleared.connect(_on_cleared)
	session.respawned_from_revive.connect(_on_revived)
	_build_overlays()
	_reset_scarf()

func start_level(level_id: int) -> void:
	var lv := GameApp.levels.get_level(level_id)
	if lv == null:
		return
	GameApp.active_level_id = level_id
	_chapter = GameApp.levels.get_chapter_for_level(level_id)
	session.load_level(lv, GameApp.characters.get_selected())
	_cam_x = 0.0
	_banner_alpha = 1.0
	_particles.clear()
	_active_touches.clear()
	input_router.clear_touch()
	_hide_overlays()
	_reset_scarf()
	_update_pause_btn_style()
	queue_redraw()

func _reset_scarf() -> void:
	_scarf_pts.clear()
	var anchor := Vector2(session.player_pos.x + 8.0, session.player_pos.y + 18.0)
	for i in 5:
		_scarf_pts.append(anchor + Vector2(-float(i) * 7.0, 0.0))

func _build_overlays() -> void:
	# Minimalist top-right pause button (matches || reference icon)
	_pause_btn = Button.new()
	_pause_btn.text = "||"
	_pause_btn.set_anchors_preset(PRESET_TOP_RIGHT)
	_pause_btn.offset_left = -78
	_pause_btn.offset_right = -24
	_pause_btn.offset_top = 18
	_pause_btn.offset_bottom = 62
	_pause_btn.pressed.connect(func():
		if session.state == GameConstants.SessionState.PAUSED:
			_resume()
		elif not (session.state in [GameConstants.SessionState.DEAD, GameConstants.SessionState.CLEAR]):
			session.set_paused(true)
			_pause_overlay.visible = true
			GameApp.play_sfx("ui_click")
	)
	add_child(_pause_btn)

	_hint_active_lbl = UiTheme.make_label("", 12, Color("#D86F45"), HORIZONTAL_ALIGNMENT_CENTER)
	_hint_active_lbl.set_anchors_preset(PRESET_TOP_WIDE)
	_hint_active_lbl.offset_top = 66
	_hint_active_lbl.offset_bottom = 88
	add_child(_hint_active_lbl)

	# Pause Overlay
	_pause_overlay = _make_modal(420, 290)
	var pvb := _modal_vbox(_pause_overlay)
	pvb.add_child(UiTheme.make_label("PAUSED", 26, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER))
	var res_b := _modal_btn("RESUME", GameConstants.COL_PLAYER, Color("#F4F2EE"))
	res_b.pressed.connect(_resume)
	pvb.add_child(res_b)
	var rst_b := _modal_btn("RESTART LEVEL", Color("#ECEAE4"), GameConstants.COL_TEXT_DARK)
	rst_b.pressed.connect(func(): _quick_restart(true))
	pvb.add_child(rst_b)
	var map_b := _modal_btn("LEVEL MAP", Color("#ECEAE4"), GameConstants.COL_TEXT_DARK)
	map_b.pressed.connect(func(): _hide_overlays(); exit_to_map.emit())
	pvb.add_child(map_b)
	var home_b := _modal_btn("DASHBOARD", Color("#ECEAE4"), GameConstants.COL_TEXT_DARK)
	home_b.pressed.connect(func(): _hide_overlays(); exit_to_dashboard.emit())
	pvb.add_child(home_b)

	# Failure Overlay (prominent free TRY AGAIN, optional Revive / Mock Ad, no forced ads!)
	_fail_overlay = _make_modal(440, 320)
	var fvb := _modal_vbox(_fail_overlay)
	fvb.add_child(UiTheme.make_label("SO CLOSE", 26, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER))
	_fail_reason_lbl = UiTheme.make_label("", 13, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_fail_reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(_fail_reason_lbl)

	var try_b := _modal_btn("TRY AGAIN  (FREE)", GameConstants.COL_PLAYER, Color("#F4F2EE"))
	try_b.custom_minimum_size = Vector2(0, 48)
	try_b.pressed.connect(func(): _quick_restart(false))
	fvb.add_child(try_b)

	_fail_revive_btn = _modal_btn("USE REVIVE CHARGE", Color("#EBF5DF"), Color("#3C6D18"))
	_fail_revive_btn.pressed.connect(func():
		if GameApp.inventory.consume_item("revive", 1):
			GameApp.save_user_data()
			_hide_overlays()
			session.revive_at_checkpoint()
	)
	fvb.add_child(_fail_revive_btn)

	_fail_ad_btn = _modal_btn("WATCH AD: +1 REVIVE (TEST)", Color("#EFECE6"), GameConstants.COL_TEXT_DARK)
	_fail_ad_btn.pressed.connect(func():
		GameApp.ads.simulated_outcome = MockAds.SimulatedOutcome.EARNED
		GameApp.ads.show_rewarded("revive", "revive")
		GameApp.save_user_data()
		_refresh_fail_buttons()
	)
	fvb.add_child(_fail_ad_btn)

	var f_home := _modal_btn("DASHBOARD", Color.TRANSPARENT, GameConstants.COL_TEXT_MUTED)
	f_home.pressed.connect(func(): _hide_overlays(); exit_to_dashboard.emit())
	fvb.add_child(f_home)

	# Level Clear Overlay (+ special Level 100 Milestone)
	_clear_overlay = _make_modal(470, 355)
	var cvb := _modal_vbox(_clear_overlay)
	_clear_title_lbl = UiTheme.make_label("LEVEL CLEARED", 26, Color("#3F7D18"), HORIZONTAL_ALIGNMENT_CENTER)
	cvb.add_child(_clear_title_lbl)
	_clear_stats_lbl = UiTheme.make_label("", 15, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	cvb.add_child(_clear_stats_lbl)
	_clear_reward_lbl = UiTheme.make_label("", 14, GameConstants.COL_AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	cvb.add_child(_clear_reward_lbl)
	_clear_milestone_lbl = UiTheme.make_label("", 13, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_clear_milestone_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cvb.add_child(_clear_milestone_lbl)

	_clear_next_btn = _modal_btn("NEXT LEVEL", GameConstants.COL_PLAYER, Color("#F4F2EE"))
	_clear_next_btn.custom_minimum_size = Vector2(0, 48)
	_clear_next_btn.pressed.connect(func():
		var next_id := session.level.level_id + 1
		if next_id <= GameApp.levels.get_max_level_id():
			load_next_level.emit(next_id)
		else:
			exit_to_map.emit()
	)
	cvb.add_child(_clear_next_btn)

	var c_row := HBoxContainer.new()
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 12)
	cvb.add_child(c_row)
	var c_rep := _modal_btn("REPLAY", Color("#ECEAE4"), GameConstants.COL_TEXT_DARK)
	c_rep.pressed.connect(func(): _quick_restart(true))
	c_row.add_child(c_rep)
	var c_map := _modal_btn("LEVEL MAP", Color("#ECEAE4"), GameConstants.COL_TEXT_DARK)
	c_map.pressed.connect(func(): _hide_overlays(); exit_to_map.emit())
	c_row.add_child(c_map)

func _make_modal(w: float, h: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.visible = false
	pc.set_anchors_preset(PRESET_CENTER)
	pc.offset_left = -w * 0.5
	pc.offset_right = w * 0.5
	pc.offset_top = -h * 0.5
	pc.offset_bottom = h * 0.5
	pc.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#FAF9F6"), Color(0, 0, 0, 0.14), 16, 1))
	add_child(pc)
	return pc

func _modal_vbox(parent: PanelContainer) -> VBoxContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	parent.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)
	return vb

func _modal_btn(label: String, bg: Color, fg: Color) -> Button:
	var b := Button.new()
	b.text = label
	UiTheme.style_button(b, bg, fg, Color(0, 0, 0, 0.08), 10, 14)
	return b

func _hide_overlays() -> void:
	_pause_overlay.visible = false
	_fail_overlay.visible = false
	_clear_overlay.visible = false

func _update_pause_btn_style() -> void:
	var is_dark := bool(_chapter.get("dark", false))
	var fg := Color("#F2F1EE") if is_dark else Color("#262629")
	UiTheme.style_button(_pause_btn, Color(0, 0, 0, 0.0), fg, Color.TRANSPARENT, 8, 22)

func _resume() -> void:
	_pause_overlay.visible = false
	session.set_paused(false)
	GameApp.play_sfx("ui_click")

func _quick_restart(reset_deaths: bool) -> void:
	_hide_overlays()
	_particles.clear()
	session.restart(reset_deaths)
	_reset_scarf()
	_banner_alpha = 0.0
	GameApp.play_sfx("ui_click")

func _on_died(reason: String) -> void:
	_spawn_dissolve()
	_shake = 0.0 if bool(GameApp.settings.get("reduced_motion", false)) else 0.9
	GameApp.vibrate_ms(35)
	var fails := GameApp.progression.record_failure(session.level.level_id)
	GameApp.save_user_data()
	var nice_reason := "Time expired." if reason == "timeout" else ("Fell into a gap." if reason == "pit" else "Caught by a trap.")
	if fails >= GameConstants.HINT_FAIL_THRESHOLD and not session.level.hint_text.is_empty():
		nice_reason += "\nHint: %s" % session.level.hint_text
	_fail_reason_lbl.text = nice_reason
	_refresh_fail_buttons()
	_fail_overlay.visible = true

func _refresh_fail_buttons() -> void:
	var rev_qty := GameApp.inventory.get_item_qty("revive")
	_fail_revive_btn.text = "USE REVIVE CHARGE (%d OWNED)" % rev_qty
	_fail_revive_btn.disabled = rev_qty <= 0
	var ad_left := GameApp.ads.get_session_remaining()
	_fail_ad_btn.visible = GameApp.ads.is_available("revive")
	_fail_ad_btn.text = "WATCH AD: +1 REVIVE (TEST · %d LEFT)" % ad_left

func _on_revived() -> void:
	_particles.clear()
	_reset_scarf()

func _on_cleared(result: Dictionary) -> void:
	_last_clear_result = result
	var lv := session.level
	var max_id := GameApp.levels.get_max_level_id()
	var p_res := GameApp.progression.record_clear(
		lv.level_id,
		float(result["clear_time"]),
		int(result["deaths"]),
		bool(result["unassisted"]),
		lv.medal_gold_time,
		max_id
	)
	var coins := GameApp.economy.grant_level_reward(
		lv.level_id,
		str(result["run_id"]),
		bool(p_res["is_first_clear"]),
		lv.reward_coins_first,
		lv.reward_coins_replay
	)
	GameApp.save_user_data()

	var is_final := lv.level_id >= max_id
	_clear_title_lbl.text = "CAMPAIGN COMPLETE!" if is_final else ("LEVEL %02d CLEARED" % lv.level_id)
	var medal := "★ GOLD" if bool(p_res["gold"]) else ("○ NO DEATH" if bool(p_res["no_death"]) else "✓ CLEARED")
	_clear_stats_lbl.text = "Time: %s   ·   Deaths: %d   ·   %s" % [
		GameConstants.format_time_precise(float(result["clear_time"])),
		int(result["deaths"]),
		medal
	]
	_clear_reward_lbl.text = "+%d COINS  (%s)" % [coins, "First Clear" if bool(p_res["is_first_clear"]) else "Replay Bonus"]
	if is_final and GameApp.progression.should_show_coming_soon(GameApp.levels.manifest):
		_clear_milestone_lbl.text = "You beat all 100 levels!\n%s" % GameApp.levels.manifest.next_pack_label
		_clear_next_btn.text = "RETURN TO MAP"
	else:
		_clear_milestone_lbl.text = "Unassisted Run" if bool(result["unassisted"]) else "Assisted Run (ability/item used)"
		_clear_next_btn.text = "NEXT LEVEL (%02d)" % (lv.level_id + 1)
	_clear_overlay.visible = true

func _spawn_dissolve() -> void:
	_particles.clear()
	var c := session.get_player_rect().get_center()
	var ch_def := GameApp.characters.get_selected()
	var skin := GameApp.catalog.get_skin(GameApp.inventory.equipped_skin)
	var accent := Color(str(skin.get("accent_color", ch_def.accent_color.to_html())))
	for i in 24:
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(55.0, 240.0)
		_particles.append({
			"pos": c + Vector2(randf_range(-10, 10), randf_range(-18, 18)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 90.0),
			"size": randf_range(4.0, 9.0),
			"life": randf_range(0.45, 0.85),
			"max_life": 0.85,
			"col": accent if i % 4 == 0 else ch_def.body_color
		})

func _process(delta: float) -> void:
	if not visible or session.level == null:
		return
	_t += delta
	_shake = maxf(0.0, _shake - delta * 4.0)
	if session.timer_started:
		_banner_alpha = maxf(0.0, _banner_alpha - delta * 1.4)

	# Fixed 60 Hz simulation accumulator
	_accum += minf(delta, 0.05)
	while _accum >= GameConstants.PHYSICS_DT:
		_accum -= GameConstants.PHYSICS_DT
		var inp := input_router.sample_actions(true)
		session.step(GameConstants.PHYSICS_DT, inp)
		_update_scarf(GameConstants.PHYSICS_DT)

	# Quick keyboard restart (R)
	if Input.is_physical_key_pressed(KEY_R) and session.state == GameConstants.SessionState.DEAD:
		_quick_restart(false)

	# Update dissolve particles
	for p in _particles:
		p["life"] = float(p["life"]) - delta
		p["vel"] = (p["vel"] as Vector2) + Vector2(0, 420.0 * delta)
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
	_particles = _particles.filter(func(p): return float(p["life"]) > 0.0)

	# Smooth camera follow for wide scrolling levels
	var target_cam := clampf(session.player_pos.x - 440.0, 0.0, maxf(0.0, session.level.world_width - 1280.0))
	_cam_x = lerpf(_cam_x, target_cam, clampf(delta * 6.5, 0.0, 1.0))

	if session.ability.hint_remaining > 0.0:
		_hint_active_lbl.text = "TRIGGER SENSE ACTIVE (%.1fs)" % session.ability.hint_remaining
	elif session.ability.slow_time_remaining > 0.0:
		_hint_active_lbl.text = "TEMPO PULSE ACTIVE (%.1fs)" % session.ability.slow_time_remaining
	else:
		_hint_active_lbl.text = ""

	queue_redraw()

func _update_scarf(dt: float) -> void:
	if _scarf_pts.is_empty():
		return
	var f := session.facing
	var anchor := Vector2(session.player_pos.x + 12.0 - f * 4.0, session.player_pos.y + 18.0)
	_scarf_pts[0] = anchor
	var wind := -f * (68.0 + absf(session.player_vel.x) * 0.45)
	for i in range(1, _scarf_pts.size()):
		var prev := _scarf_pts[i - 1]
		var target := prev + Vector2(-f * 7.5, sin(_t * 10.0 + float(i) * 0.9) * 1.9)
		_scarf_pts[i] = _scarf_pts[i].lerp(target, clampf(dt * 18.0, 0.0, 1.0))
		_scarf_pts[i].x += wind * dt * 0.02

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var vpos := _screen_to_virtual(event.position)
		if event.pressed:
			var hit := _hit_touch_button(vpos)
			if not hit.is_empty():
				_active_touches[event.index] = hit
				_apply_touch_states()
		else:
			_active_touches.erase(event.index)
			_apply_touch_states()
	elif event is InputEventScreenDrag:
		var vpos := _screen_to_virtual(event.position)
		var hit := _hit_touch_button(vpos)
		if not hit.is_empty():
			_active_touches[event.index] = hit
		else:
			_active_touches.erase(event.index)
		_apply_touch_states()

func _screen_to_virtual(p: Vector2) -> Vector2:
	var s := minf(size.x / 1280.0, size.y / 720.0)
	var ox := (size.x - 1280.0 * s) * 0.5
	var oy := (size.y - 720.0 * s) * 0.5
	return Vector2((p.x - ox) / maxf(s, 0.001), (p.y - oy) / maxf(s, 0.001))

func _hit_touch_button(vp: Vector2) -> String:
	var r := _btn_radius * float(GameApp.settings.get("control_scale", 1.0)) * 1.32
	if vp.distance_to(_btn_left) <= r:
		return "left"
	if vp.distance_to(_btn_right) <= r:
		return "right"
	if vp.distance_to(_btn_jump) <= r:
		return "jump"
	if session.ability.ability_id != "none" and vp.distance_to(_btn_ability) <= r:
		return "ability"
	return ""

func _apply_touch_states() -> void:
	input_router.move_left_touch = false
	input_router.move_right_touch = false
	input_router.jump_touch = false
	input_router.ability_touch = false
	for val in _active_touches.values():
		match str(val):
			"left": input_router.move_left_touch = true
			"right": input_router.move_right_touch = true
			"jump": input_router.jump_touch = true
			"ability": input_router.ability_touch = true

func _draw() -> void:
	if session.level == null:
		return
	var sz := size
	var s := minf(sz.x / 1280.0, sz.y / 720.0)
	var ox := (sz.x - 1280.0 * s) * 0.5
	var oy := (sz.y - 720.0 * s) * 0.5
	var sx := sin(_t * 82.0) * 6.0 * _shake
	var sy := cos(_t * 68.0) * 4.0 * _shake

	DrawHelpers.draw_chapter_background(self, Rect2(Vector2.ZERO, sz), _chapter, _t)

	draw_set_transform(Vector2(ox - _cam_x * s + sx, oy + sy), 0.0, Vector2(s, s))

	var floor_top := Color(str(_chapter.get("floor_top", "#9A9894")))
	var floor_face := Color(str(_chapter.get("floor_face", "#85837F")))
	var signal_col := Color(str(_chapter.get("signal", "#D86F45")))
	var danger_col := Color(str(_chapter.get("danger", "#C9423A")))
	var text_col := Color(str(_chapter.get("text", "#262629")))
	var is_dark := bool(_chapter.get("dark", false))

	# Platforms (suspended slabs get hanging cables matching reference!)
	for p in session.level.platforms:
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		if bool(p.get("suspended", false)):
			DrawHelpers.draw_suspended_platform(self, r, floor_top, floor_face, 0.0)
		else:
			DrawHelpers.draw_bevel_block(self, r, floor_top, floor_face, r.position.y < 520.0)

	# Safe checkpoints (subtle floor seam)
	for cp in session.level.checkpoints:
		draw_rect(Rect2(float(cp[0]) - 10.0, float(cp[1]) - 3.0, 20.0, 3.0), Color(str(_chapter.get("accent", "#2FA69B"))))

	# Genuine EXIT door with always legible EXIT sign immediately above it
	DrawHelpers.draw_exit_door(self, ThemeDB.fallback_font, session.level.exit_pos, _chapter, session.exit_unlocked, _t, "EXIT", false)

	# Traps
	var show_hints := (session.ability.hint_remaining > 0.0) or (GameApp.progression.get_fail_count(session.level.level_id) >= GameConstants.HINT_FAIL_THRESHOLD)
	for rt in session.traps:
		_draw_trap(rt, floor_top, floor_face, signal_col, danger_col, show_hints)

	# Player silhouette + physics scarf
	if session.state != GameConstants.SessionState.DEAD:
		var ch_def := GameApp.characters.get_selected()
		var skin := GameApp.catalog.get_skin(GameApp.inventory.equipped_skin)
		var accent := Color(str(skin.get("accent_color", ch_def.accent_color.to_html())))
		var body_col := ch_def.body_color if not is_dark else Color("#E8E6E1")
		var foot := Vector2(session.player_pos.x + GameConstants.PLAYER_WIDTH * 0.5, session.player_pos.y + GameConstants.PLAYER_HEIGHT)
		var blink := session.grace_timer > 0.0 and int(_t * 16.0) % 2 == 0
		if not blink:
			DrawHelpers.draw_player_silhouette(
				self, foot, session.facing, session.anim_phase, session.on_ground, session.player_vel,
				body_col, accent, ch_def.silhouette, 1.0, session.ability.shield_active, _t, _scarf_pts
			)

	# Dissolve particles
	for p in _particles:
		var a := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["col"]
		var sz_p := float(p["size"]) * a
		var pp: Vector2 = p["pos"]
		draw_rect(Rect2(pp.x - sz_p * 0.5, pp.y - sz_p * 0.5, sz_p, sz_p), Color(col.r, col.g, col.b, a))

	draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))

	# Subtle blackout vignette overlay (Chapter 09) — preserves player & EXIT clarity!
	if session.level.blackout_level > 0.01:
		var ba := clampf(session.level.blackout_level * 0.55, 0.0, 0.52)
		var px_scr := session.player_pos.x - _cam_x + 12.0
		var py_scr := session.player_pos.y + 26.0
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.03, 0.04, ba))
		# Soft spotlight rings around player & EXIT
		draw_circle(Vector2(px_scr, py_scr), 135.0, Color(1, 0.96, 0.85, 0.12))
		var ex_scr := session.level.exit_pos.x - _cam_x
		if ex_scr > -60 and ex_scr < 1340:
			draw_circle(Vector2(ex_scr, session.level.exit_pos.y - 45.0), 110.0, Color(0.75, 1.0, 0.35, 0.14))

	# HUD Top-left: LEVEL XX  |  Top-center: 00:00 timer
	DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 98.0, 46.0, "LEVEL %02d" % session.level.level_id, 20, text_col, 3.0)
	var timer_col := danger_col if session.timer_remaining <= 5.0 else text_col
	DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 640.0, 46.0, GameConstants.format_time(session.timer_remaining), 24, timer_col, 2.5)

	# Brief minimalist title subtitle matching APPROVED_VISUAL_REFERENCE.png
	if _banner_alpha > 0.02:
		var bc := Color(text_col.r, text_col.g, text_col.b, _banner_alpha * 0.85)
		var lc := Color(text_col.r, text_col.g, text_col.b, _banner_alpha * 0.32)
		DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 640.0, 108.0, "DON'T TRUST THE DOOR", 18, bc, 5.5)
		draw_line(Vector2(350, 102), Vector2(422, 102), lc, 1.2)
		draw_line(Vector2(858, 102), Vector2(930, 102), lc, 1.2)

	# Scroll direction cue on wide levels when EXIT is offscreen right
	if session.level.exit_pos.x - _cam_x > 1250.0:
		DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 1185.0, 320.0, "EXIT →", 14, Color(str(_chapter.get("exit_fill", "#B9F23C"))), 2.5)

	# Translucent frosted circular touch controls (bottom-left & bottom-right)
	var opac := float(GameApp.settings.get("control_opacity", 0.85))
	var sc := float(GameApp.settings.get("control_scale", 1.0))
	var rad := _btn_radius * sc
	DrawHelpers.draw_touch_circle(self, _btn_left, rad, "left", input_router.move_left_touch, opac, is_dark)
	DrawHelpers.draw_touch_circle(self, _btn_right, rad, "right", input_router.move_right_touch, opac, is_dark)
	DrawHelpers.draw_touch_circle(self, _btn_jump, rad, "jump", input_router.jump_touch, opac, is_dark)
	if session.ability.ability_id != "none":
		var ab_accent := GameApp.characters.get_selected().accent_color
		var ab_opac := opac if session.ability.can_trigger_ability() else opac * 0.35
		DrawHelpers.draw_touch_circle(self, _btn_ability, rad * 0.84, "ability", input_router.ability_touch, ab_opac, is_dark, ab_accent)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_trap(rt: TrapRuntime, floor_top: Color, floor_face: Color, signal_col: Color, danger_col: Color, show_hints: bool) -> void:
	if show_hints and rt.def.trigger == "on_proximity" and rt.def.trigger_rect.size.x > 0.0:
		draw_rect(rt.def.trigger_rect, Color(signal_col.r, signal_col.g, signal_col.b, 0.14))
		draw_rect(rt.def.trigger_rect, Color(signal_col.r, signal_col.g, signal_col.b, 0.55), false, 1.5)

	if not rt.visible_now:
		if rt.def.type == "vanishing_platform":
			draw_rect(rt.base_rect, Color(floor_top.r, floor_top.g, floor_top.b, 0.25), false, 2.0)
		return

	match rt.def.type:
		"switch_plate":
			var ph := 4.0 if rt.switch_pressed else 7.0
			var col := Color("#6EBA3C") if rt.switch_pressed else signal_col
			draw_rect(Rect2(rt.rect.position.x, rt.rect.end.y - ph, rt.rect.size.x, ph), col)
		"rising_wall", "exit_gate", "crusher":
			var top_c := danger_col if (rt.def.lethal and rt.state == GameConstants.TrapState.ACTIVE) else floor_top
			var face_c := floor_face.darkened(0.08)
			DrawHelpers.draw_bevel_block(self, rt.rect, top_c, face_c, true)
			if rt.state == GameConstants.TrapState.TELEGRAPH:
				draw_rect(Rect2(rt.rect.position.x, rt.rect.position.y, rt.rect.size.x, 4.0), signal_col)
		"falling_block":
			DrawHelpers.draw_suspended_platform(self, rt.rect, danger_col if rt.state == GameConstants.TrapState.TELEGRAPH else floor_top, floor_face, 0.0)
		"collapsing_floor":
			DrawHelpers.draw_bevel_block(self, rt.rect, floor_top, floor_face, false)
			# Subtle learnable seam crack clue!
			var cx := rt.rect.position.x + rt.rect.size.x * 0.5
			draw_line(Vector2(cx - 4, rt.rect.position.y), Vector2(cx + 3, rt.rect.position.y + 10), Color(0, 0, 0, 0.34), 1.5)
			draw_line(Vector2(cx + 3, rt.rect.position.y + 10), Vector2(cx - 2, rt.rect.position.y + 20), Color(0, 0, 0, 0.26), 1.5)
		"vanishing_platform", "moving_platform":
			DrawHelpers.draw_bevel_block(self, rt.rect, floor_top.lightened(0.08), floor_face, true)
			draw_rect(Rect2(rt.rect.position.x + 8, rt.rect.position.y + 4, rt.rect.size.x - 16, 3.0), Color(str(_chapter.get("accent", "#2FA69B"))))
		"conveyor":
			DrawHelpers.draw_bevel_block(self, rt.rect, floor_top.darkened(0.1), floor_face, false)
			var chev_count := maxi(2, int(rt.rect.size.x / 36.0))
			var dir := float(rt.def.direction)
			var scroll := fmod(_t * rt.def.speed * 0.45 * dir, 36.0)
			for i in chev_count:
				var ax := rt.rect.position.x + fposmod(float(i) * 36.0 + scroll, rt.rect.size.x - 8.0) + 4.0
				var ay := rt.rect.position.y + 10.0
				draw_line(Vector2(ax - 5.0 * dir, ay - 4.0), Vector2(ax + 4.0 * dir, ay), signal_col, 2.0)
				draw_line(Vector2(ax + 4.0 * dir, ay), Vector2(ax - 5.0 * dir, ay + 4.0), signal_col, 2.0)
		"spikes":
			draw_rect(Rect2(rt.rect.position.x, rt.rect.end.y - 5.0, rt.rect.size.x, 5.0), floor_face.darkened(0.2))
			var count := maxi(1, int(rt.rect.size.x / 18.0))
			var sw := rt.rect.size.x / float(count)
			var h_ext := rt.rect.size.y if rt.state == GameConstants.TrapState.ACTIVE else (8.0 if rt.state == GameConstants.TrapState.TELEGRAPH else 2.0)
			var sc := danger_col if rt.state == GameConstants.TrapState.ACTIVE else signal_col
			for i in count:
				var bx := rt.rect.position.x + float(i) * sw
				var tri := PackedVector2Array([
					Vector2(bx + 2.0, rt.rect.end.y - 4.0),
					Vector2(bx + sw * 0.5, rt.rect.end.y - 4.0 - h_ext),
					Vector2(bx + sw - 2.0, rt.rect.end.y - 4.0)
				])
				draw_polygon(tri, PackedColorArray([sc, sc, sc]))
		"projectile":
			# Emitter box
			draw_rect(rt.base_rect, floor_face.darkened(0.2))
			if rt.state == GameConstants.TrapState.TELEGRAPH:
				var ey := rt.base_rect.get_center().y
				var lx_end := rt.base_rect.position.x + 560.0 * float(rt.def.direction)
				draw_dashed_line(Vector2(rt.base_rect.get_center().x, ey), Vector2(lx_end, ey), signal_col, 1.5, 8.0)
			if rt.lethal_now:
				draw_rect(rt.rect, danger_col)
		"laser_beam":
			if rt.state == GameConstants.TrapState.TELEGRAPH:
				draw_dashed_line(Vector2(rt.rect.position.x, rt.rect.get_center().y), Vector2(rt.rect.end.x, rt.rect.get_center().y), signal_col, 2.0, 10.0)
			elif rt.state == GameConstants.TrapState.ACTIVE:
				draw_rect(rt.rect.grow(3.0), Color(danger_col.r, danger_col.g, danger_col.b, 0.28))
				draw_rect(rt.rect, danger_col)
				draw_rect(Rect2(rt.rect.position.x, rt.rect.get_center().y - 1.5, rt.rect.size.x, 3.0), Color.WHITE)
		"pendulum":
			var pivot := rt.base_rect.position
			var bob := rt.rect.get_center()
			draw_circle(pivot, 5.0, floor_face.darkened(0.25))
			draw_line(pivot, bob, floor_face, 2.5)
			draw_rect(rt.rect, danger_col)
			draw_rect(rt.rect.grow(-7.0), Color("#FAF9F6").lerp(danger_col, 0.5))
		"rolling_block":
			draw_rect(rt.rect, floor_face.darkened(0.15))
			draw_rect(rt.rect.grow(-5.0), danger_col)
		"rotating_gate":
			var c := rt.rect.get_center()
			var half := Vector2(cos(rt._gate_angle), sin(rt._gate_angle)) * (rt.rect.size.y * 0.5)
			draw_line(c - half, c + half, danger_col if rt.lethal_now else floor_face, 14.0)
		"wind_zone":
			if rt.state == GameConstants.TrapState.ACTIVE:
				var d := float(rt.def.direction)
				var wcol := Color(str(_chapter.get("accent", "#2FA69B")))
				wcol.a = 0.45
				for i in 6:
					var wy := rt.rect.position.y + 20.0 + float(i) * (rt.rect.size.y - 40.0) / 5.0
					var wx := rt.rect.position.x + fposmod(_t * 190.0 * d + float(i) * 55.0, rt.rect.size.x)
					draw_line(Vector2(wx - 24.0 * d, wy), Vector2(wx + 24.0 * d, wy), wcol, 2.0)
		"decoy_door":
			var lbl := rt.def.label_text if not rt.def.label_text.is_empty() else "EX!T"
			DrawHelpers.draw_exit_door(self, ThemeDB.fallback_font, Vector2(rt.rect.get_center().x, rt.rect.end.y), _chapter, true, _t, lbl, true)
			if rt.state == GameConstants.TrapState.ACTIVE:
				DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, rt.rect.get_center().x, rt.rect.position.y - 38.0, "FAKE!", 13, danger_col, 2.0)
