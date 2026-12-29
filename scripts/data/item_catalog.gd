class_name ItemCatalog
extends RefCounted

## Data-driven catalog for items, cosmetics, and coin rewards.
## Prices for Play Billing are supplied by the BillingPort (localized), never hardcoded in UI.

var items: Array[Dictionary] = []
var skins: Array[Dictionary] = []

static func from_dict(d: Dictionary) -> ItemCatalog:
	var c := ItemCatalog.new()
	for it in d.get("items", []):
		c.items.append((it as Dictionary).duplicate(true))
	for sk in d.get("skins", []):
		c.skins.append((sk as Dictionary).duplicate(true))
	return c

func get_item(item_id: String) -> Dictionary:
	for it in items:
		if str(it.get("id", "")) == item_id:
			return it
	return {}

func get_skin(skin_id: String) -> Dictionary:
	for sk in skins:
		if str(sk.get("id", "")) == skin_id:
			return sk
	return {}

func get_all_items() -> Array[Dictionary]:
	return items

func get_all_skins() -> Array[Dictionary]:
	return skins
