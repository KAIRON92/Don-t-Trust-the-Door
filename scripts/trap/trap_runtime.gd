class_name TrapRuntime
extends RefCounted

## Deterministic runtime state & physics for a single trap instance.
## Explicit state machine: DORMANT -> TRIGGERED -> TELEGRAPH -> ACTIVE -> RESET.

var def: TrapDefinition
var state: int = GameConstants.TrapState.DORMANT
var state_time: float = 0.0
var total_time: float = 0.0
var rect: Rect2
var prev_rect: Rect2
var base_rect: Rect2
var velocity: Vector2 = Vector2.ZERO
var solid_now: bool = true
var lethal_now: bool = false
var visible_now: bool = true
var switch_pressed: bool = false
var step_hits: int = 0
var _was_stepped_prev: bool = false
var _player_passed_forward: bool = false
var _stand_still_timer: float = 0.0
var _projectile_pos: Vector2 = Vector2.ZERO
var _projectile_active: bool = false
var _pendulum_angle: float = 0.0
var _gate_angle: float = 0.0
var _sink_offset: float = 0.0
var _triggered_once: bool = false
var _telegraph_sound_pending: bool = false
var _slam_sound_pending: bool = false
var _switch_sound_pending: bool = false
var _decoy_popped: bool = false

func _init(p_def: TrapDefinition) -> void:
	def = p_def
	base_rect = Rect2(def.x, def.y, def.w, def.h)
	reset()

func reset() -> void:
	state = GameConstants.TrapState.DORMANT
	state_time = 0.0
	total_time = def.cycle_offset
	rect = base_rect
	prev_rect = base_rect
	velocity = Vector2.ZERO
	step_hits = 0
	_was_stepped_prev = false
	_player_passed_forward = false
	_stand_still_timer = 0.0
	_projectile_pos = Vector2(def.x + def.w * 0.5, def.y + def.h * 0.5)
	_projectile_active = false
	_pendulum_angle = 0.0
	_gate_angle = 0.0
	_sink_offset = 0.0
	_triggered_once = false
	_telegraph_sound_pending = false
	_slam_sound_pending = false
	_switch_sound_pending = false
	_decoy_popped = false
	switch_pressed = false
	_refresh_flags_initial()

func _refresh_flags_initial() -> void:
	match def.type:
		"rising_wall":
			solid_now = false
			lethal_now = false
			visible_now = false
		"falling_block":
			solid_now = true
			lethal_now = def.lethal
			visible_now = true
		"collapsing_floor":
			solid_now = true
			lethal_now = false
			visible_now = true
		"vanishing_platform":
			solid_now = true
			lethal_now = false
			visible_now = true
		"moving_platform":
			solid_now = true
			lethal_now = false
			visible_now = true
		"spikes":
			solid_now = false
			lethal_now = false
			visible_now = true
		"conveyor":
			solid_now = true
			lethal_now = false
			visible_now = true
		"projectile":
			solid_now = false
			lethal_now = false
			visible_now = true
		"laser_beam":
			solid_now = false
			lethal_now = false
			visible_now = true
		"pendulum":
			solid_now = false
			lethal_now = true
			visible_now = true
		"rolling_block":
			solid_now = false
			lethal_now = true
			visible_now = true
		"rotating_gate":
			solid_now = true
			lethal_now = def.lethal
			visible_now = true
		"switch_plate":
			solid_now = false
			lethal_now = false
			visible_now = true
		"wind_zone":
			solid_now = false
			lethal_now = false
			visible_now = true
		"decoy_door":
			solid_now = false
			lethal_now = false
			visible_now = true
		"exit_gate":
			solid_now = true
			lethal_now = false
			visible_now = true
		"crusher":
			solid_now = true
			lethal_now = true
			visible_now = true
		"hint_marker":
			solid_now = false
			lethal_now = false
			visible_now = true
	if def.trigger == "always":
		state = GameConstants.TrapState.ACTIVE

func force_trigger() -> void:
	if state == GameConstants.TrapState.DORMANT or state == GameConstants.TrapState.RESET:
		state = GameConstants.TrapState.TRIGGERED
		state_time = 0.0
		_triggered_once = true

