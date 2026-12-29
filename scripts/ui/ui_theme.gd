class_name UiTheme
extends RefCounted

## Minimalist matte game-native UI style builders (warm off-white & charcoal).

static func make_panel(bg: Color, border: Color = Color(0, 0, 0, 0.08), radius: int = 12, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.06)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func style_button(btn: Button, bg: Color, fg: Color, border: Color = Color(0, 0, 0, 0.12), radius: int = 10, font_size: int = 16) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.42))
	var normal := make_panel(bg, border, radius, 1)
	normal.shadow_size = 4
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.06) if bg.get_luminance() < 0.5 else bg.darkened(0.04)
	var pressed := normal.duplicate()
	pressed.bg_color = bg.darkened(0.10)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(bg.r, bg.g, bg.b, 0.45)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func make_label(text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", color)
	lb.horizontal_alignment = align
	return lb
