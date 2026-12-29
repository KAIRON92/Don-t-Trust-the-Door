class_name InputRouter
extends RefCounted

## Combines keyboard + simultaneous multi-touch inputs into clean frame commands.

var move_left_touch: bool = false
var move_right_touch: bool = false
var jump_touch: bool = false
var ability_touch: bool = false

var _jump_prev: bool = false
var _ability_prev: bool = false

func get_move_axis(use_keyboard: bool = true) -> float:
	var left := move_left_touch
	var right := move_right_touch
	if use_keyboard:
		left = left or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
		right = right or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	if left and not right:
		return -1.0
	if right and not left:
		return 1.0
	return 0.0

func sample_actions(use_keyboard: bool = true) -> Dictionary:
	var jump_held := jump_touch
	var ability_held := ability_touch
	if use_keyboard:
		jump_held = jump_held or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
		ability_held = ability_held or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_K)
	var jump_just_pressed := jump_held and not _jump_prev
	var jump_just_released := (not jump_held) and _jump_prev
	var ability_just_pressed := ability_held and not _ability_prev
	_jump_prev = jump_held
	_ability_prev = ability_held
	return {
		"move": get_move_axis(use_keyboard),
		"jump_held": jump_held,
		"jump_pressed": jump_just_pressed,
		"jump_released": jump_just_released,
		"ability_pressed": ability_just_pressed
	}

func clear_touch() -> void:
	move_left_touch = false
	move_right_touch = false
	jump_touch = false
	ability_touch = false
	_jump_prev = false
	_ability_prev = false
