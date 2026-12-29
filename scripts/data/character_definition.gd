class_name CharacterDefinition
extends Resource

## Original data-driven minimalist geometric character definitions.

@export var id: String = "runner"
@export var display_name: String = "Runner"
@export var silhouette: String = "square"
@export var body_color: Color = Color("#232326")
@export var accent_color: Color = Color("#2FA69B")
@export var scarf_style: String = "flowing"
@export var ability_id: String = "none"
@export var ability_name: String = "Baseline"
@export var ability_desc: String = "Balanced movement. Every level is solvable with Runner unassisted."
@export var cooldown: float = 0.0
@export var charge_limit: int = 0
@export var unlock_method: String = "free" # free, coins, ad_quota, purchase
@export var unlock_coin_cost: int = 0
@export var unlock_ad_quota: int = 0
@export var play_product_id: String = ""
@export var stat_speed: int = 3
@export var stat_jump: int = 3
@export var stat_utility: int = 2

static func from_dict(d: Dictionary) -> CharacterDefinition:
	var c := CharacterDefinition.new()
	c.id = str(d.get("id", "runner"))
	c.display_name = str(d.get("display_name", "Runner"))
	c.silhouette = str(d.get("silhouette", "square"))
	c.body_color = Color(str(d.get("body_color", "#232326")))
	c.accent_color = Color(str(d.get("accent_color", "#2FA69B")))
	c.scarf_style = str(d.get("scarf_style", "flowing"))
	c.ability_id = str(d.get("ability_id", "none"))
	c.ability_name = str(d.get("ability_name", "Baseline"))
	c.ability_desc = str(d.get("ability_desc", ""))
	c.cooldown = float(d.get("cooldown", 0.0))
	c.charge_limit = int(d.get("charge_limit", 0))
	c.unlock_method = str(d.get("unlock_method", "free"))
	c.unlock_coin_cost = int(d.get("unlock_coin_cost", 0))
	c.unlock_ad_quota = int(d.get("unlock_ad_quota", 0))
	c.play_product_id = str(d.get("play_product_id", ""))
	c.stat_speed = int(d.get("stat_speed", 3))
	c.stat_jump = int(d.get("stat_jump", 3))
	c.stat_utility = int(d.get("stat_utility", 2))
	return c