func toggle_from_switch() -> void:
	if def.type == "exit_gate":
		if state == GameConstants.TrapState.ACTIVE:
			state = GameConstants.TrapState.RESET
			state_time = 0.0
		else:
			state = GameConstants.TrapState.ACTIVE
			state_time = 0.0
			_slam_sound_pending = true
	elif def.type == "vanishing_platform":
		solid_now = not solid_now
		visible_now = solid_now
		state = GameConstants.TrapState.ACTIVE if solid_now else GameConstants.TrapState.DORMANT
	elif def.type == "conveyor":
		def.direction = -def.direction
	elif def.type == "rising_wall":
		if state == GameConstants.TrapState.ACTIVE:
			state = GameConstants.TrapState.RESET
			state_time = 0.0
		else:
			state = GameConstants.TrapState.TELEGRAPH
			state_time = 0.0
			_telegraph_sound_pending = true
	else:
		force_trigger()

func step(
	dt: float,
	elapsed_level_time: float,
	player_rect: Rect2,
	player_on_ground: bool,
	player_vx: float,
	exit_pos: Vector2,
	switch_states: Dictionary,
	trap_states: Dictionary
) -> Dictionary:
	prev_rect = rect
	total_time += dt
	state_time += dt
	var events := {"switch_toggled": false, "telegraph_sfx": false, "slam_sfx": false, "decoy_sfx": false}

	# Check player stepping on top surface
	var foot_probe := Rect2(player_rect.position.x + 2.0, player_rect.end.y - 2.0, player_rect.size.x - 4.0, 6.0)
	var is_stepped := player_on_ground and solid_now and foot_probe.intersects(rect)
	var just_stepped := is_stepped and not _was_stepped_prev
	_was_stepped_prev = is_stepped

	# Check trigger activation while dormant
	if state == GameConstants.TrapState.DORMANT:
		var fire := false
		match def.trigger:
			"always":
				fire = true
			"on_proximity":
				if def.trigger_rect.size.x > 0.0:
					fire = player_rect.intersects(def.trigger_rect)
				else:
					fire = absf(player_rect.get_center().x - base_rect.get_center().x) <= 130.0 and absf(player_rect.get_center().y - base_rect.get_center().y) <= 220.0
			"on_step":
				if just_stepped:
					step_hits += 1
					if step_hits >= def.hits_to_break:
						fire = true
			"on_switch":
				if bool(switch_states.get(def.trigger_id, false)):
					fire = true
			"on_time":
				if elapsed_level_time >= def.trigger_time:
					fire = true
			"on_pass_back":
				if player_rect.get_center().x > base_rect.get_center().x + 40.0:
					_player_passed_forward = true
				if _player_passed_forward and player_vx < -10.0:
					fire = true
			"on_trap":
				if int(trap_states.get(def.trigger_id, GameConstants.TrapState.DORMANT)) == GameConstants.TrapState.ACTIVE:
					fire = true
			"on_stand_still":
				if is_stepped and absf(player_vx) < 12.0:
					_stand_still_timer += dt
					if _stand_still_timer >= maxf(0.15, def.telegraph_sec):
						fire = true
				else:
					_stand_still_timer = 0.0
			"on_approach_exit":
				fire = absf(player_rect.get_center().x - exit_pos.x) <= 180.0
		if fire and def.type != "switch_plate":
			state = GameConstants.TrapState.TRIGGERED
			state_time = 0.0
			_triggered_once = true

	# State progression
	match def.type:
		"switch_plate":
			var plate_hit := player_rect.intersects(Rect2(rect.position.x, rect.position.y - 10.0, rect.size.x, rect.size.y + 12.0))
			if plate_hit and not switch_pressed:
				switch_pressed = true
				state = GameConstants.TrapState.ACTIVE
				state_time = 0.0
				_switch_sound_pending = true
				events["switch_toggled"] = true
		"rising_wall":
			_step_rising_wall()
		"falling_block":
			_step_falling_block(dt)
		"collapsing_floor":
			_step_collapsing_floor(dt)
		"vanishing_platform":
			_step_vanishing_platform()
		"moving_platform":
			_step_moving_platform(dt, is_stepped)
		"spikes":
			_step_spikes()
		"conveyor":
			solid_now = true
			lethal_now = false
			visible_now = true
			state = GameConstants.TrapState.ACTIVE
		"projectile":
			_step_projectile(dt)
		"laser_beam":
			_step_laser()
		"pendulum":
			_step_pendulum()
		"rolling_block":
			_step_rolling_block()
		"rotating_gate":
			_step_rotating_gate()
		"wind_zone":
			_step_wind_zone()
		"decoy_door":
			_step_decoy_door(player_rect)
		"exit_gate":
			_step_exit_gate(dt)
		"crusher":
			_step_crusher()
		"hint_marker":
			pass

	velocity = (rect.position - prev_rect.position) / maxf(dt, 0.001)
	if _telegraph_sound_pending:
		events["telegraph_sfx"] = true
		_telegraph_sound_pending = false
	if _slam_sound_pending:
		events["slam_sfx"] = true
		_slam_sound_pending = false
	if _decoy_popped:
		events["decoy_sfx"] = true
		_decoy_popped = false
	return events

