class_name GameSession
extends RefCounted

## Pure deterministic fixed-tick simulation for DON'T TRUST THE DOOR.
## Drives both live rendering AND headless automated unit tests / 100-level verifier.

signal state_changed(new_state: int)
signal sfx_requested(name: String)
signal died(reason: String)
signal cleared(result: Dictionary)
signal respawned_from_revive()

var level: LevelDefinition
var ability: AbilityController = AbilityController.new()
var traps: Array[TrapRuntime] = []
var switch_states: Dictionary = {}
var trap_states: Dictionary = {}

var state: int = GameConstants.SessionState.IDLE
var player_pos: Vector2 = Vector2.ZERO # top-left of collision rect
var player_vel: Vector2 = Vector2.ZERO
var facing: float = 1.0
var on_ground: bool = false
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var grace_timer: float = 0.0

var timer_remaining: float = 20.0
var elapsed_time: float = 0.0
var timer_started: bool = false
var ready_countdown_left: float = 0.0
var run_deaths: int = 0
var run_id: String = ""
var result_emitted: bool = false
var safe_checkpoint: Vector2 = Vector2.ZERO
var last_death_reason: String = ""
var exit_unlocked: bool = true
var anim_phase: float = 0.0
var step_sfx_timer: float = 0.0

func load_level(p_level: LevelDefinition, char_def: CharacterDefinition = null) -> void:
	level = p_level
	if char_def != null:
		ability.configure(char_def)
	else:
		ability.configure(CharacterDefinition.new())
	traps.clear()
	switch_states.clear()
	trap_states.clear()
	for t_dict in level.traps:
		var td := TrapDefinition.from_dict(t_dict)
		var rt := TrapRuntime.new(td)
		traps.append(rt)
		if td.type == "switch_plate":
			switch_states[td.id] = false
		trap_states[td.id] = rt.state
	restart(true)

func restart(reset_deaths: bool = false) -> void:
	if level == null:
		return
	if reset_deaths:
		run_deaths = 0
	run_id = "run_%d_%d" % [level.level_id, Time.get_ticks_usec()]
	player_pos = Vector2(level.spawn_point.x - GameConstants.PLAYER_WIDTH * 0.5, level.spawn_point.y - GameConstants.PLAYER_HEIGHT)
	safe_checkpoint = player_pos
	player_vel = Vector2.ZERO
	facing = 1.0
	on_ground = true
	coyote_timer = GameConstants.COYOTE_TIME
	jump_buffer_timer = 0.0
	grace_timer = 0.0
	timer_remaining = level.timer_seconds
	elapsed_time = 0.0
	timer_started = false
	ready_countdown_left = level.ready_countdown
	result_emitted = false
	last_death_reason = ""
	exit_unlocked = not level.exit_starts_locked
	ability.reset()
	switch_states.clear()
	for rt in traps:
		rt.reset()
		if rt.def.type == "switch_plate":
			switch_states[rt.def.id] = false
		trap_states[rt.def.id] = rt.state
	_set_state(GameConstants.SessionState.IDLE)

func revive_at_checkpoint() -> void:
	if level == null:
		return
	player_pos = safe_checkpoint
	player_vel = Vector2.ZERO
	on_ground = true
	grace_timer = 1.2
	result_emitted = false
	timer_remaining = maxf(timer_remaining, 6.0)
	_set_state(GameConstants.SessionState.REVIVE)
	sfx_requested.emit("revive")
	respawned_from_revive.emit()
	_set_state(GameConstants.SessionState.IDLE)

func set_paused(paused: bool) -> void:
	if paused:
		if state in [GameConstants.SessionState.IDLE, GameConstants.SessionState.RUN, GameConstants.SessionState.JUMP, GameConstants.SessionState.FALL]:
			_set_state(GameConstants.SessionState.PAUSED)
	else:
		if state == GameConstants.SessionState.PAUSED:
			_set_state(GameConstants.SessionState.IDLE)

func get_player_rect() -> Rect2:
	return Rect2(player_pos, Vector2(GameConstants.PLAYER_WIDTH, GameConstants.PLAYER_HEIGHT))

func get_exit_rect() -> Rect2:
	return Rect2(
		level.exit_pos.x - GameConstants.EXIT_WIDTH * 0.5,
		level.exit_pos.y - GameConstants.EXIT_HEIGHT,
		GameConstants.EXIT_WIDTH,
		GameConstants.EXIT_HEIGHT
	)

