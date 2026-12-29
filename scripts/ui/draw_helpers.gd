class_name DrawHelpers
extends RefCounted

## Crisp minimalist 2.5D procedural drawing utilities matching APPROVED_VISUAL_REFERENCE.png.

static func draw_tracked_text(
	canvas: CanvasItem,
	font: Font,
	center_x: float,
	baseline_y: float,
	text: String,
	font_size: int,
	color: Color,
	tracking: float = 3.0
) -> void:
	if font == null or text.is_empty():
		return
	var total_w := 0.0
	for i in text.length():
		var ch := text.substr(i, 1)
		total_w += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if i < text.length() - 1:
			total_w += tracking
	var x := center_x - total_w * 0.5
	for i in text.length():
		var ch := text.substr(i, 1)
		canvas.draw_string(font, Vector2(x, baseline_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + tracking

static func draw_chapter_background(canvas: CanvasItem, rect: Rect2, chapter: Dictionary, time_s: float) -> void:
	var c_top := Color(str(chapter.get("bg_top", "#F4F2EE")))
	var c_bot := Color(str(chapter.get("bg_bottom", "#E7E4DE")))
	var motif := str(chapter.get("motif", "lab"))
	var is_dark := bool(chapter.get("dark", false))
	var accent := Color(str(chapter.get("accent", "#2FA69B")))

	# Vertical gradient quad
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	])
	var cols := PackedColorArray([c_top, c_top, c_bot, c_bot])
	canvas.draw_polygon(pts, cols)

	# Subtle vignette panels on sides for soft atmospheric depth
	var vig := Color(0, 0, 0, 0.14 if is_dark else 0.045)
	canvas.draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.position.x + 180, rect.position.y), Vector2(rect.position.x + 180, rect.end.y), Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([vig, Color(vig.r, vig.g, vig.b, 0.0), Color(vig.r, vig.g, vig.b, 0.0), vig])
	)
	canvas.draw_polygon(
		PackedVector2Array([Vector2(rect.end.x - 180, rect.position.y), Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.end.x - 180, rect.end.y)]),
		PackedColorArray([Color(vig.r, vig.g, vig.b, 0.0), vig, vig, Color(vig.r, vig.g, vig.b, 0.0)])
	)

	# Subtle restrained architectural motifs per chapter (zero clutter!)
	var sil_col := Color(1, 1, 1, 0.04) if is_dark else Color(0, 0, 0, 0.035)
	match motif:
		"lab":
			# Subtle wall seam lines
			for x in range(160, int(rect.size.x), 320):
				canvas.draw_line(Vector2(rect.position.x + x, rect.position.y), Vector2(rect.position.x + x, rect.end.y), sil_col, 1.0)
		"tunnel":
			for x in range(0, int(rect.size.x), 240):
				canvas.draw_rect(Rect2(rect.position.x + x + 24, rect.position.y + 40, 26, rect.size.y - 40), sil_col)
		"dungeon":
			for x in range(80, int(rect.size.x), 260):
				canvas.draw_rect(Rect2(rect.position.x + x, rect.position.y + 70, 86, rect.size.y), sil_col)
				canvas.draw_rect(Rect2(rect.position.x + x - 8, rect.position.y + 62, 102, 14), sil_col)
		"machine":
			for x in range(120, int(rect.size.x), 220):
				canvas.draw_line(Vector2(rect.position.x + x, rect.position.y), Vector2(rect.position.x + x, rect.end.y), sil_col, 3.0)
				var gy := rect.position.y + 150.0 + sin(time_s * 0.4 + x) * 6.0
				canvas.draw_arc(Vector2(rect.position.x + x, gy), 34.0, 0.0, TAU, 20, sil_col, 2.0)
		"frost":
			for i in 6:
				var cx := rect.position.x + 140.0 + i * 210.0
				var tri := PackedVector2Array([Vector2(cx - 50, rect.position.y), Vector2(cx + 50, rect.position.y), Vector2(cx, rect.position.y + 110 + (i % 2) * 35)])
				canvas.draw_polygon(tri, PackedColorArray([Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)]))
		"neon":
			var n_col := Color(accent.r, accent.g, accent.b, 0.08)
			for y in range(100, int(rect.size.y), 90):
				canvas.draw_line(Vector2(rect.position.x, rect.position.y + y), Vector2(rect.end.x, rect.position.y + y), n_col, 1.0)
			for x in range(160, int(rect.size.x), 280):
				canvas.draw_rect(Rect2(rect.position.x + x, rect.position.y + 90, 2, 120), Color(accent.r, accent.g, accent.b, 0.18))
		"ruins":
			for x in range(90, int(rect.size.x), 250):
				var ph := 150.0 + float((x * 13) % 140)
				canvas.draw_rect(Rect2(rect.position.x + x, rect.end.y - 180 - ph, 46, ph), sil_col)
		"vault":
			for x in range(160, int(rect.size.x), 300):
				canvas.draw_rect(Rect2(rect.position.x + x - 50, rect.position.y + 90, 100, 140), Color(0, 0, 0, 0.0), false, 1.0)
				canvas.draw_line(Vector2(rect.position.x + x, rect.position.y), Vector2(rect.position.x + x, rect.position.y + 110), sil_col, 2.0)
				canvas.draw_circle(Vector2(rect.position.x + x, rect.position.y + 112), 4.0, Color(accent.r, accent.g, accent.b, 0.25))
		"blackout":
			pass
		"void":
			var f_col := Color(1, 1, 1, 0.05)
			canvas.draw_rect(Rect2(rect.position.x + 120, rect.position.y + 70, rect.size.x - 240, rect.size.y - 260), f_col, false, 1.5)
			canvas.draw_rect(Rect2(rect.position.x + 210, rect.position.y + 110, rect.size.x - 420, rect.size.y - 340), f_col, false, 1.0)