func _step_rising_wall() -> void:
	match state:
		GameConstants.TrapState.DORMANT:
			visible_now = false
			solid_now = false
			lethal_now = false
		GameConstants.TrapState.TRIGGERED:
			state = GameConstants.TrapState.TELEGRAPH
			state_time = 0.0
			_telegraph_sound_pending = true
		GameConstants.TrapState.TELEGRAPH:
			visible_now = true
			solid_now = false
			lethal_now = false
			var p := clampf(state_time / maxf(0.05, def.telegraph_sec), 0.0, 1.0)
			rect = Rect2(base_rect.position.x, base_rect.end.y - 8.0 * p, base_rect.size.x, 8.0 * p)
			if state_time >= def.telegraph_sec:
				state = GameConstants.TrapState.ACTIVE
				state_time = 0.0
				_slam_sound_pending = true
		GameConstants.TrapState.ACTIVE:
			visible_now = true
			solid_now = def.solid
			lethal_now = def.lethal
			var rise_p := clampf(state_time / 0.14, 0.0, 1.0)
			var ease_p := 1.0 - pow(1.0 - rise_p, 3.0)
			var h_cur := base_rect.size.y * ease_p
			rect = Rect2(base_rect.position.x, base_rect.end.y - h_cur, base_rect.size.x, h_cur)
			if def.loops and state_time >= def.active_sec:
				state = GameConstants.TrapState.RESET
				state_time = 0.0
		GameConstants.TrapState.RESET:
			var ret_p := clampf(state_time / 0.25, 0.0, 1.0)
			var h_ret := base_rect.size.y * (1.0 - ret_p)
			rect = Rect2(base_rect.position.x, base_rect.end.y - h_ret, base_rect.size.x, maxf(0.0, h_ret))
			solid_now = h_ret > 8.0 and def.solid
			lethal_now = false
			visible_now = h_ret > 2.0
			if def.loops and state_time >= def.reset_sec:
				state = GameConstants.TrapState.TELEGRAPH
				state_time = 0.0
				_telegraph_sound_pending = true

func _step_falling_block(dt: float) -> void:
	match state:
		GameConstants.TrapState.DORMANT:
			rect = base_rect
			solid_now = true
			lethal_now = false
		GameConstants.TrapState.TRIGGERED:
			state = GameConstants.TrapState.TELEGRAPH
			state_time = 0.0
			_telegraph_sound_pending = true
		GameConstants.TrapState.TELEGRAPH:
			var shake := sin(state_time * 55.0) * 3.0
			rect = Rect2(base_rect.position.x + shake, base_rect.position.y, base_rect.size.x, base_rect.size.y)
			lethal_now = false
			if state_time >= def.telegraph_sec:
				state = GameConstants.TrapState.ACTIVE
				state_time = 0.0
		GameConstants.TrapState.ACTIVE:
			var new_y := rect.position.y + def.speed * dt
			var hit_bottom := false
			if new_y >= def.target_y:
				new_y = def.target_y
				hit_bottom = true
				if def.lethal and lethal_now:
					_slam_sound_pending = true
			rect = Rect2(base_rect.position.x, new_y, base_rect.size.x, base_rect.size.y)
			lethal_now = def.lethal and not hit_bottom
			solid_now = true
			if def.loops and hit_bottom and state_time >= def.active_sec:
				state = GameConstants.TrapState.RESET
				state_time = 0.0
		GameConstants.TrapState.RESET:
			var back_p := clampf(state_time / maxf(0.2, def.reset_sec * 0.6), 0.0, 1.0)
			rect = Rect2(base_rect.position.x, lerpf(def.target_y, base_rect.position.y, back_p), base_rect.size.x, base_rect.size.y)
			lethal_now = false
			if state_time >= def.reset_sec:
				state = GameConstants.TrapState.ACTIVE if def.trigger == "always" else GameConstants.TrapState.DORMANT
				state_time = 0.0

