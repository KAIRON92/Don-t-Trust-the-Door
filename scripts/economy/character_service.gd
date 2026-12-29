class_name CharacterService
extends RefCounted

## Manages original geometric character definitions, unlock state, ad-quota progress, and selection.

signal changed()

var catalog: Array[CharacterDefinition] = []
var unlocked_ids: Array[String] = ["runner"]
var selected_id: String = "runner"
var ad_progress: Dictionary = {} # char_id -> watched_count

func load_from_array(arr: Array) -> void:
	catalog.clear()
	for entry in arr:
		if entry is Dictionary:
			catalog.append(CharacterDefinition.from_dict(entry))

func get_character(char_id: String) -> CharacterDefinition:
	for c in catalog:
		if c.id == char_id:
			return c
	return catalog[0] if not catalog.is_empty() else CharacterDefinition.new()

func get_selected() -> CharacterDefinition:
	return get_character(selected_id)

func is_unlocked(char_id: String) -> bool:
	var c := get_character(char_id)
	if c.unlock_method == "free":
		return true
	return char_id in unlocked_ids

func unlock(char_id: String) -> void:
	if not (char_id in unlocked_ids):
		unlocked_ids.append(char_id)
		changed.emit()

func revoke(char_id: String) -> void:
	if char_id == "runner":
		return
	unlocked_ids.erase(char_id)
	if selected_id == char_id:
		selected_id = "runner"
	changed.emit()

func equip(char_id: String) -> bool:
	if not is_unlocked(char_id):
		return false
	selected_id = char_id
	changed.emit()
	return true

func increment_ad_progress(char_id: String) -> bool:
	var c := get_character(char_id)
	if c.unlock_ad_quota <= 0 or is_unlocked(char_id):
		return false
	var count := int(ad_progress.get(char_id, 0)) + 1
	ad_progress[char_id] = count
	if count >= c.unlock_ad_quota:
		unlock(char_id)
		return true
	changed.emit()
	return false

func get_ad_progress(char_id: String) -> int:
	return int(ad_progress.get(char_id, 0))

func serialize() -> Dictionary:
	return {
		"unlocked_ids": unlocked_ids.duplicate(),
		"selected_id": selected_id,
		"ad_progress": ad_progress.duplicate(true)
	}

func deserialize(data: Dictionary) -> void:
	unlocked_ids = ["runner"]
	var raw_u = data.get("unlocked_ids", [])
	if raw_u is Array:
		for id in raw_u:
			var s := str(id)
			if not s.is_empty() and not (s in unlocked_ids):
				unlocked_ids.append(s)
	selected_id = str(data.get("selected_id", "runner"))
	if not is_unlocked(selected_id):
		selected_id = "runner"
	ad_progress = {}
	var raw_p = data.get("ad_progress", {})
	if raw_p is Dictionary:
		for k in raw_p.keys():
			ad_progress[str(k)] = maxi(0, int(raw_p[k]))
