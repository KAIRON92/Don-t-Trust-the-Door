class_name SaveService
extends RefCounted

## Versioned atomic save service with automatic backup & corrupt-save recovery.

var save_path: String = GameConstants.SAVE_PATH
var backup_path: String = GameConstants.SAVE_BACKUP_PATH
var tmp_path: String = GameConstants.SAVE_TMP_PATH

func save_atomic(payload: Dictionary) -> bool:
	var doc := payload.duplicate(true)
	doc["schema_version"] = GameConstants.SAVE_SCHEMA_VERSION
	doc["saved_at"] = Time.get_unix_time_from_system()
	var json_str := JSON.stringify(doc, "\t")
	# 1. Write to temp file first
	var tmp := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp == null:
		return false
	tmp.store_string(json_str)
	tmp.flush()
	tmp.close()
	# 2. Verify temp file parses back cleanly
	var check := _read_json_file(tmp_path)
	if check.is_empty():
		return false
	# 3. Backup existing save if valid
	if FileAccess.file_exists(save_path):
		var cur := _read_json_file(save_path)
		if not cur.is_empty():
			var bk := FileAccess.open(backup_path, FileAccess.WRITE)
			if bk != null:
				bk.store_string(JSON.stringify(cur, "\t"))
				bk.flush()
				bk.close()
	# 4. Atomic swap
	var err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp_path),
		ProjectSettings.globalize_path(save_path)
	)
	if err != OK:
		# Fallback direct write if rename across paths fails on restricted FS
		var out := FileAccess.open(save_path, FileAccess.WRITE)
		if out == null:
			return false
		out.store_string(json_str)
		out.flush()
		out.close()
	return true

func load_safe() -> Dictionary:
	var primary := _read_json_file(save_path)
	if not primary.is_empty() and _is_valid_schema(primary):
		return {"data": _migrate(primary), "recovered_from_backup": false, "fresh": false}
	var backup := _read_json_file(backup_path)
	if not backup.is_empty() and _is_valid_schema(backup):
		return {"data": _migrate(backup), "recovered_from_backup": true, "fresh": false}
	return {"data": default_save_data(), "recovered_from_backup": false, "fresh": true}

func _read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	if txt.strip_edges().is_empty():
		return {}
	var parser := JSON.new()
	if parser.parse(txt) != OK:
		return {}
	if not (parser.data is Dictionary):
		return {}
	return parser.data

func _is_valid_schema(doc: Dictionary) -> bool:
	return doc.has("schema_version") and int(doc["schema_version"]) >= 1

func _migrate(doc: Dictionary) -> Dictionary:
	var out := default_save_data()
	for k in doc.keys():
		out[k] = doc[k]
	out["schema_version"] = GameConstants.SAVE_SCHEMA_VERSION
	return out

static func default_save_data() -> Dictionary:
	return {
		"schema_version": GameConstants.SAVE_SCHEMA_VERSION,
		"player_local_id": "local_%d" % (int(Time.get_unix_time_from_system()) % 100000000),
		"progression": {},
		"inventory": {},
		"characters": {},
		"ledger": {},
		"settings": {
			"reduced_motion": false,
			"haptics": true,
			"sfx_volume": 0.75,
			"control_scale": 1.0,
			"control_opacity": 0.85,
			"skip_intro": false
		},
		"safe_checkpoint": {},
		"last_installed_pack": "pack_001"
	}
