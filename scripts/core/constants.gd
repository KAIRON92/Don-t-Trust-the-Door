class_name GameConstants
extends RefCounted

## Core virtual viewport & framing
const VIEWPORT_WIDTH := 1280.0
const VIEWPORT_HEIGHT := 720.0
const FLOOR_Y := 540.0
const PHYSICS_DT := 1.0 / 60.0

## Player collision & movement physics (tuned for fixed 60 Hz ticks)
const PLAYER_WIDTH := 24.0
const PLAYER_HEIGHT := 52.0
const MOVE_SPEED := 290.0
const GROUND_ACCEL := 2600.0
const GROUND_DECEL := 3200.0
const AIR_ACCEL := 1800.0
const AIR_DECEL := 600.0
const GRAVITY := 1500.0
const MAX_FALL_SPEED := 860.0
const JUMP_VELOCITY := -570.0
const JUMP_CUT_MULTIPLIER := 0.48
const JUMP_CUT_THRESHOLD := -180.0
const COYOTE_TIME := 0.080
const JUMP_BUFFER_TIME := 0.100
const ICE_FRICTION_MULT := 0.16

## Exit door dimensions
const EXIT_WIDTH := 50.0
const EXIT_HEIGHT := 94.0

## Visual palette defaults (Clean Lab — matches APPROVED_VISUAL_REFERENCE.png)
const COL_BG := Color("#F2F0EC")
const COL_BG_EDGE := Color("#E5E2DC")
const COL_FLOOR_TOP := Color("#9A9894")
const COL_FLOOR_FACE := Color("#85837F")
const COL_FLOOR_SHADOW := Color(0.0, 0.0, 0.0, 0.12)
const COL_PLAYER := Color("#232326")
const COL_SCARF := Color("#2FA69B")
const COL_EXIT_FILL := Color("#B9F23C")
const COL_EXIT_FRAME := Color("#4E8E1E")
const COL_EXIT_GLOW := Color(0.68, 0.96, 0.22, 0.35)
const COL_AMBER := Color("#D86F45")
const COL_DANGER := Color("#C9423A")
const COL_TEXT_DARK := Color("#262629")
const COL_TEXT_MUTED := Color("#6E6C68")

## Rewarded ad safety limits
const MAX_REWARDED_REVIVES_PER_SESSION := 3
const REWARDED_AD_COOLDOWN_SEC := 30.0
const HINT_FAIL_THRESHOLD := 3

## Save schema
const SAVE_SCHEMA_VERSION := 1
const SAVE_PATH := "user://save_data.json"
const SAVE_BACKUP_PATH := "user://save_data.bak.json"
const SAVE_TMP_PATH := "user://save_data.tmp.json"

## Explicit player / session state machine
enum SessionState {
	IDLE,
	RUN,
	JUMP,
	FALL,
	DEAD,
	REVIVE,
	CLEAR,
	PAUSED
}

## Explicit trap state machine
enum TrapState {
	DORMANT,
	TRIGGERED,
	TELEGRAPH,
	ACTIVE,
	RESET
}

## Supported screen identifiers
enum ScreenId {
	INTRO,
	DASHBOARD,
	CHARACTERS,
	LEVEL_MAP,
	GAMEPLAY,
	INVENTORY
}

static func format_time(seconds: float) -> String:
	var s := maxf(0.0, seconds)
	var mins := int(s) / 60
	var secs := int(s) % 60
	return "%02d:%02d" % [mins, secs]

static func format_time_precise(seconds: float) -> String:
	var s := maxf(0.0, seconds)
	var mins := int(s) / 60
	var rem := s - float(mins * 60)
	return "%02d:%05.2f" % [mins, rem]
