extends Node

## Autoload singleton wiring core services, saves, economy, platform ports, and synthesized audio.

var levels: LevelManager = LevelManager.new()
var progression: ProgressionService = ProgressionService.new()
var save_service: SaveService = SaveService.new()
var inventory: Inventory = Inventory.new()
var characters: CharacterService = CharacterService.new()
var catalog: ItemCatalog
var ledger: EntitlementLedger = EntitlementLedger.new()
var ads: MockAds = MockAds.new()
var billing: MockBilling = MockBilling.new()
var economy: EconomyService

var settings: Dictionary = {
	"reduced_motion": false,
	"haptics": true,
	"sfx_volume": 0.75,
	"control_scale": 1.0,
	"control_opacity": 0.85,
	"skip_intro": false
}

var startup_errors: Array[String] = []
var active_level_id: int = 1
var recovered_from_backup: bool = false

var _sfx_bank: Dictionary = {}
var _audio_pool: Array[AudioStreamPlayer] = []
var _audio_idx: int = 0

func _ready() -> void:
	_load_data_catalogs()
	economy = EconomyService.new(inventory, characters, catalog, ledger, ads, billing)
	load_user_save()
	startup_errors = levels.load_pack("res://data/chapters/pack_001.json", "res://data/levels")
	_setup_audio()

func _load_data_catalogs() -> void:
	var chars_arr := _load_json_array("res://data/characters/characters.json")
	characters.load_from_array(chars_arr)
	var cat_dict := _load_json_dict("res://data/items/catalog.json")
	catalog = ItemCatalog.from_dict(cat_dict)

func _setup_audio() -> void:
	_sfx_bank = SfxSynth.build_bank()
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_audio_pool.append(p)

func play_sfx(name: String) -> void:
	var vol := clampf(float(settings.get("sfx_volume", 0.75)), 0.0, 1.0)
	if vol <= 0.01 or not _sfx_bank.has(name) or _audio_pool.is_empty():
		return
	var p := _audio_pool[_audio_idx]
	_audio_idx = (_audio_idx + 1) % _audio_pool.size()
	p.stream = _sfx_bank[name]
	p.volume_db = linear_to_db(vol)
	p.play()

func vibrate_ms(ms: int) -> void:
	if bool(settings.get("haptics", true)) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func load_user_save() -> void:
	var res := save_service.load_safe()
	var data: Dictionary = res["data"]
	recovered_from_backup = bool(res["recovered_from_backup"])
	progression.deserialize(data.get("progression", {}))
	inventory.deserialize(data.get("inventory", {}))
	characters.deserialize(data.get("characters", {}))
	ledger.deserialize(data.get("ledger", {}))
	var saved_settings = data.get("settings", {})
	if saved_settings is Dictionary:
		for k in saved_settings.keys():
			settings[k] = saved_settings[k]
	active_level_id = maxi(1, progression.last_played_level)

func save_user_data() -> bool:
	var payload := {
		"progression": progression.serialize(),
		"inventory": inventory.serialize(),
		"characters": characters.serialize(),
		"ledger": ledger.serialize(),
		"settings": settings.duplicate(true),
		"last_installed_pack": levels.manifest.pack_id if levels.manifest != null else "pack_001"
	}
	return save_service.save_atomic(payload)

func reset_progress() -> void:
	progression = ProgressionService.new()
	inventory = Inventory.new()
	characters.unlocked_ids = ["runner"]
	characters.selected_id = "runner"
	characters.ad_progress = {}
	ledger = EntitlementLedger.new()
	economy = EconomyService.new(inventory, characters, catalog, ledger, ads, billing)
	active_level_id = 1
	save_user_data()

func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var p := JSON.new()
	if p.parse(txt) == OK and p.data is Dictionary:
		return p.data
	return {}

func _load_json_array(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var txt := f.get_as_text()
	f.close()
	var p := JSON.new()
	if p.parse(txt) == OK and p.data is Array:
		return p.data
	return []