static func draw_bevel_block(canvas: CanvasItem, r: Rect2, top_col: Color, face_col: Color, draw_shadow: bool = true) -> void:
	if r.size.x <= 0.5 or r.size.y <= 0.5:
		return
	if draw_shadow:
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 2.0, r.size.x - 4.0, 10.0), Color(0, 0, 0, 0.08))
		canvas.draw_rect(Rect2(r.position.x + 6.0, r.position.y + 6.0, r.size.x, r.size.y), Color(0, 0, 0, 0.05))
	canvas.draw_rect(r, face_col)
	var bevel_h := minf(6.0, r.size.y * 0.28)
	canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, bevel_h), top_col)
	canvas.draw_rect(Rect2(r.position.x, r.position.y, 2.0, r.size.y), top_col.lightened(0.06))
	canvas.draw_rect(Rect2(r.end.x - 2.0, r.position.y, 2.0, r.size.y), face_col.darkened(0.14))

static func draw_suspended_platform(canvas: CanvasItem, r: Rect2, top_col: Color, face_col: Color, ceiling_y: float = 0.0) -> void:
	# Thin vertical cables with square mounting brackets matching APPROVED_VISUAL_REFERENCE.png
	var cable_col := face_col.darkened(0.18)
	var lx := r.position.x + minf(26.0, r.size.x * 0.16)
	var rx := r.end.x - minf(26.0, r.size.x * 0.16)
	canvas.draw_line(Vector2(lx, ceiling_y), Vector2(lx, r.position.y), cable_col, 2.0)
	canvas.draw_line(Vector2(rx, ceiling_y), Vector2(rx, r.position.y), cable_col, 2.0)
	canvas.draw_rect(Rect2(lx - 4.0, r.position.y - 6.0, 8.0, 6.0), cable_col)
	canvas.draw_rect(Rect2(rx - 4.0, r.position.y - 6.0, 8.0, 6.0), cable_col)
	# Soft shadow underneath
	canvas.draw_rect(Rect2(r.position.x + 6.0, r.end.y, r.size.x - 12.0, 12.0), Color(0, 0, 0, 0.07))
	draw_bevel_block(canvas, r, top_col, face_col, false)

