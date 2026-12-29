class_name LevelDefinition
extends Resource

## Data-driven LevelDefinition validated at startup & by campaign validator.

@export var level_id: int = 1
@export var chapter_id: int = 1
@export var pack_id: String = "pack_001"
@export var name: String = "Untitled"
@export var subtitle: String = ""
@export var mechanic_note: String = ""
@export var world_width: float = 1280.0
@export var world_height: float = 720.0
@export var timer_seconds: float = 20.0
@export var ready_countdown: float = 0.0
@export var spawn_point: Vector2 = Vector2(160.0, 540.0)
@export var exit_id: String = "exit_main"
@export var exit_pos: Vector2 = Vector2(1140.0, 540.0)
@export var exit_starts_locked: bool = false
@export var exit_unlock_switch: String = ""
@export var platforms: Array = []
@export var traps: Array = []
@export var checkpoints: Array = []
@export var difficulty: int = 1
@export var reward_coins_first: int = 25
@export var reward_coins_replay: int = 5
@export var medal_gold_time: float = 10.0
@export var friction_mult: float = 1.0
@export var blackout_level: float = 0.0
@export var certified_replay_path: Array = []
@export var unlock_after_level: int = 0
@export var hint_text: String = ""
@export var sign_note: String = ""

static func from_dict(d: Dictionary) -> LevelDefinition:
	var lv := LevelDefinition.new()
	lv.level_id = int(d.get("level_id", 1))
	lv.chapter_id = int(d.get("chapter_id", 1))
	lv.pack_id = str(d.get("pack_id", "pack_001"))
	lv.name = str(d.get("name", "Level %d" % lv.level_id))
	lv.subtitle = str(d.get("subtitle", ""))
	lv.mechanic_note = str(d.get("mechanic_note", ""))
	lv.world_width = float(d.get("world_width", 1280.0))
	lv.world_height = float(d.get("world_height", 720.0))
	lv.timer_seconds = float(d.get("timer_seconds", 20.0))
	lv.ready_countdown = float(d.get("ready_countdown", 0.0))
	var sp: Array = d.get("spawn_point", [160.0, 540.0])
	lv.spawn_point = Vector2(float(sp[0]), float(sp[1]))
	lv.exit_id = str(d.get("exit_id", "exit_main"))
	var ep: Array = d.get("exit_pos", [1140.0, 540.0])
	lv.exit_pos = Vector2(float(ep[0]), float(ep[1]))
	lv.exit_starts_locked = bool(d.get("exit_starts_locked", false))
	lv.exit_unlock_switch = str(d.get("exit_unlock_switch", ""))
	lv.platforms = d.get("platforms", []).duplicate(true)
	lv.traps = d.get("traps", []).duplicate(true)
	lv.checkpoints = d.get("checkpoints", []).duplicate(true)
	lv.difficulty = int(d.get("difficulty", 1))
	lv.reward_coins_first = int(d.get("reward_coins_first", 25))
	lv.reward_coins_replay = int(d.get("reward_coins_replay", 5))
	lv.medal_gold_time = float(d.get("medal_gold_time", maxf(4.0, lv.timer_seconds * 0.55)))
	lv.friction_mult = float(d.get("friction_mult", 1.0))
	lv.blackout_level = float(d.get("blackout_level", 0.0))
	lv.certified_replay_path = d.get("certified_replay_path", []).duplicate(true)
	lv.unlock_after_level = int(d.get("unlock_after_level", maxi(0, lv.level_id - 1)))
	lv.hint_text = str(d.get("hint_text", ""))
	lv.sign_note = str(d.get("sign_note", ""))
	return lv

func validate() -> Array[String]:
	var errors: Array[String] = []
	if level_id < 1:
		errors.append("level_id must be >= 1")
	if chapter_id < 1:
		errors.append("chapter_id must be >= 1")
	if name.is_empty():
		errors.append("level %d missing name" % level_id)
	if timer_seconds <= 1.0 or timer_seconds > 300.0:
		errors.append("level %d invalid timer_seconds: %.2f" % [level_id, timer_seconds])
	if world_width < 640.0 or world_height < 480.0:
		errors.append("level %d invalid world dimensions" % level_id)
	if spawn_point.x < 0.0 or spawn_point.x > world_width or spawn_point.y < 0.0 or spawn_point.y > world_height:
		errors.append("level %d spawn_point out of bounds" % level_id)
	if exit_id.is_empty():
		errors.append("level %d missing exit_id" % level_id)
	if exit_pos.x < 0.0 or exit_pos.x > world_width or exit_pos.y < 0.0 or exit_pos.y > world_height:
		errors.append("level %d exit_pos out of bounds" % level_id)
	if platforms.is_empty():
		errors.append("level %d has no platforms" % level_id)
	var seen_trap_ids := {}
	for t in traps:
		var tid := str(t.get("id", ""))
		if tid.is_empty():
			errors.append("level %d trap missing id" % level_id)
		elif seen_trap_ids.has(tid):
			errors.append("level %d duplicate trap id: %s" % [level_id, tid])
		seen_trap_ids[tid] = true
		var tdef := TrapDefinition.from_dict(t)
		for terr in tdef.validate():
			errors.append("level %d trap %s: %s" % [level_id, tid, terr])
	if reward_coins_first < 0 or reward_coins_replay < 0:
		errors.append("level %d negative reward coins" % level_id)
	return errors

func get_geometry_signature() -> String:
	var parts: Array[String] = []
	for p in platforms:
		parts.append("P:%d,%d,%d,%d" % [int(p.get("x", 0)), int(p.get("y", 0)), int(p.get("w", 0)), int(p.get("h", 0))])
	for t in traps:
		parts.append("T:%s@%d,%d" % [str(t.get("type", "")), int(t.get("x", 0)), int(t.get("y", 0))])
	parts.append("E:%d,%d" % [int(exit_pos.x), int(exit_pos.y)])
	return "|".join(parts)
