class_name LevelManager
extends RefCounted

## Loads & validates ChapterManifest and LevelDefinition JSON files at startup.

var manifest: ChapterManifest
var levels: Dictionary = {} # int level_id -> LevelDefinition
var ordered_ids: Array[int] = []

func load_pack(manifest_path: String = "res://data/chapters/pack_001.json", levels_dir: String = "res://data/levels") -> Array[String]:
	var errors: Array[String] = []
	var m_dict := _load_json_dict(manifest_path)
	if m_dict.is_empty():
		errors.append("Failed to load chapter manifest: %s" % manifest_path)
		return errors
	manifest = ChapterManifest.from_dict(m_dict)
	errors.append_array(manifest.validate())
	levels.clear()
	ordered_ids.clear()
	for lid in range(manifest.start_level_id, manifest.end_level_id + 1):
		var path := "%s/level_%03d.json" % [levels_dir, lid]
		var ld_dict := _load_json_dict(path)
		if ld_dict.is_empty():
			errors.append("Missing level file: %s" % path)
			continue
		var lv := LevelDefinition.from_dict(ld_dict)
		var l_errs := lv.validate()
		if not l_errs.is_empty():
			errors.append_array(l_errs)
		if levels.has(lv.level_id):
			errors.append("Duplicate level_id: %d" % lv.level_id)
		else:
			levels[lv.level_id] = lv
			ordered_ids.append(lv.level_id)
	ordered_ids.sort()
	return errors

func get_level(level_id: int) -> LevelDefinition:
	return levels.get(level_id, null)

func get_chapter_for_level(level_id: int) -> Dictionary:
	var lv := get_level(level_id)
	if lv != null and manifest != null:
		return manifest.get_chapter(lv.chapter_id)
	return manifest.chapters[0] if (manifest != null and not manifest.chapters.is_empty()) else {}

func get_total_loaded() -> int:
	return ordered_ids.size()

func get_max_level_id() -> int:
	return ordered_ids[ordered_ids.size() - 1] if not ordered_ids.is_empty() else 1

func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(txt) != OK:
		return {}
	if not (parser.data is Dictionary):
		return {}
	return parser.data