static func draw_exit_door(
	canvas: CanvasItem,
	font: Font,
	bottom_center: Vector2,
	chapter: Dictionary,
	unlocked: bool,
	time_s: float,
	label_text: String = "EXIT",
	is_decoy: bool = false
) -> void:
	var w := GameConstants.EXIT_WIDTH
	var h := GameConstants.EXIT_HEIGHT
	var r := Rect2(bottom_center.x - w * 0.5, bottom_center.y - h, w, h)
	var fill_col := Color(str(chapter.get("exit_fill", "#B9F23C")))
	var frame_col := Color(str(chapter.get("exit_frame", "#4E8E1E")))
	var text_col := Color(str(chapter.get("text", "#262629")))
	if is_decoy:
		var pulse := 0.5 + 0.5 * sin(time_s * 9.0)
		fill_col = Color("#D8724A").lerp(Color("#A8483E"), pulse)
		frame_col = Color("#6A2E28")
	elif not unlocked:
		fill_col = fill_col.darkened(0.42)
		frame_col = frame_col.darkened(0.3)

	# Radiant floor glow pool (only on genuine unlocked EXIT)
	if not is_decoy and unlocked:
		var g_alpha := 0.22 + 0.08 * sin(time_s * 2.8)
		canvas.draw_rect(Rect2(r.position.x - 26.0, r.end.y - 6.0, w + 52.0, 16.0), Color(fill_col.r, fill_col.g, fill_col.b, g_alpha))
		canvas.draw_rect(Rect2(r.position.x - 10.0, r.position.y - 10.0, w + 20.0, h + 14.0), Color(fill_col.r, fill_col.g, fill_col.b, 0.14))

	# Outer beveled frame + bright core
	canvas.draw_rect(r, frame_col)
	var inner := Rect2(r.position.x + 5.0, r.position.y + 5.0, w - 10.0, h - 5.0)
	canvas.draw_rect(inner, fill_col)
	# Subtle crisp light gradient strip inside door
	canvas.draw_rect(Rect2(inner.position.x + 4.0, inner.position.y + 2.0, inner.size.x * 0.35, inner.size.y - 2.0), Color(1, 1, 1, 0.22 if not is_decoy else 0.08))

	# Lock bar cue when locked
	if not unlocked and not is_decoy:
		canvas.draw_rect(Rect2(r.position.x - 2.0, r.position.y + h * 0.45, w + 4.0, 8.0), Color("#D86F45"))

	# Subtle decoy diagonal crack clue (learnable!)
	if is_decoy:
		canvas.draw_line(inner.position + Vector2(6, 14), inner.end - Vector2(6, 18), Color(0, 0, 0, 0.32), 2.0)
		canvas.draw_line(Vector2(inner.end.x - 8, inner.position.y + 20), Vector2(inner.position.x + 8, inner.end.y - 10), Color(0, 0, 0, 0.22), 1.5)

	# ALWAYS LEGIBLE EXIT label + small downward triangle icon immediately above door (color-blind friendly!)
	var sign_y := r.position.y - 18.0
	draw_tracked_text(canvas, font, bottom_center.x, sign_y, label_text, 16, text_col, 3.5)
	if not is_decoy:
		var tri := PackedVector2Array([
			Vector2(bottom_center.x - 5.0, r.position.y - 12.0),
			Vector2(bottom_center.x + 5.0, r.position.y - 12.0),
			Vector2(bottom_center.x, r.position.y - 6.0)
		])
		canvas.draw_polygon(tri, PackedColorArray([fill_col, fill_col, fill_col]))