func get_solid_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in level.platforms:
		out.append(Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"])))
	for rt in traps:
		if rt.solid_now and rt.visible_now and rt.rect.size.x > 0.5 and rt.rect.size.y > 0.5:
			out.append(rt.rect)
	return out

func step(dt: float, inp: Dictionary) -> void:
	if level == null:
		return
	if state in [GameConstants.SessionState.DEAD, GameConstants.SessionState.CLEAR, GameConstants.SessionState.PAUSED]:
		return

	var move_input := clampf(float(inp.get("move", 0.0)), -1.0, 1.0)
	var jump_pressed := bool(inp.get("jump_pressed", false))
	var jump_released := bool(inp.get("jump_released", false))
	var ability_pressed := bool(inp.get("ability_pressed", false))

	# Ready countdown before movement starts (if level defines one)
	if ready_countdown_left > 0.0:
		ready_countdown_left = maxf(0.0, ready_countdown_left - dt)
		return

	# Timer begins on first movement or jump input
	if not timer_started and (absf(move_input) > 0.01 or jump_pressed):
		timer_started = true

	if grace_timer > 0.0:
		grace_timer = maxf(0.0, grace_timer - dt)

	# Handle optional ability trigger
	if ability_pressed:
		var triggered := ability.trigger_ability(facing)
		if not triggered.is_empty():
			sfx_requested.emit("ability")
			if triggered == "double_jump":
				player_vel.y = GameConstants.JUMP_VELOCITY * 0.90
				on_ground = false
				sfx_requested.emit("jump")
	ability.tick(dt)

	if timer_started:
		elapsed_time += dt
		timer_remaining = maxf(0.0, timer_remaining - dt)
		if timer_remaining <= 0.0:
			_trigger_death("timeout")
			return

	# Update traps (affected by slow_time ability if active)
	var trap_dt := dt * ability.get_trap_time_scale()
	var wind_push := 0.0
	var conveyor_push := 0.0
	var p_rect := get_player_rect()

	for rt in traps:
		var ev := rt.step(trap_dt, elapsed_time, p_rect, on_ground, player_vel.x, level.exit_pos, switch_states, trap_states)
		trap_states[rt.def.id] = rt.state
		if bool(ev.get("switch_toggled", false)):
			switch_states[rt.def.id] = true
			sfx_requested.emit("switch")
			_dispatch_switch_targets(rt.def)
		if bool(ev.get("telegraph_sfx", false)):
			sfx_requested.emit("telegraph")
		if bool(ev.get("slam_sfx", false)):
			sfx_requested.emit("slam")
		if bool(ev.get("decoy_sfx", false)):
			sfx_requested.emit("decoy")
		wind_push += rt.get_wind_push()
		if on_ground and rt.def.type == "conveyor":
			var foot := Rect2(p_rect.position.x + 2.0, p_rect.end.y - 2.0, p_rect.size.x - 4.0, 6.0)
			if foot.intersects(rt.rect):
				conveyor_push += rt.get_conveyor_push()

	# Horizontal physics
	if move_input > 0.01:
		facing = 1.0
	elif move_input < -0.01:
		facing = -1.0

	var friction := level.friction_mult if on_ground else 1.0
	var target_vx := move_input * GameConstants.MOVE_SPEED + wind_push + conveyor_push
	if ability.dash_timer > 0.0:
		player_vel.x = ability.dash_dir * 620.0
		player_vel.y = 0.0
	else:
		var accel := (GameConstants.GROUND_ACCEL if on_ground else GameConstants.AIR_ACCEL) * friction
		var decel := (GameConstants.GROUND_DECEL if on_ground else GameConstants.AIR_DECEL) * friction
		if absf(move_input) > 0.01:
			player_vel.x = move_toward(player_vel.x, target_vx, accel * dt)
		else:
			player_vel.x = move_toward(player_vel.x, wind_push + conveyor_push, decel * dt)

	# Coyote time & jump buffer
	if on_ground:
		coyote_timer = GameConstants.COYOTE_TIME
	else:
		coyote_timer = maxf(0.0, coyote_timer - dt)

	if jump_pressed:
		jump_buffer_timer = GameConstants.JUMP_BUFFER_TIME
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - dt)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		player_vel.y = GameConstants.JUMP_VELOCITY
		on_ground = false
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		sfx_requested.emit("jump")

	if jump_released and player_vel.y < GameConstants.JUMP_CUT_THRESHOLD:
		player_vel.y *= GameConstants.JUMP_CUT_MULTIPLIER

	# Gravity
	if ability.dash_timer <= 0.0:
		player_vel.y = minf(GameConstants.MAX_FALL_SPEED, player_vel.y + GameConstants.GRAVITY * dt)

	# Resolve collisions (separate X and Y sweeps)
	var was_on_ground := on_ground
	var solids := get_solid_rects()
	# Horizontal sweep
	player_pos.x += player_vel.x * dt
	player_pos.x = clampf(player_pos.x, 4.0, level.world_width - GameConstants.PLAYER_WIDTH - 4.0)
	var rx := get_player_rect()
	for s in solids:
		if rx.intersects(s):
			if player_vel.x > 0.0:
				player_pos.x = s.position.x - GameConstants.PLAYER_WIDTH
			elif player_vel.x < 0.0:
				player_pos.x = s.end.x
			player_vel.x = 0.0
			rx = get_player_rect()

	# Vertical sweep
	on_ground = false
	player_pos.y += player_vel.y * dt
	var ry := get_player_rect()
	for s in solids:
		if ry.intersects(s):
			if player_vel.y >= 0.0:
				player_pos.y = s.position.y - GameConstants.PLAYER_HEIGHT
				on_ground = true
				player_vel.y = 0.0
			elif player_vel.y < 0.0:
				player_pos.y = s.end.y
				player_vel.y = 0.0
			ry = get_player_rect()

	# Ride moving platform horizontally if standing on it
	if on_ground:
		var foot2 := Rect2(player_pos.x + 2.0, player_pos.y + GameConstants.PLAYER_HEIGHT - 2.0, GameConstants.PLAYER_WIDTH - 4.0, 5.0)
		for rt in traps:
			if rt.def.type == "moving_platform" and rt.solid_now and foot2.intersects(rt.rect):
				player_pos.x += (rt.rect.position.x - rt.prev_rect.position.x)
				player_pos.y += (rt.rect.position.y - rt.prev_rect.position.y)

	if on_ground and not was_on_ground:
		sfx_requested.emit("land")
		ability.on_grounded()
	elif on_ground and absf(player_vel.x) > 35.0:
		anim_phase += dt * 12.0
		step_sfx_timer -= dt
		if step_sfx_timer <= 0.0:
			sfx_requested.emit("step")
			step_sfx_timer = 0.24

	# Update safe checkpoints
	for cp in level.checkpoints:
		var cpx := float(cp[0])
		var cpy := float(cp[1])
		if absf(player_pos.x - cpx) < 42.0 and on_ground and absf((player_pos.y + GameConstants.PLAYER_HEIGHT) - cpy) < 24.0:
			safe_checkpoint = Vector2(cpx - GameConstants.PLAYER_WIDTH * 0.5, cpy - GameConstants.PLAYER_HEIGHT)

	# Pit fall check
	if player_pos.y > level.world_height + 60.0:
		_trigger_death("pit")
		return

	# Lethal trap collision (single atomic callback; shield absorbs trap hit only)
	if grace_timer <= 0.0 and ability.dash_timer <= 0.0:
		var hurt := get_player_rect().grow(-3.0)
		for rt in traps:
			if rt.lethal_now and rt.visible_now and hurt.intersects(rt.rect):
				if ability.consume_shield_if_active():
					grace_timer = 0.75
					sfx_requested.emit("ability")
					break
				else:
					_trigger_death("trap:%s" % rt.def.id)
					return

	# Exit check (one atomic result)
	if exit_unlocked and get_player_rect().intersects(get_exit_rect().grow(-4.0)):
		_trigger_clear()
		return

	# Update readable movement state
	if not on_ground:
		_set_state(GameConstants.SessionState.JUMP if player_vel.y < 0.0 else GameConstants.SessionState.FALL)
	elif absf(player_vel.x) > 15.0:
		_set_state(GameConstants.SessionState.RUN)
	else:
		_set_state(GameConstants.SessionState.IDLE)

func _dispatch_switch_targets(sw_def: TrapDefinition) -> void:
	if level.exit_unlock_switch == sw_def.id:
		exit_unlocked = true
	for tid in sw_def.targets:
		var t_id := str(tid)
		for rt in traps:
			if rt.def.id == t_id:
				rt.toggle_from_switch()

func _trigger_death(reason: String) -> void:
	if result_emitted:
		return
	result_emitted = true
	run_deaths += 1
	last_death_reason = reason
	_set_state(GameConstants.SessionState.DEAD)
	sfx_requested.emit("death")
	died.emit(reason)

func _trigger_clear() -> void:
	if result_emitted:
		return
	result_emitted = true
	_set_state(GameConstants.SessionState.CLEAR)
	sfx_requested.emit("exit")
	cleared.emit({
		"level_id": level.level_id,
		"run_id": run_id,
		"clear_time": snappedf(elapsed_time, 0.01),
		"deaths": run_deaths,
		"unassisted": not ability.assisted_this_run
	})

func _set_state(new_state: int) -> void:
	if state != new_state:
		state = new_state
		state_changed.emit(new_state)
