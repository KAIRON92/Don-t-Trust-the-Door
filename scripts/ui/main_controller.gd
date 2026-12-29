extends Control

## Root scene controller coordinating Intro, Dashboard, Showroom, Level Map,
## Inventory/Shop, and Gameplay screens + Android lifecycle pause handling.

var intro_view: IntroView
var dashboard_view: DashboardView
var showroom_view: CharacterShowroom
var map_view: LevelMapView
var shop_view: InventoryShopView
var gameplay_view: GameplayView

var _current: Control

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	intro_view = IntroView.new()
	dashboard_view = DashboardView.new()
	showroom_view = CharacterShowroom.new()
	map_view = LevelMapView.new()
	shop_view = InventoryShopView.new()
	gameplay_view = GameplayView.new()

	for v in [intro_view, dashboard_view, showroom_view, map_view, shop_view, gameplay_view]:
		v.visible = false
		add_child(v)

	intro_view.intro_finished.connect(func(): _show(dashboard_view))
	dashboard_view.play_pressed.connect(func(lid): _start_level(lid))
	dashboard_view.open_map.connect(func(): _show(map_view))
	dashboard_view.open_characters.connect(func(): _show(showroom_view))
	dashboard_view.open_inventory.connect(func(): _show(shop_view))

	showroom_view.back_pressed.connect(func(): _show(dashboard_view))
	map_view.back_pressed.connect(func(): _show(dashboard_view))
	map_view.level_selected.connect(func(lid): _start_level(lid))
	shop_view.back_pressed.connect(func(): _show(dashboard_view))
	shop_view.open_characters.connect(func(): _show(showroom_view))

	gameplay_view.exit_to_dashboard.connect(func(): _show(dashboard_view))
	gameplay_view.exit_to_map.connect(func(): _show(map_view))
	gameplay_view.load_next_level.connect(func(lid): _start_level(lid))

	_show(intro_view)

func _show(target: Control) -> void:
	for v in [intro_view, dashboard_view, showroom_view, map_view, shop_view, gameplay_view]:
		v.visible = (v == target)
	_current = target
	if target.has_method("refresh"):
		target.call("refresh")

func _start_level(level_id: int) -> void:
	_show(gameplay_view)
	gameplay_view.start_level(level_id)

func _notification(what: int) -> void:
	# Android background / focus loss freezes simulation & timer cleanly
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _current == gameplay_view and gameplay_view.session != null:
			if not (gameplay_view.session.state in [GameConstants.SessionState.DEAD, GameConstants.SessionState.CLEAR, GameConstants.SessionState.PAUSED]):
				gameplay_view.session.set_paused(true)
				gameplay_view._pause_overlay.visible = true
		GameApp.save_user_data()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _current == gameplay_view:
			_show(dashboard_view)
		elif _current != dashboard_view and _current != intro_view:
			_show(dashboard_view)