static func draw_player_silhouette(
	canvas: CanvasItem,
	pos_bottom_center: Vector2,
	facing: float,
	anim_phase: float,
	on_ground: bool,
	vel: Vector2,
	body_col: Color,
	accent_col: Color,
	silhouette: String = "square",
	scale_f: float = 1.0,
	shield_active: bool = false,
	time_s: float = 0.0,
	scarf_pts: Array = []
) -> void:
	var f := 1.0 if facing >= 0.0 else -1.0
	var s := scale_f

	# Subtle ground contact shadow
	if on_ground:
		canvas.draw_rect(Rect2(pos_bottom_center.x - 12.0 * s, pos_bottom_center.y - 1.5 * s, 24.0 * s, 4.0 * s), Color(0, 0, 0, 0.14))

	# Flowing scarf ribbon drawn behind torso
	if scarf_pts.size() >= 2:
		for i in range(scarf_pts.size() - 1):
			var p0: Vector2 = scarf_pts[i]
			var p1: Vector2 = scarf_pts[i + 1]
			var w_seg := lerpf(5.5 * s, 1.8 * s, float(i) / float(scarf_pts.size() - 1))
			canvas.draw_line(p0, p1, accent_col, w_seg)
	else:
		# Fallback crisp swept scarf (e.g. menu/showroom previews)
		var neck := Vector2(pos_bottom_center.x - f * 4.0 * s, pos_bottom_center.y - 36.0 * s)
		var flutter := sin(time_s * 7.0) * 3.5 * s
		var sc := PackedVector2Array([
			neck,
			neck + Vector2(-f * 16.0 * s, -2.0 * s + flutter * 0.5),
			neck + Vector2(-f * 30.0 * s, 2.0 * s + flutter),
			neck + Vector2(-f * 16.0 * s, 6.0 * s + flutter * 0.4),
			neck + Vector2(0.0, 4.5 * s)
		])
		canvas.draw_polygon(sc, PackedColorArray([accent_col, accent_col, accent_col, accent_col, accent_col]))

	# Squash / stretch subtly on jump & fall
	var squash_x := 1.0
	var squash_y := 1.0
	if not on_ground:
		if vel.y < -60.0:
			squash_x = 0.90; squash_y = 1.10
		elif vel.y > 120.0:
			squash_x = 0.93; squash_y = 1.07

	var w_mult := 1.25 if silhouette == "broad" else (0.85 if silhouette == "tall" else 1.0)
	var h_mult := 1.12 if silhouette == "tall" else (0.94 if silhouette == "broad" else 1.0)

	# Stride angles
	var is_moving := absf(vel.x) > 15.0
	var stride := sin(anim_phase) * 9.0 * s if (on_ground and is_moving) else (6.0 * s if not on_ground else 3.5 * s)
	var hip := Vector2(pos_bottom_center.x, pos_bottom_center.y - 21.0 * s * squash_y)
	var foot_l := Vector2(pos_bottom_center.x - stride, pos_bottom_center.y - (3.0 * s if not on_ground and vel.y < 0.0 else 0.0))
	var foot_r := Vector2(pos_bottom_center.x + stride, pos_bottom_center.y)
	canvas.draw_line(hip + Vector2(-3.0 * s, 0), foot_l, body_col, 5.2 * s * w_mult)
	canvas.draw_line(hip + Vector2(3.0 * s, 0), foot_r, body_col, 5.2 * s * w_mult)

	# Torso (clean slightly tapered trapezoid silhouette matching reference)
	var lean := f * (2.5 * s if is_moving else 0.8 * s)
	var shoulder_y := pos_bottom_center.y - 38.0 * s * h_mult * squash_y
	var torso := PackedVector2Array([
		Vector2(pos_bottom_center.x - 6.5 * s * w_mult * squash_x + lean, shoulder_y),
		Vector2(pos_bottom_center.x + 6.5 * s * w_mult * squash_x + lean, shoulder_y),
		Vector2(pos_bottom_center.x + 8.0 * s * w_mult * squash_x, hip.y + 3.0 * s),
		Vector2(pos_bottom_center.x - 8.0 * s * w_mult * squash_x, hip.y + 3.0 * s)
	])
	canvas.draw_polygon(torso, PackedColorArray([body_col, body_col, body_col, body_col]))

	# Head (distinct geometric shape per character!)
	var head_c := Vector2(pos_bottom_center.x + lean * 1.1, shoulder_y - 10.5 * s * squash_y)
	match silhouette:
		"diamond":
			var d := 10.0 * s
			canvas.draw_polygon(
				PackedVector2Array([head_c + Vector2(0, -d), head_c + Vector2(d, 0), head_c + Vector2(0, d), head_c + Vector2(-d, 0)]),
				PackedColorArray([body_col, body_col, body_col, body_col])
			)
		"circle":
			canvas.draw_circle(head_c, 8.8 * s, body_col)
		"wedge":
			var ws := 9.0 * s
			canvas.draw_polygon(
				PackedVector2Array([head_c + Vector2(-ws, -ws * 0.8), head_c + Vector2(ws * 1.15, 0), head_c + Vector2(-ws, ws * 0.85)]),
				PackedColorArray([body_col, body_col, body_col])
			)
		_:
			var hs := 15.0 * s * (1.1 if silhouette == "broad" else 1.0)
			canvas.draw_rect(Rect2(head_c.x - hs * 0.5, head_c.y - hs * 0.5, hs, hs), body_col)

	# Small collar accent band
	canvas.draw_rect(Rect2(pos_bottom_center.x - 6.5 * s * w_mult + lean, shoulder_y - 1.5 * s, 13.0 * s * w_mult, 4.0 * s), accent_col)

	# Shield bubble cue when Guard Shell active
	if shield_active:
		var pulse := 0.55 + 0.25 * sin(time_s * 6.0)
		canvas.draw_arc(pos_bottom_center + Vector2(0, -28.0 * s), 34.0 * s, 0.0, TAU, 32, Color(accent_col.r, accent_col.g, accent_col.b, pulse), 2.5)