func _step_collapsing_floor(dt: float) -> void:
	match state:
		GameConstants.TrapState.DORMANT:
			rect = base_rect
			solid_now = true
			visible_now = true
		GameConstants.TrapState.TRIGGERED:
			state = GameConstants.TrapState.TELEGRAPH
			state_time = 0.0
			_telegraph_sound_pending = true
		GameConstants.TrapState.TELEGRAPH:
			var jitter := sin(state_time * 60.0) * 2.5
			rect = Rect2(base_rect.position.x + jitter, base_rect.position.y + 1.5, base_rect.size.x, base_rect.size.y)
			solid_now = true
			if state_time >= def.telegraph_sec:
				state = GameConstants.TrapState.ACTIVE
				state_time = 0.0
				_slam_sound_pending = true
		GameConstants.TrapState.ACTIVE:
			solid_now = false
			rect = Rect2(base_rect.position.x, rect.position.y + 520.0 * dt, base_rect.size.x, base_rect.size.y)
			visible_now = rect.position.y < 860.0
			if def.loops and state_time >= def.reset_sec:
				state = GameConstants.TrapState.DORMANT
				rect = base_rect
				solid_now = true
				visible_now = true
				step_hits = 0

func _step_vanishing_platform() -> void:
	if def.trigger == "always" or def.loops:
		var cycle := maxf(0.4, def.active_sec + def.reset_sec)
		var ph := fmod(total_time, cycle)
		var is_on := ph < def.active_sec
		solid_now = is_on
		visible_now = is_on
		state = GameConstants.TrapState.ACTIVE if is_on else GameConstants.TrapState.RESET
	elif def.trigger == "on_step":
		match state:
			GameConstants.TrapState.TRIGGERED:
				state = GameConstants.TrapState.TELEGRAPH
				state_time = 0.0
			GameConstants.TrapState.TELEGRAPH:
				solid_now = true
				visible_now = true
				if state_time >= def.telegraph_sec:
					state = GameConstants.TrapState.ACTIVE
					state_time = 0.0
			GameConstants.TrapState.ACTIVE:
				solid_now = false
				visible_now = false
				if state_time >= def.reset_sec:
					state = GameConstants.TrapState.DORMANT
					solid_now = true
					visible_now = true

func _step_moving_platform(dt: float, is_stepped: bool) -> void:
	visible_now = true
	solid_now = true
	lethal_now = false
	if def.style == "sink":
		if is_stepped:
			_sink_offset = minf(def.dy if def.dy > 0.0 else 120.0, _sink_offset + def.speed * 0.45 * dt)
		else:
			_sink_offset = maxf(0.0, _sink_offset - def.speed * 0.25 * dt)
		rect = Rect2(base_rect.position.x, base_rect.position.y + _sink_offset, base_rect.size.x, base_rect.size.y)
		return
	if state == GameConstants.TrapState.DORMANT and def.trigger != "always":
		return
	if state == GameConstants.TrapState.TRIGGERED:
		state = GameConstants.TrapState.ACTIVE
		state_time = 0.0
	var dist := Vector2(def.target_x - base_rect.position.x, def.target_y - base_rect.position.y).length()
	if dist < 1.0:
		return
	var travel_t := maxf(0.4, dist / maxf(20.0, def.speed))
	var phase := fmod(total_time if def.trigger == "always" else state_time, travel_t * 2.0) / travel_t
	var u := phase if phase <= 1.0 else (2.0 - phase)
	if not def.loops and def.trigger != "always":
		u = clampf(state_time / travel_t, 0.0, 1.0)
	var ease_u := u * u * (3.0 - 2.0 * u)
	rect = Rect2(
		lerpf(base_rect.position.x, def.target_x, ease_u),
		lerpf(base_rect.position.y, def.target_y, ease_u),
		base_rect.size.x,
		base_rect.size.y
	)

