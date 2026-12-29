extends SceneTree

## Comprehensive headless automated test suite + 100-level Runner physics verifier.
## Run with: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd

var passed: int = 0
var failed: int = 0
var failures: Array[String] = []
var solved_levels: Array[int] = []
var unsolved_levels: Array[Dictionary] = []

func _init() -> void:
	print("=== DON'T TRUST THE DOOR — AUTOMATED TEST SUITE ===")
	_test_movement_and_physics()
	_test_timer_pause_and_expiry()
	_test_traps_and_single_death_callback()
	_test_save_and_corrupt_recovery()
	_test_progression_and_pack_milestone()
	_test_characters_and_inventory()
	_test_mock_ads()
	_test_mock_billing()
	_validate_and_solve_all_100_levels()

	print("")
	print("==================================================")
	print("UNIT/INTEGRATION PASSED: %d  |  FAILED: %d" % [passed, failed])
	print("CAMPAIGN SOLVED (Runner unassisted): %d / 100" % solved_levels.size())
	if not unsolved_levels.is_empty():
		print("UNSOLVED DETAILS:")
		for u in unsolved_levels:
			print("  Level %d (%s): %s" % [u["id"], u["name"], u["reason"]])
	if not failures.is_empty():
		print("FAILURES:")
		for f in failures:
			print("  [FAIL] %s" % f)
	print("==================================================")
	quit(0 if (failed == 0 and unsolved_levels.is_empty()) else 1)

func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(msg)
		print("  [FAIL] %s" % msg)

func _flat_test_level() -> LevelDefinition:
	return LevelDefinition.from_dict({
		"level_id": 999,
		"chapter_id": 1,
		"name": "Test Flat",
		"timer_seconds": 5.0,
		"spawn_point": [100, 540],
		"exit_pos": [1100, 540],
		"platforms": [{"x": 0, "y": 540, "w": 1280, "h": 200}],
		"traps": []
	})

func _test_movement_and_physics() -> void:
	print("[1/9] Testing movement, coyote time, jump buffer, variable jump...")
	var sess := GameSession.new()
	sess.load_level(_flat_test_level())
	var start_x := sess.player_pos.x
	for _i in 30:
		sess.step(GameConstants.PHYSICS_DT, {"move": 1.0})
	_assert(sess.player_pos.x > start_x + 100.0, "Runner moves right cleanly")
	_assert(sess.timer_started, "Timer starts on first movement")
	var start_y := sess.player_pos.y
	sess.step(GameConstants.PHYSICS_DT, {"move": 0.0, "jump_pressed": true, "jump_held": true})
	var min_y := start_y
	for _i in 25:
		sess.step(GameConstants.PHYSICS_DT, {"move": 0.0, "jump_held": true})
		min_y = minf(min_y, sess.player_pos.y)
	_assert(start_y - min_y > 90.0 and start_y - min_y < 120.0, "Full jump apex tuned (~108px), got %.1f" % (start_y - min_y))
	# Variable jump cut
	sess.restart(true)
	sess.step(GameConstants.PHYSICS_DT, {"jump_pressed": true, "jump_held": true})
	sess.step(GameConstants.PHYSICS_DT, {"jump_released": true, "jump_held": false})
	var short_min := sess.player_pos.y
	for _i in 20:
		sess.step(GameConstants.PHYSICS_DT, {})
		short_min = minf(short_min, sess.player_pos.y)
	_assert((start_y - short_min) < (start_y - min_y) - 18.0, "Short jump lower than full jump")
	# Coyote time check
	sess.restart(true)
	sess.on_ground = false
	sess.coyote_timer = GameConstants.COYOTE_TIME
	sess.step(GameConstants.PHYSICS_DT, {"jump_pressed": true, "jump_held": true})
	_assert(sess.player_vel.y < -400.0, "Coyote jump triggers within 80ms grace")