static func draw_touch_circle(canvas: CanvasItem, center: Vector2, radius: float, icon: String, pressed: bool, opacity: float, is_dark: bool, accent: Color = Color.WHITE) -> void:
	var fill_a := (0.28 if pressed else 0.14) * opacity
	var stroke_a := (0.95 if pressed else 0.65) * opacity
	var base := Color(1, 1, 1, fill_a) if not is_dark else Color(1, 1, 1, fill_a * 0.8)
	var border := Color(1, 1, 1, stroke_a) if icon != "ability" else Color(accent.r, accent.g, accent.b, stroke_a)
	canvas.draw_circle(center, radius, base)
	canvas.draw_arc(center, radius, 0.0, TAU, 36, border, 2.0)
	var r := radius * 0.30
	match icon:
		"left":
			canvas.draw_line(center + Vector2(r * 0.5, -r), center + Vector2(-r * 0.6, 0), border, 2.4)
			canvas.draw_line(center + Vector2(-r * 0.6, 0), center + Vector2(r * 0.5, r), border, 2.4)
		"right":
			canvas.draw_line(center + Vector2(-r * 0.5, -r), center + Vector2(r * 0.6, 0), border, 2.4)
			canvas.draw_line(center + Vector2(r * 0.6, 0), center + Vector2(-r * 0.5, r), border, 2.4)
		"jump":
			canvas.draw_line(center + Vector2(-r, r * 0.45), center + Vector2(0, -r * 0.6), border, 2.4)
			canvas.draw_line(center + Vector2(0, -r * 0.6), center + Vector2(r, r * 0.45), border, 2.4)
		"ability":
			var pts := PackedVector2Array([
				center + Vector2(0, -r),
				center + Vector2(r * 0.8, 0),
				center + Vector2(0, r),
				center + Vector2(-r * 0.8, 0)
			])
			canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), border, 2.4)