func _step_spikes() -> void:
	visible_now = true
	solid_now = false
	if def.loops or def.trigger == "always":
		var cycle := maxf(0.6, def.telegraph_sec + def.active_sec + def.reset_sec)
		var ph := fmod(total_time, cycle)
		if ph < def.reset_sec:
			state = GameConstants.TrapState.DORMANT
			lethal_now = false
		elif ph < def.reset_sec + def.telegraph_sec:
			state = GameConstants.TrapState.TELEGRAPH
			lethal_now = false
		else:
			state = GameConstants.TrapState.ACTIVE
			lethal_now = true
	else:
		match state:
			GameConstants.TrapState.TRIGGERED:
				state = GameConstants.TrapState.TELEGRAPH
				state_time = 0.0
				_telegraph_sound_pending = true
			GameConstants.TrapState.TELEGRAPH:
				lethal_now = false
				if state_time >= def.telegraph_sec:
					state = GameConstants.TrapState.ACTIVE
					state_time = 0.0
			GameConstants.TrapState.ACTIVE:
				lethal_now = true
				if state_time >= def.active_sec:
					state = GameConstants.TrapState.RESET
					state_time = 0.0
			GameConstants.TrapState.RESET:
				lethal_now = false

func _step_projectile(dt: float) -> void:
	visible_now = true
	solid_now = false
	if def.loops or def.trigger == "always":
		var cycle := maxf(0.9, def.telegraph_sec + def.active_sec + def.reset_sec)
		var ph := fmod(total_time, cycle)
		if ph < def.reset_sec:
			state = GameConstants.TrapState.DORMANT
			lethal_now = false
			_projectile_active = false
		elif ph < def.reset_sec + def.telegraph_sec:
			state = GameConstants.TrapState.TELEGRAPH
			lethal_now = false
			_projectile_active = false
		else:
			if not _projectile_active:
				_projectile_pos = Vector2(base_rect.position.x + base_rect.size.x * 0.5, base_rect.position.y + base_rect.size.y * 0.5)
				_projectile_active = true
			state = GameConstants.TrapState.ACTIVE
			_projectile_pos.x += def.speed * float(def.direction) * dt
			rect = Rect2(_projectile_pos.x - 10.0, _projectile_pos.y - 6.0, 20.0, 12.0)
			lethal_now = true
	else:
		match state:
			GameConstants.TrapState.TRIGGERED:
				state = GameConstants.TrapState.TELEGRAPH
				state_time = 0.0
				_telegraph_sound_pending = true
			GameConstants.TrapState.TELEGRAPH:
				lethal_now = false
				if state_time >= def.telegraph_sec:
					state = GameConstants.TrapState.ACTIVE
					state_time = 0.0
					_projectile_pos = Vector2(base_rect.position.x + base_rect.size.x * 0.5, base_rect.position.y + base_rect.size.y * 0.5)
					_projectile_active = true
			GameConstants.TrapState.ACTIVE:
				_projectile_pos.x += def.speed * float(def.direction) * dt
				rect = Rect2(_projectile_pos.x - 10.0, _projectile_pos.y - 6.0, 20.0, 12.0)
				lethal_now = true
				if state_time >= def.active_sec:
					state = GameConstants.TrapState.RESET
					lethal_now = false
					_projectile_active = false
			GameConstants.TrapState.RESET:
				lethal_now = false
				_projectile_active = false

func _step_laser() -> void:
	visible_now = true
	solid_now = false
	var cycle := maxf(0.8, def.telegraph_sec + def.active_sec + def.reset_sec)
	var ph := fmod(total_time, cycle)
	if ph < def.reset_sec:
		state = GameConstants.TrapState.DORMANT
		lethal_now = false
	elif ph < def.reset_sec + def.telegraph_sec:
		state = GameConstants.TrapState.TELEGRAPH
		lethal_now = false
	else:
		state = GameConstants.TrapState.ACTIVE
		lethal_now = true

func _step_pendulum() -> void:
	visible_now = true
	solid_now = false
	lethal_now = true
	var radius := maxf(70.0, def.h)
	var omega := maxf(1.2, def.speed * 0.01)
	_pendulum_angle = sin(total_time * omega) * 0.95
	var bob_x := base_rect.position.x + sin(_pendulum_angle) * radius
	var bob_y := base_rect.position.y + cos(_pendulum_angle) * radius
	rect = Rect2(bob_x - 18.0, bob_y - 18.0, 36.0, 36.0)
	state = GameConstants.TrapState.ACTIVE

