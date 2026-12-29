class_name ProgressionService
extends RefCounted

## Tracks unlocked levels, best times, deaths, unassisted medals, and pack boundaries.
## Never hardcodes total level count to 100 — reads active ChapterManifest!

var highest_unlocked_level: int = 1
var completed_levels: Dictionary = {} # "level_id" -> {best_time, best_deaths, unassisted, gold, clears}
var total_deaths: int = 0
var fail_counts: Dictionary = {} # "level_id" -> consecutive fails (for optional ghost hint)
var installed_packs: Array[String] = ["pack_001"]
var last_played_level: int = 1

func is_level_unlocked(level_id: int) -> bool:
	return level_id <= highest_unlocked_level

func is_level_completed(level_id: int) -> bool:
	return completed_levels.has(str(level_id))

func get_record(level_id: int) -> Dictionary:
	return completed_levels.get(str(level_id), {})

func get_completed_count() -> int:
	return completed_levels.size()

func get_chapter_completed_count(chapter_start: int, chapter_end: int) -> int:
	var c := 0
	for lid in range(chapter_start, chapter_end + 1):
		if is_level_completed(lid):
			c += 1
	return c

func record_failure(level_id: int) -> int:
	total_deaths += 1
	var key := str(level_id)
	var fc := int(fail_counts.get(key, 0)) + 1
	fail_counts[key] = fc
	return fc

func get_fail_count(level_id: int) -> int:
	return int(fail_counts.get(str(level_id), 0))

func record_clear(
	level_id: int,
	clear_time: float,
	run_deaths: int,
	unassisted: bool,
	gold_threshold: float,
	max_available_level: int
) -> Dictionary:
	var key := str(level_id)
	var is_first := not completed_levels.has(key)
	var prev: Dictionary = completed_levels.get(key, {})
	var best_time := clear_time if prev.is_empty() else minf(float(prev.get("best_time", clear_time)), clear_time)
	var best_deaths := run_deaths if prev.is_empty() else mini(int(prev.get("best_deaths", run_deaths)), run_deaths)
	var was_unassisted := bool(prev.get("unassisted", false)) or unassisted
	var gold := bool(prev.get("gold", false)) or (clear_time <= gold_threshold and unassisted)
	var clears := int(prev.get("clears", 0)) + 1
	completed_levels[key] = {
		"best_time": snappedf(best_time, 0.01),
		"best_deaths": best_deaths,
		"unassisted": was_unassisted,
		"gold": gold,
		"clears": clears
	}
	fail_counts[key] = 0
	last_played_level = mini(level_id + 1, max_available_level)
	if level_id + 1 <= max_available_level and level_id + 1 > highest_unlocked_level:
		highest_unlocked_level = level_id + 1
	return {
		"is_first_clear": is_first,
		"new_best_time": prev.is_empty() or clear_time < float(prev.get("best_time", 9999.0)),
		"gold": gold,
		"no_death": run_deaths == 0,
		"unassisted": unassisted
	}

func should_show_coming_soon(manifest: ChapterManifest) -> bool:
	if manifest.next_pack_id.is_empty():
		return false
	return not (manifest.next_pack_id in installed_packs)

func is_pack_milestone_reached(manifest: ChapterManifest) -> bool:
	return is_level_completed(manifest.end_level_id)

func serialize() -> Dictionary:
	return {
		"highest_unlocked_level": highest_unlocked_level,
		"completed_levels": completed_levels.duplicate(true),
		"total_deaths": total_deaths,
		"fail_counts": fail_counts.duplicate(true),
		"installed_packs": installed_packs.duplicate(),
		"last_played_level": last_played_level
	}

func deserialize(data: Dictionary) -> void:
	highest_unlocked_level = maxi(1, int(data.get("highest_unlocked_level", 1)))
	total_deaths = maxi(0, int(data.get("total_deaths", 0)))
	last_played_level = maxi(1, int(data.get("last_played_level", 1)))
	completed_levels = {}
	var raw_c = data.get("completed_levels", {})
	if raw_c is Dictionary:
		for k in raw_c.keys():
			var v = raw_c[k]
			if v is Dictionary:
				completed_levels[str(k)] = {
					"best_time": maxf(0.0, float(v.get("best_time", 99.0))),
					"best_deaths": maxi(0, int(v.get("best_deaths", 0))),
					"unassisted": bool(v.get("unassisted", false)),
					"gold": bool(v.get("gold", false)),
					"clears": maxi(1, int(v.get("clears", 1)))
				}
	fail_counts = {}
	var raw_f = data.get("fail_counts", {})
	if raw_f is Dictionary:
		for k in raw_f.keys():
			fail_counts[str(k)] = maxi(0, int(raw_f[k]))
	installed_packs = ["pack_001"]
	var raw_p = data.get("installed_packs", [])
	if raw_p is Array:
		for p in raw_p:
			var sp := str(p)
			if not sp.is_empty() and not (sp in installed_packs):
				installed_packs.append(sp)