func _test_timer_pause_and_expiry() -> void:
	print("[2/9] Testing timer pause freeze & expiry death...")
	var sess := GameSession.new()
	sess.load_level(_flat_test_level())
	# Idle before moving should NOT tick timer
	for _i in 60:
		sess.step(GameConstants.PHYSICS_DT, {})
	_assert(is_equal_approx(sess.timer_remaining, 5.0), "Timer waits for first movement")
	# Start moving then pause
	sess.step(GameConstants.PHYSICS_DT, {"move": 1.0})
	var t_before := sess.timer_remaining
	sess.set_paused(true)
	for _i in 60:
		sess.step(GameConstants.PHYSICS_DT, {"move": 1.0})
	_assert(is_equal_approx(sess.timer_remaining, t_before), "Pause freezes timer & simulation")
	sess.set_paused(false)
	var died_count := [0]
	sess.died.connect(func(_r): died_count[0] += 1)
	for _i in 360:
		sess.step(GameConstants.PHYSICS_DT, {})
	_assert(sess.state == GameConstants.SessionState.DEAD and sess.last_death_reason == "timeout", "Timer expiry triggers death")
	_assert(died_count[0] == 1, "Timeout emits exactly one death event")

func _test_traps_and_single_death_callback() -> void:
	print("[3/9] Testing trap state machine, reset, single death callback & shield...")
	var lv := LevelDefinition.from_dict({
		"level_id": 998,
		"chapter_id": 1,
		"name": "Trap Test",
		"timer_seconds": 20.0,
		"spawn_point": [100, 540],
		"exit_pos": [1100, 540],
		"platforms": [{"x": 0, "y": 540, "w": 1280, "h": 200}],
		"traps": [
			{"id": "sp1", "type": "spikes", "x": 140, "y": 514, "w": 60, "h": 26, "trigger": "always", "telegraph_sec": 0.1, "active_sec": 2.0, "reset_sec": 0.0, "loops": true, "lethal": true}
		]
	})
	var sess := GameSession.new()
	sess.load_level(lv)
	var death_hits := [0]
	sess.died.connect(func(_r): death_hits[0] += 1)
	# Activate shield first: should absorb ONE hit
	sess.ability.apply_inventory_item("shield")
	for _i in 22:
		sess.step(GameConstants.PHYSICS_DT, {"move": 1.0})
	_assert(not sess.ability.shield_active, "Shield absorbed trap impact")
	_assert(death_hits[0] == 0, "No death while shield absorbed hit")
	# Wait out grace while standing ON the spike
	for _i in 90:
		sess.step(GameConstants.PHYSICS_DT, {"move": 0.0})
	_assert(death_hits[0] == 1, "Unshielded trap hit emits exactly one death callback")
	sess.restart(false)
	_assert(sess.state == GameConstants.SessionState.IDLE, "Restart resets session to IDLE cleanly")