func _step_rolling_block() -> void:
	visible_now = true
	solid_now = false
	lethal_now = true
	var span := maxf(40.0, absf(def.target_x - base_rect.position.x))
	var travel_t := maxf(0.6, span / maxf(40.0, def.speed))
	var ph := fmod(total_time, travel_t * 2.0) / travel_t
	var u := ph if ph <= 1.0 else (2.0 - ph)
	rect = Rect2(lerpf(base_rect.position.x, def.target_x, u), base_rect.position.y, base_rect.size.x, base_rect.size.y)
	state = GameConstants.TrapState.ACTIVE

func _step_rotating_gate() -> void:
	visible_now = true
	_gate_angle = total_time * (def.speed * 0.01)
	var is_horiz := absf(sin(_gate_angle)) > 0.65
	solid_now = not is_horiz
	lethal_now = def.lethal and not is_horiz
	state = GameConstants.TrapState.ACTIVE if solid_now else GameConstants.TrapState.RESET

func _step_wind_zone() -> void:
	visible_now = true
	solid_now = false
	lethal_now = false
	var cycle := maxf(1.2, def.active_sec + def.reset_sec)
	var ph := fmod(total_time, cycle)
	state = GameConstants.TrapState.ACTIVE if ph < def.active_sec else GameConstants.TrapState.DORMANT

func _step_decoy_door(player_rect: Rect2) -> void:
	visible_now = true
	solid_now = false
	lethal_now = false
	if not _decoy_popped and player_rect.intersects(rect.grow(8.0)):
		_decoy_popped = true
		state = GameConstants.TrapState.ACTIVE
		state_time = 0.0

func _step_exit_gate(dt: float) -> void:
	visible_now = true
	if state == GameConstants.TrapState.TRIGGERED:
		state = GameConstants.TrapState.ACTIVE
		state_time = 0.0
	if state == GameConstants.TrapState.ACTIVE:
		# Open upward!
		var ny := maxf(base_rect.position.y - base_rect.size.y - 10.0, rect.position.y - 340.0 * dt)
		rect = Rect2(base_rect.position.x, ny, base_rect.size.x, base_rect.size.y)
		solid_now = rect.end.y > base_rect.end.y - 18.0
	elif state == GameConstants.TrapState.RESET:
		var ny := minf(base_rect.position.y, rect.position.y + 380.0 * dt)
		rect = Rect2(base_rect.position.x, ny, base_rect.size.x, base_rect.size.y)
		solid_now = true
	else:
		solid_now = true

func _step_crusher() -> void:
	visible_now = true
	solid_now = true
	var cycle := maxf(0.8, def.telegraph_sec + def.active_sec + def.reset_sec)
	var ph := fmod(total_time, cycle)
	if ph < def.reset_sec:
		state = GameConstants.TrapState.DORMANT
		rect = base_rect
		lethal_now = false
	elif ph < def.reset_sec + def.telegraph_sec:
		state = GameConstants.TrapState.TELEGRAPH
		var sh := sin(ph * 55.0) * 2.0
		rect = Rect2(base_rect.position.x + sh, base_rect.position.y, base_rect.size.x, base_rect.size.y)
		lethal_now = false
	else:
		state = GameConstants.TrapState.ACTIVE
		var p := clampf((ph - def.reset_sec - def.telegraph_sec) / maxf(0.12, def.active_sec * 0.45), 0.0, 1.0)
		var back := clampf((ph - def.reset_sec - def.telegraph_sec - def.active_sec * 0.55) / maxf(0.18, def.active_sec * 0.45), 0.0, 1.0)
		var u := p if back <= 0.0 else (1.0 - back)
		rect = Rect2(
			lerpf(base_rect.position.x, def.target_x, u),
			lerpf(base_rect.position.y, def.target_y, u),
			base_rect.size.x,
			base_rect.size.y
		)
		lethal_now = u > 0.15 and back <= 0.0

func get_wind_push() -> float:
	if def.type == "wind_zone" and state == GameConstants.TrapState.ACTIVE:
		return def.speed * float(def.direction)
	return 0.0

func get_conveyor_push() -> float:
	if def.type == "conveyor":
		return def.speed * float(def.direction)
	return 0.0
