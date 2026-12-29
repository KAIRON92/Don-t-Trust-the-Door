class_name Inventory
extends RefCounted

## Non-negative item & cosmetic skin inventory.

signal changed()

var coins: int = 0
var items: Dictionary = {
	"revive": 2,
	"shield": 1,
	"slow_time": 1,
	"hint": 2
}
var owned_skins: Array[String] = ["classic_teal"]
var equipped_skin: String = "classic_teal"

func add_coins(amount: int) -> bool:
	if amount <= 0:
		return false
	coins += amount
	changed.emit()
	return true

func spend_coins(amount: int) -> bool:
	if amount <= 0 or coins < amount:
		return false
	coins -= amount
	changed.emit()
	return true

func get_item_qty(item_id: String) -> int:
	return maxi(0, int(items.get(item_id, 0)))

func add_item(item_id: String, qty: int = 1) -> bool:
	if item_id.is_empty() or qty <= 0:
		return false
	items[item_id] = get_item_qty(item_id) + qty
	changed.emit()
	return true

func consume_item(item_id: String, qty: int = 1) -> bool:
	if item_id.is_empty() or qty <= 0:
		return false
	var current := get_item_qty(item_id)
	if current < qty:
		return false
	items[item_id] = current - qty
	changed.emit()
	return true

func owns_skin(skin_id: String) -> bool:
	return skin_id in owned_skins

func unlock_skin(skin_id: String) -> void:
	if not (skin_id in owned_skins):
		owned_skins.append(skin_id)
		changed.emit()

func revoke_skin(skin_id: String) -> void:
	if skin_id == "classic_teal":
		return
	owned_skins.erase(skin_id)
	if equipped_skin == skin_id:
		equipped_skin = "classic_teal"
	changed.emit()

func equip_skin(skin_id: String) -> bool:
	if not owns_skin(skin_id):
		return false
	equipped_skin = skin_id
	changed.emit()
	return true

func serialize() -> Dictionary:
	return {
		"coins": maxi(0, coins),
		"items": items.duplicate(true),
		"owned_skins": owned_skins.duplicate(),
		"equipped_skin": equipped_skin
	}

func deserialize(data: Dictionary) -> void:
	coins = maxi(0, int(data.get("coins", 0)))
	items = {}
	var raw_items = data.get("items", {})
	if raw_items is Dictionary:
		for k in raw_items.keys():
			items[str(k)] = maxi(0, int(raw_items[k]))
	owned_skins = ["classic_teal"]
	var raw_skins = data.get("owned_skins", [])
	if raw_skins is Array:
		for s in raw_skins:
			var sid := str(s)
			if not sid.is_empty() and not (sid in owned_skins):
				owned_skins.append(sid)
	equipped_skin = str(data.get("equipped_skin", "classic_teal"))
	if not (equipped_skin in owned_skins):
		equipped_skin = "classic_teal"
