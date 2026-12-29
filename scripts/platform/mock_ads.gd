class_name MockAds
extends AdPort

## Deterministic mock/test rewarded ad adapter for MVP & automated unit tests.
## Enforces session cap, cooldown, and configurable outcome simulation.
## Production AdMob unit IDs remain disabled until owner approval.

enum SimulatedOutcome {
	EARNED,
	DISMISSED_EARLY,
	NO_FILL,
	ERROR,
	DOUBLE_CALLBACK
}

var simulated_outcome: SimulatedOutcome = SimulatedOutcome.EARNED
var session_revives_used: int = 0
var max_per_session: int = GameConstants.MAX_REWARDED_REVIVES_PER_SESSION
var cooldown_sec: float = GameConstants.REWARDED_AD_COOLDOWN_SEC
var _last_show_time: float = -9999.0
var _preloaded: bool = true
var _tx_seq: int = 0
var clock_callable: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0

func is_available(placement: String) -> bool:
	if not _preloaded:
		return false
	if placement == "revive" and session_revives_used >= max_per_session:
		return false
	if get_cooldown_remaining() > 0.0:
		return false
	return true

func get_cooldown_remaining() -> float:
	var now: float = float(clock_callable.call())
	return maxf(0.0, cooldown_sec - (now - _last_show_time))

func get_session_remaining() -> int:
	return maxi(0, max_per_session - session_revives_used)

func preload_ad(_placement: String) -> void:
	_preloaded = true

func show_rewarded(placement: String, reward_id: String) -> void:
	if not is_available(placement):
		ad_failed.emit(placement, "unavailable_or_cooldown")
		return
	var now: float = float(clock_callable.call())
	match simulated_outcome:
		SimulatedOutcome.EARNED:
			_tx_seq += 1
			var tx := "mock_ad_%s_%d_%d" % [placement, _tx_seq, int(now * 1000.0)]
			if placement == "revive":
				session_revives_used += 1
			_last_show_time = now
			reward_earned.emit(placement, reward_id, tx)
			ad_closed.emit(placement, true)
		SimulatedOutcome.DOUBLE_CALLBACK:
			_tx_seq += 1
			var tx_dup := "mock_ad_dup_%s_%d" % [placement, _tx_seq]
			if placement == "revive":
				session_revives_used += 1
			_last_show_time = now
			# Emit exact same transaction twice — EntitlementLedger MUST grant only once!
			reward_earned.emit(placement, reward_id, tx_dup)
			reward_earned.emit(placement, reward_id, tx_dup)
			ad_closed.emit(placement, true)
		SimulatedOutcome.DISMISSED_EARLY:
			ad_closed.emit(placement, false)
		SimulatedOutcome.NO_FILL:
			ad_failed.emit(placement, "no_fill")
		SimulatedOutcome.ERROR:
			ad_failed.emit(placement, "sdk_error")

func reset_session() -> void:
	session_revives_used = 0
	_last_show_time = -9999.0
