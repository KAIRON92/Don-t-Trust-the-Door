class_name BillingPort
extends RefCounted

## Abstract interface (port) for Google Play Billing.
## Real-money purchases remain disabled until server-side receipt verification is ready.
## UI displays Play-supplied localized prices only — never hardcoded currency amounts.

signal purchase_verified(product_id: String, purchase_token: String, is_consumable: bool)
signal purchase_pending(product_id: String)
signal purchase_failed(product_id: String, reason: String)
signal purchase_canceled(product_id: String)
signal purchase_revoked(product_id: String, purchase_token: String)
signal restore_completed(verified_products: Array)

func is_live_billing_enabled() -> bool:
	return false

func get_localized_price(_product_id: String) -> String:
	return ""

func query_product_details(_product_ids: Array) -> Dictionary:
	return {}

func launch_purchase(_product_id: String) -> void:
	purchase_failed.emit(_product_id, "billing_disabled")

func restore_purchases() -> void:
	restore_completed.emit([])

func acknowledge_or_consume(_purchase_token: String, _is_consumable: bool) -> bool:
	return false
