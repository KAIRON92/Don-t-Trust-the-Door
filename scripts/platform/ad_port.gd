class_name AdPort
extends RefCounted

## Abstract interface (port) for rewarded ads (Google AdMob adapter added later).
## Never grants rewards on dismiss/no-fill/error. Normal retry is always free.

signal reward_earned(placement: String, reward_id: String, tx_id: String)
signal ad_closed(placement: String, completed: bool)
signal ad_failed(placement: String, reason: String)

func is_available(_placement: String) -> bool:
	return false

func get_cooldown_remaining() -> float:
	return 0.0

func get_session_remaining() -> int:
	return 0

func preload_ad(_placement: String) -> void:
	pass

func show_rewarded(_placement: String, _reward_id: String) -> void:
	ad_failed.emit(_placement, "not_implemented")
