class_name EconomyService
extends RefCounted

## Single source of truth connecting Inventory, CharacterService, ItemCatalog,
## AdPort, BillingPort, and the idempotent EntitlementLedger.

signal economy_event(kind: String, detail: String)
signal reward_granted(reward_id: String, tx_id: String)
signal purchase_status(product_id: String, status: String, detail: String)

var inventory: Inventory
var characters: CharacterService
var catalog: ItemCatalog
var ledger: EntitlementLedger
var ad_port: AdPort
var billing_port: BillingPort

func _init(
	p_inv: Inventory,
	p_chars: CharacterService,
	p_cat: ItemCatalog,
	p_ledger: EntitlementLedger,
	p_ads: AdPort,
	p_billing: BillingPort
) -> void:
	inventory = p_inv
	characters = p_chars
	catalog = p_cat
	ledger = p_ledger
	ad_port = p_ads
	billing_port = p_billing
	ad_port.reward_earned.connect(_on_ad_reward_earned)
	ad_port.ad_closed.connect(_on_ad_closed)
	ad_port.ad_failed.connect(_on_ad_failed)
	billing_port.purchase_verified.connect(_on_purchase_verified)
	billing_port.purchase_pending.connect(_on_purchase_pending)
	billing_port.purchase_canceled.connect(_on_purchase_canceled)
	billing_port.purchase_failed.connect(_on_purchase_failed)
	billing_port.purchase_revoked.connect(_on_purchase_revoked)
	billing_port.restore_completed.connect(_on_restore_completed)

func buy_item_with_coins(item_id: String) -> bool:
	var item := catalog.get_item(item_id)
	if item.is_empty():
		return false
	var cost := int(item.get("coin_cost", 0))
	if cost <= 0:
		return false
	if not inventory.spend_coins(cost):
		economy_event.emit("insufficient_coins", item_id)
		return false
	inventory.add_item(item_id, 1)
	economy_event.emit("item_bought", item_id)
	return true

func buy_skin_with_coins(skin_id: String) -> bool:
	var skin := catalog.get_skin(skin_id)
	if skin.is_empty() or inventory.owns_skin(skin_id):
		return false
	var cost := int(skin.get("coin_cost", 0))
	if cost <= 0 or not inventory.spend_coins(cost):
		economy_event.emit("insufficient_coins", skin_id)
		return false
	inventory.unlock_skin(skin_id)
	inventory.equip_skin(skin_id)
	economy_event.emit("skin_bought", skin_id)
	return true

func buy_character_with_coins(char_id: String) -> bool:
	var ch := characters.get_character(char_id)
	if ch.id != char_id or characters.is_unlocked(char_id):
		return false
	if ch.unlock_coin_cost <= 0:
		return false
	if not inventory.spend_coins(ch.unlock_coin_cost):
		economy_event.emit("insufficient_coins", char_id)
		return false
	characters.unlock(char_id)
	characters.equip(char_id)
	economy_event.emit("character_unlocked", char_id)
	return true

func grant_level_reward(level_id: int, run_id: String, is_first_clear: bool, first_amount: int, replay_amount: int) -> int:
	if is_first_clear:
		var fc_tx := "level_first_clear_%d" % level_id
		if ledger.try_record_grant(fc_tx, "level_first", "coins:%d" % first_amount):
			inventory.add_coins(first_amount)
			reward_granted.emit("coins:%d" % first_amount, fc_tx)
			return first_amount
		return 0
	# Modest replay reward keyed by unique run_id (cannot double-grant on same run)
	var rp_tx := "level_replay_%d_%s" % [level_id, run_id]
	if ledger.try_record_grant(rp_tx, "level_replay", "coins:%d" % replay_amount):
		inventory.add_coins(replay_amount)
		reward_granted.emit("coins:%d" % replay_amount, rp_tx)
		return replay_amount
	return 0