func _test_save_and_corrupt_recovery() -> void:
	print("[4/9] Testing atomic save/load & corrupt-save backup recovery...")
	var sv := SaveService.new()
	sv.save_path = "user://test_save_primary.json"
	sv.backup_path = "user://test_save_backup.json"
	sv.tmp_path = "user://test_save_tmp.json"
	var ok1 := sv.save_atomic({"progression": {"highest_unlocked_level": 7}, "inventory": {"coins": 123}})
	_assert(ok1, "Primary atomic save succeeded")
	# Second save creates backup of first!
	var ok2 := sv.save_atomic({"progression": {"highest_unlocked_level": 9}, "inventory": {"coins": 456}})
	_assert(ok2, "Second atomic save rotated backup")
	var loaded := sv.load_safe()
	_assert(int(loaded["data"]["inventory"]["coins"]) == 456, "Loaded latest primary save")
	# Corrupt primary file
	var cf := FileAccess.open(sv.save_path, FileAccess.WRITE)
	cf.store_string("{corrupted-json!!")
	cf.close()
	var rec := sv.load_safe()
	_assert(bool(rec["recovered_from_backup"]), "Corrupt primary recovers from backup")
	_assert(int(rec["data"]["inventory"]["coins"]) == 123, "Backup payload preserved accurately")
	# Cleanup test files
	for p in [sv.save_path, sv.backup_path, sv.tmp_path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _test_progression_and_pack_milestone() -> void:
	print("[5/9] Testing progression, idempotent rewards & Level 100 milestone...")
	var prog := ProgressionService.new()
	var inv := Inventory.new()
	var chars := CharacterService.new()
	var cat := ItemCatalog.new()
	var ledger := EntitlementLedger.new()
	var ads := MockAds.new()
	var bill := MockBilling.new()
	var econ := EconomyService.new(inv, chars, cat, ledger, ads, bill)
	var manifest := ChapterManifest.from_dict({"pack_id": "pack_001", "start_level_id": 1, "end_level_id": 100, "next_pack_id": "pack_002", "next_pack_label": "Levels 101–200 — Coming Soon", "chapters": [{"chapter_id": 1, "name": "Clean Lab"}]})

	var r1 := prog.record_clear(1, 5.2, 0, true, 9.0, 100)
	var c1 := econ.grant_level_reward(1, "run_A", bool(r1["is_first_clear"]), 25, 5)
	_assert(c1 == 25 and inv.coins == 25, "First-clear reward granted exactly once (25)")
	# Duplicate call for same level/run must grant ZERO
	var c_dup := econ.grant_level_reward(1, "run_A", true, 25, 5)
	_assert(c_dup == 0 and inv.coins == 25, "Duplicate first-clear/run event cannot double-grant")
	# New run replay grants modest replay bonus only
	var c_rep := econ.grant_level_reward(1, "run_B", false, 25, 5)
	_assert(c_rep == 5 and inv.coins == 30, "Replay run grants replay bonus only (5)")
	_assert(prog.should_show_coming_soon(manifest), "Shows Coming Soon when pack_002 absent")
	prog.record_clear(100, 12.0, 1, true, 15.0, 100)
	_assert(prog.is_pack_milestone_reached(manifest), "Level 100 milestone recognized")
	prog.installed_packs.append("pack_002")
	_assert(not prog.should_show_coming_soon(manifest), "Coming Soon lifts once pack_002 installed")

func _test_characters_and_inventory() -> void:
	print("[6/9] Testing character unlocks, abilities & non-negative inventory...")
	var chars := CharacterService.new()
	var f := FileAccess.open("res://data/characters/characters.json", FileAccess.READ)
	var p := JSON.new()
	p.parse(f.get_as_text())
	f.close()
	chars.load_from_array(p.data)
	_assert(chars.catalog.size() == 6, "6 original characters loaded")
	_assert(chars.is_unlocked("runner"), "Runner unlocked free by default")
	_assert(not chars.is_unlocked("shadow"), "Shadow locked initially")
	var inv := Inventory.new()
	_assert(not inv.spend_coins(999), "Cannot spend below 0 coins")
	_assert(inv.coins == 0, "Coins never go negative")
	_assert(not inv.consume_item("revive", 99), "Cannot consume more items than owned")
	_assert(inv.get_item_qty("revive") >= 0, "Inventory quantity never goes negative")

func _test_mock_ads() -> void:
	print("[7/9] Testing MockAds (double callback, dismiss, no-fill, error, cap, cooldown)...")
	var fake_time := [100.0]
	var inv := Inventory.new()
	inv.items = {"revive": 0}
	var ledger := EntitlementLedger.new()
	var ads := MockAds.new()
	ads.clock_callable = func() -> float: return fake_time[0]
	var _econ := EconomyService.new(inv, CharacterService.new(), ItemCatalog.new(), ledger, ads, MockBilling.new())

	ads.simulated_outcome = MockAds.SimulatedOutcome.DISMISSED_EARLY
	ads.show_rewarded("revive", "revive")
	_assert(inv.get_item_qty("revive") == 0, "Dismissed ad grants 0")

	ads.simulated_outcome = MockAds.SimulatedOutcome.NO_FILL
	ads.show_rewarded("revive", "revive")
	_assert(inv.get_item_qty("revive") == 0, "No-fill ad grants 0")

	ads.simulated_outcome = MockAds.SimulatedOutcome.ERROR
	ads.show_rewarded("revive", "revive")
	_assert(inv.get_item_qty("revive") == 0, "Error ad grants 0")

	ads.simulated_outcome = MockAds.SimulatedOutcome.DOUBLE_CALLBACK
	ads.show_rewarded("revive", "revive")
	_assert(inv.get_item_qty("revive") == 1, "Double earned callback grants EXACTLY ONCE")

	# Cooldown blocks immediate re-show
	ads.simulated_outcome = MockAds.SimulatedOutcome.EARNED
	ads.show_rewarded("revive", "revive")
	_assert(inv.get_item_qty("revive") == 1, "Cooldown blocks back-to-back rewarded revive")

	# Advance past cooldown until session cap of 3
	fake_time[0] += 40.0; ads.show_rewarded("revive", "revive")
	fake_time[0] += 40.0; ads.show_rewarded("revive", "revive")
	fake_time[0] += 40.0; ads.show_rewarded("revive", "revive") # 4th attempt blocked!
	_assert(inv.get_item_qty("revive") == 3, "Session cap enforces max 3 rewarded revives")

func _test_mock_billing() -> void:
	print("[8/9] Testing MockBilling (pending, cancel, error, dup token, ack/consume, restore, revoke)...")
	var inv := Inventory.new()
	var chars := CharacterService.new()
	var ch_f := FileAccess.open("res://data/characters/characters.json", FileAccess.READ)
	var ch_p := JSON.new(); ch_p.parse(ch_f.get_as_text()); ch_f.close()
	chars.load_from_array(ch_p.data)
	var ledger := EntitlementLedger.new()
	var bill := MockBilling.new()
	var _econ := EconomyService.new(inv, chars, ItemCatalog.new(), ledger, MockAds.new(), bill)

	bill.simulated_result = MockBilling.SimulatedResult.PENDING
	bill.launch_purchase("char_shadow")
	_assert(not chars.is_unlocked("shadow"), "PENDING purchase does NOT grant")

	bill.simulated_result = MockBilling.SimulatedResult.CANCELED
	bill.launch_purchase("char_shadow")
	_assert(not chars.is_unlocked("shadow"), "CANCELED purchase does NOT grant")

	bill.simulated_result = MockBilling.SimulatedResult.ERROR
	bill.launch_purchase("char_shadow")
	_assert(not chars.is_unlocked("shadow"), "ERROR purchase does NOT grant")

	bill.simulated_result = MockBilling.SimulatedResult.PURCHASED
	bill.launch_purchase("char_shadow")
	_assert(chars.is_unlocked("shadow"), "Verified durable purchase unlocks Shadow")
	_assert(bill.acknowledged_tokens.size() == 1, "Durable purchase acknowledged")

	# Duplicate token must not double-grant consumables
	var rev_before := inv.get_item_qty("revive")
	bill.simulated_result = MockBilling.SimulatedResult.PURCHASED
	bill.launch_purchase("pack_revive_5")
	_assert(inv.get_item_qty("revive") == rev_before + 5, "Consumable pack grants +5")
	_assert(bill.consumed_tokens.size() == 1, "Consumable purchase consumed")
	bill.simulated_result = MockBilling.SimulatedResult.DUPLICATE_TOKEN
	bill.launch_purchase("pack_revive_5")
	_assert(inv.get_item_qty("revive") == rev_before + 5, "Duplicate purchase token does NOT double-grant")

	# Revocation removes durable entitlement
	bill.simulate_revoke("char_shadow")
	_assert(not chars.is_unlocked("shadow"), "Revoked purchase reconciles & locks Shadow")

func _validate_and_solve_all_100_levels() -> void:
	print("[9/9] Validating & simulating all 100 levels with default Runner...")
	var lm := LevelManager.new()
	var errs := lm.load_pack("res://data/chapters/pack_001.json", "res://data/levels")
	_assert(errs.is_empty(), "Campaign loader reported 0 validation errors (%d found)" % errs.size())
	_assert(lm.get_total_loaded() == 100, "Exactly 100 launch levels loaded (got %d)" % lm.get_total_loaded())

	var sigs := {}
	var verified := []
	for lid in lm.ordered_ids:
		var lv := lm.get_level(lid)
		var sig := lv.get_geometry_signature()
		_assert(not sigs.has(sig), "Level %d has unique geometry signature" % lid)
		sigs[sig] = lid
		var res := _try_solve_level(lv)
		if bool(res["solved"]):
			solved_levels.append(lid)
			verified.append({
				"level_id": lid,
				"name": lv.name,
				"chapter_id": lv.chapter_id,
				"strategy": res["strategy"],
				"solve_time_sec": snappedf(float(res["time"]), 0.01),
				"timer_seconds": lv.timer_seconds,
				"character": "runner",
				"unassisted": true
			})
		else:
			unsolved_levels.append({"id": lid, "name": lv.name, "reason": str(res["reason"])})
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://replay_paths"))
	var vf := FileAccess.open("res://replay_paths/verified_solutions.json", FileAccess.WRITE)
	if vf != null:
		vf.store_string(JSON.stringify(verified, "\t"))
		vf.close()

func _try_solve_level(lv: LevelDefinition) -> Dictionary:
	# Try multiple deterministic Runner timing strategies (zero paid boosts!)
	var strategies := [
		{"name": "direct", "delay": 0.0, "jump_period": 0, "stop_x": -1.0},
		{"name": "delay_0.4", "delay": 0.4, "jump_period": 0, "stop_x": -1.0},
		{"name": "delay_0.8", "delay": 0.8, "jump_period": 0, "stop_x": -1.0},
		{"name": "delay_1.2", "delay": 1.2, "jump_period": 0, "stop_x": -1.0},
		{"name": "delay_1.6", "delay": 1.6, "jump_period": 0, "stop_x": -1.0},
		{"name": "delay_2.0", "delay": 2.0, "jump_period": 0, "stop_x": -1.0},
		{"name": "delay_2.5", "delay": 2.5, "jump_period": 0, "stop_x": -1.0},
		{"name": "hop_0.5", "delay": 0.0, "jump_period": 36, "stop_x": -1.0},
		{"name": "hop_0.8", "delay": 0.5, "jump_period": 42, "stop_x": -1.0},
		{"name": "hop_fast", "delay": 0.2, "jump_period": 26, "stop_x": -1.0},
		{"name": "hop_late", "delay": 1.1, "jump_period": 32, "stop_x": -1.0},
	]
	var last_reason := "timeout"
	for strat in strategies:
		var sess := GameSession.new()
		sess.load_level(lv, CharacterDefinition.new()) # default free Runner!
		var delay_ticks := int(float(strat["delay"]) * 60.0)
		var jp := int(strat["jump_period"])
		var max_ticks := int(lv.timer_seconds * 60.0) + 120
		var stuck_x := sess.player_pos.x
		var stuck_ticks := 0
		for tick in max_ticks:
			var move := 1.0 if tick >= delay_ticks else 0.0
			var jump := false
			if tick >= delay_ticks:
				var probe_x := sess.player_pos.x + GameConstants.PLAYER_WIDTH + 22.0
				var foot_y := sess.player_pos.y + GameConstants.PLAYER_HEIGHT + 6.0
				# Lookahead: jump if ground disappears ahead, wall blocks ahead, or hazard nearby
				var has_ground_ahead := false
				for s in sess.get_solid_rects():
					if s.has_point(Vector2(probe_x, foot_y)) or s.has_point(Vector2(probe_x + 12.0, foot_y)):
						has_ground_ahead = true
						break
				var wall_ahead := false
				for s in sess.get_solid_rects():
					if s.intersects(Rect2(sess.player_pos.x + GameConstants.PLAYER_WIDTH + 1.0, sess.player_pos.y + 8.0, 26.0, GameConstants.PLAYER_HEIGHT - 16.0)):
						wall_ahead = true
						break
				var hazard_ahead := false
				for rt in sess.traps:
					if rt.lethal_now and rt.visible_now:
						var hrect := rt.rect
						if hrect.position.x > sess.player_pos.x - 10.0 and hrect.position.x < sess.player_pos.x + 110.0 and hrect.end.y > sess.player_pos.y:
							hazard_ahead = true
							break
					if rt.def.type == "collapsing_floor" and rt.state == GameConstants.TrapState.TELEGRAPH:
						if rt.rect.intersects(Rect2(sess.player_pos.x, foot_y - 4.0, 48.0, 12.0)):
							jump = true
				var exit_above := (lv.exit_pos.y < sess.player_pos.y + GameConstants.PLAYER_HEIGHT - 20.0) and absf(lv.exit_pos.x - sess.player_pos.x) < 420.0
				if (not has_ground_ahead and sess.on_ground) or wall_ahead or (hazard_ahead and sess.on_ground) or (exit_above and sess.on_ground and tick % 18 == 0):
					jump = true
				if jp > 0 and sess.on_ground and (tick - delay_ticks) % jp == 0:
					jump = true
				if absf(sess.player_pos.x - stuck_x) < 1.5:
					stuck_ticks += 1
					if stuck_ticks > 20 and sess.on_ground:
						jump = true
				else:
					stuck_x = sess.player_pos.x
					stuck_ticks = 0
				# Slow down slightly near blocked exit if gate locked/wait
				if sess.player_pos.x > lv.exit_pos.x + 28.0:
					move = -1.0
			sess.step(GameConstants.PHYSICS_DT, {"move": move, "jump_pressed": jump, "jump_held": jump or (not sess.on_ground and sess.player_vel.y < -120.0)})
			if sess.state == GameConstants.SessionState.CLEAR:
				return {"solved": true, "time": sess.elapsed_time, "strategy": strat["name"]}
			if sess.state == GameConstants.SessionState.DEAD:
				last_reason = sess.last_death_reason + " @ x=%.0f,y=%.0f" % [sess.player_pos.x, sess.player_pos.y]
				break
	return {"solved": false, "reason": last_reason}
