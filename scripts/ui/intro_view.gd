class_name IntroView
extends Control

## Animated 3.2s intro: silhouette runs toward the green EXIT door -> sudden wall rises ->
## crisp logo reveal "DON'T TRUST THE DOOR". Skippable on tap/key; reduced motion aware.

signal intro_finished()

var _t: float = 0.0
const DURATION := 3.2
var _done: bool = false
var _shake: float = 0.0
var _slammed: bool = false

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	if bool(GameApp.settings.get("skip_intro", false)):
		_finish_later()
		return
	if bool(GameApp.settings.get("reduced_motion", false)):
		_t = 1.8

func _finish_later() -> void:
	if _done:
		return
	_done = true
	call_deferred("emit_signal", "intro_finished")

func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t >= 1.28 and not _slammed:
		_slammed = true
		_shake = 0.0 if bool(GameApp.settings.get("reduced_motion", false)) else 1.0
		GameApp.play_sfx("slam")
	_shake = maxf(0.0, _shake - delta * 3.8)
	queue_redraw()
	if _t >= DURATION:
		_done = true
		intro_finished.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_skip()
	elif event is InputEventScreenTouch and event.pressed:
		_skip()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed:
		_skip()

func _skip() -> void:
	if _done:
		return
	_done = true
	GameApp.play_sfx("ui_click")
	intro_finished.emit()

func _draw() -> void:
	var ch := GameApp.levels.get_chapter_for_level(1)
	var sz := size
	var s := minf(sz.x / 1280.0, sz.y / 720.0)
	var ox := (sz.x - 1280.0 * s) * 0.5
	var oy := (sz.y - 720.0 * s) * 0.5
	var sx := sin(_t * 75.0) * 8.0 * _shake
	var sy := cos(_t * 62.0) * 5.0 * _shake

	DrawHelpers.draw_chapter_background(self, Rect2(Vector2.ZERO, sz), ch, _t)

	draw_set_transform(Vector2(ox + sx, oy + sy), 0.0, Vector2(s, s))

	# Floor slab
	DrawHelpers.draw_bevel_block(self, Rect2(-300, 540, 1880, 320), GameConstants.COL_FLOOR_TOP, GameConstants.COL_FLOOR_FACE, false)

	# Glowing EXIT door
	DrawHelpers.draw_exit_door(self, ThemeDB.fallback_font, Vector2(1010, 540), ch, true, _t, "EXIT", false)

	# Running silhouette approaches, stops short when wall slams up
	var run_p := clampf(_t / 1.25, 0.0, 1.0)
	var px := lerpf(260.0, 770.0, 1.0 - pow(1.0 - run_p, 1.6))
	var vel_x := 260.0 if _t < 1.25 else 0.0
	var ch_def := GameApp.characters.get_selected()
	var skin := GameApp.catalog.get_skin(GameApp.inventory.equipped_skin)
	var accent := Color(str(skin.get("accent_color", ch_def.accent_color.to_html())))
	DrawHelpers.draw_player_silhouette(
		self,
		Vector2(px, 540.0),
		1.0,
		_t * 14.0,
		true,
		Vector2(vel_x, 0.0),
		ch_def.body_color,
		accent,
		ch_def.silhouette,
		1.0,
		false,
		_t
	)

	# Sudden rising wall right before the EXIT!
	if _t >= 1.22:
		var wp := clampf((_t - 1.22) / 0.14, 0.0, 1.0)
		var wh := 130.0 * (1.0 - pow(1.0 - wp, 3.0))
		DrawHelpers.draw_bevel_block(self, Rect2(842.0, 540.0 - wh, 54.0, wh), Color("#AAA8A3"), Color("#82807B"), true)

	# Minimalist logo reveal
	if _t >= 1.55:
		var alpha := clampf((_t - 1.55) / 0.45, 0.0, 1.0)
		var tc := Color(GameConstants.COL_TEXT_DARK.r, GameConstants.COL_TEXT_DARK.g, GameConstants.COL_TEXT_DARK.b, alpha)
		var lc := Color(tc.r, tc.g, tc.b, alpha * 0.4)
		DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 640.0, 235.0, "DON'T TRUST THE DOOR", 36, tc, 7.0)
		draw_line(Vector2(310.0, 223.0), Vector2(400.0, 223.0), lc, 1.5)
		draw_line(Vector2(880.0, 223.0), Vector2(970.0, 223.0), lc, 1.5)
		var sub_c := Color(GameConstants.COL_TEXT_MUTED.r, GameConstants.COL_TEXT_MUTED.g, GameConstants.COL_TEXT_MUTED.b, alpha)
		DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 640.0, 272.0, "TAP TO SKIP", 13, sub_c, 3.0)
	else:
		DrawHelpers.draw_tracked_text(self, ThemeDB.fallback_font, 640.0, 650.0, "TAP ANYWHERE TO SKIP", 12, Color(1, 1, 1, 0.65), 2.5)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
