class_name MockBilling
extends BillingPort

## Test/mock billing adapter — simulates Play Billing lifecycle cleanly.
## Disabled for real money; strictly used for MVP verification & unit tests.

enum SimulatedResult {
	PURCHASED,
	PENDING,
	CANCELED,
	ERROR,
	DUPLICATE_TOKEN
}

var simulated_result: SimulatedResult = SimulatedResult.PURCHASED
var mock_prices: Dictionary = {
	"char_shadow": "$1.99 (TEST)",
	"char_anchor": "$1.99 (TEST)",
	"char_chrono": "$2.99 (TEST)",
	"char_scout": "$1.99 (TEST)",
	"char_glide": "$2.99 (TEST)",
	"pack_revive_5": "$0.99 (TEST)",
	"pack_shield_5": "$0.99 (TEST)",
	"skin_obsidian": "$0.99 (TEST)",
	"skin_crimson": "$0.99 (TEST)"
}
var consumables: Array[String] = ["pack_revive_5", "pack_shield_5"]
var owned_durables: Dictionary = {} # product_id -> purchase_token
var acknowledged_tokens: Dictionary = {}
var consumed_tokens: Dictionary = {}
var _token_seq: int = 0
var _last_token: String = ""

func is_live_billing_enabled() -> bool:
	return false

func get_localized_price(product_id: String) -> String:
	return str(mock_prices.get(product_id, "Unavailable"))

func query_product_details(product_ids: Array) -> Dictionary:
	var out := {}
	for pid in product_ids:
		var s := str(pid)
		if mock_prices.has(s):
			out[s] = {"product_id": s, "localized_price": mock_prices[s], "is_test": true}
	return out

func launch_purchase(product_id: String) -> void:
	if not mock_prices.has(product_id):
		purchase_failed.emit(product_id, "unknown_product")
		return
	var is_cons := product_id in consumables
	match simulated_result:
		SimulatedResult.PURCHASED:
			_token_seq += 1
			var token := "mock_tok_%s_%d" % [product_id, _token_seq]
			_last_token = token
			if not is_cons:
				owned_durables[product_id] = token
			purchase_verified.emit(product_id, token, is_cons)
		SimulatedResult.DUPLICATE_TOKEN:
			if _last_token.is_empty():
				_token_seq += 1
				_last_token = "mock_tok_dup_%s_%d" % [product_id, _token_seq]
			purchase_verified.emit(product_id, _last_token, is_cons)
		SimulatedResult.PENDING:
			purchase_pending.emit(product_id)
		SimulatedResult.CANCELED:
			purchase_canceled.emit(product_id)
		SimulatedResult.ERROR:
			purchase_failed.emit(product_id, "billing_error")

func acknowledge_or_consume(purchase_token: String, is_consumable: bool) -> bool:
	if purchase_token.is_empty():
		return false
	if is_consumable:
		consumed_tokens[purchase_token] = true
	else:
		acknowledged_tokens[purchase_token] = true
	return true

func simulate_revoke(product_id: String) -> void:
	if owned_durables.has(product_id):
		var token := str(owned_durables[product_id])
		owned_durables.erase(product_id)
		purchase_revoked.emit(product_id, token)

func restore_purchases() -> void:
	var restored: Array = []
	for pid in owned_durables.keys():
		restored.append({"product_id": pid, "token": owned_durables[pid]})
	restore_completed.emit(restored)
