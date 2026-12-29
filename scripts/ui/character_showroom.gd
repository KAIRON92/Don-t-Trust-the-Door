class_name CharacterShowroom
extends Control

## Character showroom: animated idle preview, original silhouettes, stats, cooldown,
## unlock route (coins / rewarded ad quota / mock Play purchase), equip confirmation.

signal back_pressed()

var _t: float = 0.0
var _preview_id: String = "runner"
var _name_lbl: Label
var _status_lbl: Label
var _ability_lbl: Label
var _desc_lbl: Label
var _stats_lbl: Label
var _coins_lbl: Label
var _action_row: HBoxContainer
var _roster_row: HBoxContainer
var _feedback_lbl: Label

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_preview_id = GameApp.characters.selected_id
	_build_ui()
	refresh()

func _build_ui() -> void:
	# Header
	var top := HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 36
	top.offset_right = -36
	top.offset_top = 24
	top.offset_bottom = 66
	add_child(top)

	var back := Button.new()
	back.text = "←  BACK"
	UiTheme.style_button(back, Color(1, 1, 1, 0.8), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 8, 13)
	back.pressed.connect(func(): GameApp.play_sfx("ui_click"); back_pressed.emit())
	top.add_child(back)

	var title := UiTheme.make_label("CHARACTER SHOWROOM", 20, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	_coins_lbl = UiTheme.make_label("COINS  0", 16, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_RIGHT)
	_coins_lbl.custom_minimum_size = Vector2(150, 0)
	top.add_child(_coins_lbl)

	# Right info card
	var card := PanelContainer.new()
	card.set_anchors_preset(PRESET_CENTER_RIGHT)
	card.offset_left = -520
	card.offset_right = -56
	card.offset_top = -190
	card.offset_bottom = 140
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#FAF9F6"), Color(0, 0, 0, 0.1), 14, 1))
	add_child(card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)

	_name_lbl = UiTheme.make_label("RUNNER", 28, GameConstants.COL_TEXT_DARK)
	vb.add_child(_name_lbl)
	_status_lbl = UiTheme.make_label("EQUIPPED", 13, Color("#4E8E1E"))
	vb.add_child(_status_lbl)
	_ability_lbl = UiTheme.make_label("Ability", 16, GameConstants.COL_TEXT_DARK)
	vb.add_child(_ability_lbl)
	_desc_lbl = UiTheme.make_label("", 14, GameConstants.COL_TEXT_MUTED)
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_desc_lbl)
	_stats_lbl = UiTheme.make_label("", 14, GameConstants.COL_TEXT_DARK)
	vb.add_child(_stats_lbl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override("separation", 10)
	vb.add_child(_action_row)

	_feedback_lbl = UiTheme.make_label("", 13, GameConstants.COL_AMBER)
	vb.add_child(_feedback_lbl)

	# Roster strip bottom
	_roster_row = HBoxContainer.new()
	_roster_row.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_roster_row.offset_left = -540
	_roster_row.offset_right = 540
	_roster_row.offset_top = -104
	_roster_row.offset_bottom = -34
	_roster_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_roster_row.add_theme_constant_override("separation", 12)
	add_child(_roster_row)

func refresh() -> void:
	_coins_lbl.text = "COINS  %d" % GameApp.inventory.coins
	var ch := GameApp.characters.get_character(_preview_id)
	var unlocked := GameApp.characters.is_unlocked(ch.id)
	var equipped := GameApp.characters.selected_id == ch.id

	_name_lbl.text = ch.display_name.to_upper()
	if equipped:
		_status_lbl.text = "●  EQUIPPED"
		_status_lbl.add_theme_color_override("font_color", Color("#4E8E1E"))
	elif unlocked:
		_status_lbl.text = "UNLOCKED"
		_status_lbl.add_theme_color_override("font_color", GameConstants.COL_TEXT_DARK)
	else:
		_status_lbl.text = "LOCKED  ·  PREVIEW MODE (NOT REQUIRED TO BEAT ANY LEVEL)"
		_status_lbl.add_theme_color_override("font_color", GameConstants.COL_AMBER)

	var cd_text := "No cooldown" if ch.cooldown <= 0.0 else "Cooldown: %.1fs  ·  Charges: %d" % [ch.cooldown, ch.charge_limit]
	_ability_lbl.text = "%s  (%s)" % [ch.ability_name, cd_text]
	_desc_lbl.text = ch.ability_desc
	_stats_lbl.text = "SPEED  %s     JUMP  %s     UTILITY  %s" % [
		_bars(ch.stat_speed), _bars(ch.stat_jump), _bars(ch.stat_utility)
	]

	for c in _action_row.get_children():
		c.queue_free()
	if unlocked:
		var eq := Button.new()
		eq.text = "EQUIPPED" if equipped else "EQUIP  %s" % ch.display_name.to_upper()
		eq.disabled = equipped
		UiTheme.style_button(eq, GameConstants.COL_PLAYER, Color("#F4F2EE"), Color("#4E8E1E"), 8, 14)
		eq.pressed.connect(func():
			GameApp.characters.equip(ch.id)
			GameApp.save_user_data()
			GameApp.play_sfx("ui_click")
			_feedback_lbl.text = "%s equipped." % ch.display_name
			refresh()
		)
		_action_row.add_child(eq)
	else:
		if ch.unlock_coin_cost > 0:
			var buy_c := Button.new()
			buy_c.text = "UNLOCK  %d COINS" % ch.unlock_coin_cost
			buy_c.disabled = GameApp.inventory.coins < ch.unlock_coin_cost
			UiTheme.style_button(buy_c, GameConstants.COL_PLAYER, Color("#F4F2EE"), Color.TRANSPARENT, 8, 13)
			buy_c.pressed.connect(func():
				if GameApp.economy.buy_character_with_coins(ch.id):
					GameApp.save_user_data()
					GameApp.play_sfx("exit")
					_feedback_lbl.text = "%s unlocked & equipped!" % ch.display_name
				else:
					_feedback_lbl.text = "Need more coins."
				refresh()
			)
			_action_row.add_child(buy_c)
		if ch.unlock_ad_quota > 0:
			var prog := GameApp.characters.get_ad_progress(ch.id)
			var ad_b := Button.new()
			ad_b.text = "TEST AD (%d/%d)" % [prog, ch.unlock_ad_quota]
			UiTheme.style_button(ad_b, Color("#EFECE6"), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 8, 13)
			ad_b.pressed.connect(func():
				GameApp.ads.simulated_outcome = MockAds.SimulatedOutcome.EARNED
				GameApp.ads.show_rewarded("char_unlock", "char_ad:%s" % ch.id)
				GameApp.save_user_data()
				_feedback_lbl.text = "Mock reward recorded (dev test mode)."
				refresh()
			)
			_action_row.add_child(ad_b)
		if not ch.play_product_id.is_empty():
			var price := GameApp.billing.get_localized_price(ch.play_product_id)
			var p_b := Button.new()
			p_b.text = price
			UiTheme.style_button(p_b, Color("#E9F2E1"), Color("#3C6D18"), Color(0.3, 0.55, 0.12, 0.25), 8, 13)
			p_b.pressed.connect(func():
				_feedback_lbl.text = "Real-money Play Billing disabled until owner approval & server verification."
			)
			_action_row.add_child(p_b)

	for c in _roster_row.get_children():
		c.queue_free()
	for entry in GameApp.characters.catalog:
		var sel := (entry.id == _preview_id)
		var is_u := GameApp.characters.is_unlocked(entry.id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(148, 52)
		var tag := "★ " if GameApp.characters.selected_id == entry.id else ("" if is_u else "🔒 ")
		b.text = "%s%s" % [tag, entry.display_name.to_upper()]
		var bg := GameConstants.COL_PLAYER if sel else Color(1, 1, 1, 0.85)
		var fg := Color("#F4F2EE") if sel else GameConstants.COL_TEXT_DARK
		UiTheme.style_button(b, bg, fg, entry.accent_color if sel else Color(0, 0, 0, 0.12), 10, 13)
		b.pressed.connect(func():
			_preview_id = entry.id
			_feedback_lbl.text = ""
			GameApp.play_sfx("ui_click")
			refresh()
		)
		_roster_row.add_child(b)
	queue_redraw()

func _bars(n: int) -> String:
	var s := ""
	for i in 5:
		s += "■" if i < n else "□"
	return s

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
	var ch_theme := GameApp.levels.get_chapter_for_level(1)
	DrawHelpers.draw_chapter_background(self, Rect2(Vector2.ZERO, sz), ch_theme, _t)

	draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))
	# Clean pedestal stage on left
	DrawHelpers.draw_bevel_block(self, Rect2(140, 492, 420, 26), Color("#9A9894"), Color("#85837F"), true)
	var cdef := GameApp.characters.get_character(_preview_id)
	DrawHelpers.draw_player_silhouette(
		self,
		Vector2(350, 492),
		1.0 if sin(_t * 0.7) >= -0.2 else -1.0,
		_t * 7.5,
		true,
		Vector2(sin(_t * 0.7) * 50.0, 0.0),
		cdef.body_color,
		cdef.accent_color,
		cdef.silhouette,
		2.65,
		cdef.ability_id == "shield",
		_t
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
