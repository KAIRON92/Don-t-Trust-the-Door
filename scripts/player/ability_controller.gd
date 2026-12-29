class_name AbilityController
extends RefCounted

## Explicit state machine & cooldown tracker for optional character abilities & inventory items.

var ability_id: String = "none"
var max_charges: int = 0
var charges: int = 0
var cooldown_sec: float = 0.0
var cooldown_remaining: float = 0.0

# Active power states
var dash_timer: float = 0.0
var dash_dir: float = 1.0
var shield_active: bool = false
var slow_time_remaining: float = 0.0
var hint_remaining: float = 0.0
var air_jump_available: bool = false
var assisted_this_run: bool = false

func configure(char_def: CharacterDefinition) -> void:
	ability_id = char_def.ability_id
	max_charges = char_def.charge_limit
	cooldown_sec = char_def.cooldown
	reset()

func reset() -> void:
	charges = max_charges
	cooldown_remaining = 0.0
	dash_timer = 0.0
	shield_active = false
	slow_time_remaining = 0.0
	hint_remaining = 0.0
	air_jump_available = (ability_id == "double_jump")
	assisted_this_run = false

func on_grounded() -> void:
	if ability_id == "double_jump":
		air_jump_available = true

func tick(dt: float) -> void:
	if cooldown_remaining > 0.0:
		cooldown_remaining = maxf(0.0, cooldown_remaining - dt)
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - dt)
	if slow_time_remaining > 0.0:
		slow_time_remaining = maxf(0.0, slow_time_remaining - dt)
	if hint_remaining > 0.0:
		hint_remaining = maxf(0.0, hint_remaining - dt)

func can_trigger_ability() -> bool:
	if ability_id == "none":
		return false
	if cooldown_remaining > 0.0:
		return false
	if max_charges > 0 and charges <= 0:
		return false
	if ability_id == "double_jump" and not air_jump_available:
		return false
	return true

func trigger_ability(facing: float) -> String:
	if not can_trigger_ability():
		return ""
	if max_charges > 0:
		charges = maxi(0, charges - 1)
	cooldown_remaining = cooldown_sec
	assisted_this_run = true
	match ability_id:
		"dash":
			dash_timer = 0.16
			dash_dir = 1.0 if facing >= 0.0 else -1.0
		"shield":
			shield_active = true
		"slow_time":
			slow_time_remaining = 3.0
		"hint":
			hint_remaining = 4.5
		"double_jump":
			air_jump_available = false
	return ability_id

func apply_inventory_item(item_id: String) -> bool:
	match item_id:
		"shield":
			if shield_active:
				return false
			shield_active = true
			assisted_this_run = true
			return true
		"slow_time":
			slow_time_remaining = maxf(slow_time_remaining, 3.0)
			assisted_this_run = true
			return true
		"hint":
			hint_remaining = maxf(hint_remaining, 4.5)
			assisted_this_run = true
			return true
	return false

func consume_shield_if_active() -> bool:
	if shield_active:
		shield_active = false
		return true
	return false

func get_trap_time_scale() -> float:
	return 0.45 if slow_time_remaining > 0.0 else 1.0