func _on_ad_reward_earned(placement: String, reward_id: String, tx_id: String) -> void:
	if not ledger.try_record_grant(tx_id, "ad_%s" % placement, reward_id):
		economy_event.emit("duplicate_tx_ignored", tx_id)
		return
	if reward_id == "revive":
		inventory.add_item("revive", 1)
	elif reward_id.begins_with("coins:"):
		var amt := int(reward_id.split(":")[1])
		inventory.add_coins(amt)
	elif reward_id.begins_with("char_ad:"):
		var cid := reward_id.split(":")[1]
		characters.increment_ad_progress(cid)
	elif catalog.get_item(reward_id).size() > 0:
		inventory.add_item(reward_id, 1)
	reward_granted.emit(reward_id, tx_id)

func _on_ad_closed(placement: String, completed: bool) -> void:
	if not completed:
		economy_event.emit("ad_dismissed", placement)

func _on_ad_failed(placement: String, reason: String) -> void:
	economy_event.emit("ad_failed", "%s:%s" % [placement, reason])

func _on_purchase_verified(product_id: String, purchase_token: String, is_consumable: bool) -> void:
	if not ledger.try_record_grant(purchase_token, "play_billing", product_id):
		purchase_status.emit(product_id, "duplicate_ignored", purchase_token)
		return
	var granted := _apply_product_entitlement(product_id)
	if granted:
		billing_port.acknowledge_or_consume(purchase_token, is_consumable)
		purchase_status.emit(product_id, "granted", purchase_token)
		reward_granted.emit(product_id, purchase_token)
	else:
		ledger.mark_revoked(purchase_token)
		purchase_status.emit(product_id, "unknown_product", purchase_token)

func _apply_product_entitlement(product_id: String) -> bool:
	match product_id:
		"pack_revive_5":
			return inventory.add_item("revive", 5)
		"pack_shield_5":
			return inventory.add_item("shield", 5)
		"char_shadow":
			characters.unlock("shadow"); return true
		"char_anchor":
			characters.unlock("anchor"); return true
		"char_chrono":
			characters.unlock("chrono"); return true
		"char_scout":
			characters.unlock("scout"); return true
		"char_glide":
			characters.unlock("glide"); return true
		"skin_obsidian":
			inventory.unlock_skin("obsidian"); return true
		"skin_crimson":
			inventory.unlock_skin("crimson"); return true
	return false

func _revoke_product_entitlement(product_id: String) -> void:
	match product_id:
		"char_shadow": characters.revoke("shadow")
		"char_anchor": characters.revoke("anchor")
		"char_chrono": characters.revoke("chrono")
		"char_scout": characters.revoke("scout")
		"char_glide": characters.revoke("glide")
		"skin_obsidian": inventory.revoke_skin("obsidian")
		"skin_crimson": inventory.revoke_skin("crimson")

func _on_purchase_pending(product_id: String) -> void:
	purchase_status.emit(product_id, "pending", "awaiting_confirmation")

func _on_purchase_canceled(product_id: String) -> void:
	purchase_status.emit(product_id, "canceled", "user_canceled")

func _on_purchase_failed(product_id: String, reason: String) -> void:
	purchase_status.emit(product_id, "failed", reason)

func _on_purchase_revoked(product_id: String, purchase_token: String) -> void:
	if ledger.mark_revoked(purchase_token):
		_revoke_product_entitlement(product_id)
		purchase_status.emit(product_id, "revoked", purchase_token)

func _on_restore_completed(verified_products: Array) -> void:
	for entry in verified_products:
		if entry is Dictionary:
			var pid := str(entry.get("product_id", ""))
			var tok := str(entry.get("token", ""))
			if not pid.is_empty() and not tok.is_empty():
				if ledger.try_record_grant(tok, "play_restore", pid):
					_apply_product_entitlement(pid)
	purchase_status.emit("restore", "completed", str(verified_products.size()))
