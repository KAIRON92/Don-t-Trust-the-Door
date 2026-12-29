class_name ChapterManifest
extends Resource

## Data-driven content pack manifest. Never hardcodes total level count to 100.
## Allows packs 101-200+ to unlock cleanly when installed & validated.

@export var pack_id: String = "pack_001"
@export var pack_version: String = "1.0.0"
@export var min_engine_version: String = "4.7"
@export var title: String = "Launch Campaign (Levels 1–100)"
@export var start_level_id: int = 1
@export var end_level_id: int = 100
@export var next_pack_id: String = "pack_002"
@export var next_pack_label: String = "Levels 101–200 — Coming Soon"
@export var chapters: Array = []

static func from_dict(d: Dictionary) -> ChapterManifest:
	var m := ChapterManifest.new()
	m.pack_id = str(d.get("pack_id", "pack_001"))
	m.pack_version = str(d.get("pack_version", "1.0.0"))
	m.min_engine_version = str(d.get("min_engine_version", "4.7"))
	m.title = str(d.get("title", "Campaign"))
	m.start_level_id = int(d.get("start_level_id", 1))
	m.end_level_id = int(d.get("end_level_id", 100))
	m.next_pack_id = str(d.get("next_pack_id", ""))
	m.next_pack_label = str(d.get("next_pack_label", "Coming Soon"))
	m.chapters = d.get("chapters", []).duplicate(true)
	return m

func get_chapter(chapter_id: int) -> Dictionary:
	for ch in chapters:
		if int(ch.get("chapter_id", -1)) == chapter_id:
			return ch
	return chapters[0] if not chapters.is_empty() else {}

func get_total_levels() -> int:
	return maxi(0, end_level_id - start_level_id + 1)

func validate() -> Array[String]:
	var errors: Array[String] = []
	if pack_id.is_empty():
		errors.append("pack_id is empty")
	if start_level_id < 1 or end_level_id < start_level_id:
		errors.append("invalid level id range")
	if chapters.is_empty():
		errors.append("chapters list is empty")
	var seen_ids := {}
	for ch in chapters:
		var cid := int(ch.get("chapter_id", -1))
		if cid < 1:
			errors.append("invalid chapter_id: %s" % str(cid))
		if seen_ids.has(cid):
			errors.append("duplicate chapter_id: %d" % cid)
		seen_ids[cid] = true
		if str(ch.get("name", "")).is_empty():
			errors.append("chapter %d missing name" % cid)
	return errors
