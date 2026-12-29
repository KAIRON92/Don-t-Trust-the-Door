class_name EntitlementLedger
extends RefCounted

## Idempotent transaction & reward grant ledger.
## Guarantees duplicate ad callbacks, duplicate purchase tokens, and repeated level-clear
## events can NEVER double-grant rewards. Supports refund/revocation reconciliation.

var granted_tx_ids: Dictionary = {} # tx_id -> {source, reward_id, timestamp, revoked}

func has_tx(tx_id: String) -> bool:
	return granted_tx_ids.has(tx_id)

func is_active_tx(tx_id: String) -> bool:
	if not granted_tx_ids.has(tx_id):
		return false
	return not bool(granted_tx_ids[tx_id].get("revoked", false))

func try_record_grant(tx_id: String, source: String, reward_id: String) -> bool:
	if tx_id.is_empty():
		return false
	if granted_tx_ids.has(tx_id):
		return false
	granted_tx_ids[tx_id] = {
		"source": source,
		"reward_id": reward_id,
		"timestamp": Time.get_unix_time_from_system(),
		"revoked": false
	}
	return true

func mark_revoked(tx_id: String) -> bool:
	if not granted_tx_ids.has(tx_id):
		return false
	if bool(granted_tx_ids[tx_id].get("revoked", false)):
		return false
	granted_tx_ids[tx_id]["revoked"] = true
	return true

func serialize() -> Dictionary:
	return granted_tx_ids.duplicate(true)

func deserialize(data: Dictionary) -> void:
	granted_tx_ids = {}
	for k in data.keys():
		var key := str(k)
		var v = data[k]
		if v is Dictionary:
			granted_tx_ids[key] = {
				"source": str(v.get("source", "unknown")),
				"reward_id": str(v.get("reward_id", "")),
				"timestamp": int(v.get("timestamp", 0)),
				"revoked": bool(v.get("revoked", false))
			}
