class_name TrapDefinition
extends Resource

## Typed configuration for every trap archetype in DON'T TRUST THE DOOR.

const VALID_TYPES := [
	"rising_wall",
	"falling_block",
	"collapsing_floor",
	"vanishing_platform",
	"moving_platform",
	"spikes",
	"conveyor",
	"projectile",
	"laser_beam",
	"pendulum",
	"rolling_block",
	"rotating_gate",
	"switch_plate",
	"wind_zone",
	"decoy_door",
	"exit_gate",
	"crusher",
	"hint_marker"
]

const VALID_TRIGGERS := [
	"always",
	"on_proximity",
	"on_step",
	"on_switch",
	"on_time",
	"on_pass_back",
	"on_trap",
	"on_stand_still",
	"on_approach_exit"
]

var id: String = ""
var type: String = "rising_wall"
var x: float = 0.0
var y: float = 0.0
var w: float = 48.0
var h: float = 48.0
var trigger: String = "on_proximity"
var trigger_rect: Rect2 = Rect2()
var trigger_id: String = "" # linked switch or trap id
var trigger_time: float = 0.0
var telegraph_sec: float = 0.28
var active_sec: float = 1.6
var reset_sec: float = 1.2
var cycle_offset: float = 0.0
var loops: bool = false
var lethal: bool = false
var lethal_side: String = "all" # all, bottom, top, left, right
var solid: bool = true
var speed: float = 280.0
var target_x: float = 0.0
var target_y: float = 0.0
var dx: float = 0.0
var dy: float = -120.0
var direction: int = 1
var hits_to_break: int = 1
var relay_order: int = 0
var targets: Array = []
var label_text: String = ""
var style: String = "default"
var raw: Dictionary = {}

static func from_dict(d: Dictionary) -> TrapDefinition:
	var td := TrapDefinition.new()
	td.raw = d.duplicate(true)
	td.id = str(d.get("id", ""))
	td.type = str(d.get("type", "rising_wall"))
	td.x = float(d.get("x", 0.0))
	td.y = float(d.get("y", 0.0))
	td.w = float(d.get("w", 48.0))
	td.h = float(d.get("h", 48.0))
	td.trigger = str(d.get("trigger", "on_proximity"))
	if d.has("trigger_rect"):
		var tr: Array = d["trigger_rect"]
		if tr.size() == 4:
			td.trigger_rect = Rect2(float(tr[0]), float(tr[1]), float(tr[2]), float(tr[3]))
	td.trigger_id = str(d.get("trigger_id", ""))
	td.trigger_time = float(d.get("trigger_time", 0.0))
	td.telegraph_sec = float(d.get("telegraph_sec", 0.28))
	td.active_sec = float(d.get("active_sec", 1.6))
	td.reset_sec = float(d.get("reset_sec", 1.2))
	td.cycle_offset = float(d.get("cycle_offset", 0.0))
	td.loops = bool(d.get("loops", false))
	td.lethal = bool(d.get("lethal", false))
	td.lethal_side = str(d.get("lethal_side", "all"))
	td.solid = bool(d.get("solid", true))
	td.speed = float(d.get("speed", 280.0))
	td.target_x = float(d.get("target_x", td.x + float(d.get("dx", 0.0))))
	td.target_y = float(d.get("target_y", td.y + float(d.get("dy", -120.0))))
	td.dx = float(d.get("dx", td.target_x - td.x))
	td.dy = float(d.get("dy", td.target_y - td.y))
	td.direction = int(d.get("direction", 1))
	td.hits_to_break = maxi(1, int(d.get("hits_to_break", 1)))
	td.relay_order = int(d.get("relay_order", 0))
	td.targets = d.get("targets", []).duplicate(true)
	td.label_text = str(d.get("label_text", ""))
	td.style = str(d.get("style", "default"))
	return td

func validate() -> Array[String]:
	var errors: Array[String] = []
	if not (type in VALID_TYPES):
		errors.append("unknown trap type: %s" % type)
	if not (trigger in VALID_TRIGGERS):
		errors.append("unknown trigger type: %s" % trigger)
	if w <= 0.0 or h <= 0.0:
		errors.append("invalid dimensions: %.1fx%.1f" % [w, h])
	if telegraph_sec < 0.0 or active_sec < 0.0 or reset_sec < 0.0:
		errors.append("negative phase duration")
	return errors
