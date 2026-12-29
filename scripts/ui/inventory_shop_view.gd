class_name InventoryShopView
extends Control

## Separate tabs: ITEMS, CHARACTERS, SKINS.
## Transparent balance, effect, duration, localized mock Play prices (TEST label),
## optional rewarded ad offer, Restore button. No fake discounts, no loot boxes.

signal back_pressed()
signal open_characters()

var _tab: String = "items"
var _coins_lbl: Label
var _list_box: VBoxContainer
var _status_lbl: Label
var _tab_btns: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_build_ui()
	refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color("#F1EFEA")
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 36
	top.offset_right = -36
	top.offset_top = 22
	top.offset_bottom = 64
	add_child(top)

	var back := Button.new()
	back.text = "←  BACK"
	UiTheme.style_button(back, Color(1, 1, 1, 0.85), GameConstants.COL_TEXT_DARK, Color(0, 0, 0, 0.14), 8, 13)
	back.pressed.connect(func(): GameApp.play_sfx("ui_click"); back_pressed.emit())
	top.add_child(back)

	var title := UiTheme.make_label("INVENTORY  &  SHOP", 20, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	_coins_lbl = UiTheme.make_label("COINS  0", 16, GameConstants.COL_TEXT_DARK, HORIZONTAL_ALIGNMENT_RIGHT)
	_coins_lbl.custom_minimum_size = Vector2(180, 0)
	top.add_child(_coins_lbl)

	# Tabs
	var tabs := HBoxContainer.new()
	tabs.set_anchors_preset(PRESET_TOP_WIDE)
	tabs.offset_left = 36
	tabs.offset_right = -36
	tabs.offset_top = 80
	tabs.offset_bottom = 122
	tabs.add_theme_constant_override("separation", 12)
	add_child(tabs)

	for t in [["items", "ITEMS"], ["characters", "CHARACTERS"], ["skins", "SCARF SKINS"]]:
		var key: String = t[0]
		var btn := Button.new()
		btn.text = t[1]
		btn.custom_minimum_size = Vector2(170, 40)
		btn.pressed.connect(func():
			_tab = key
			_status_lbl.text = ""
			GameApp.play_sfx("ui_click")
			refresh()
		)
		tabs.add_child(btn)
		_tab_btns[key] = btn

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp)

	var restore_btn := Button.new()
	restore_btn.text = "RESTORE PURCHASES (TEST)"
	UiTheme.style_button(restore_btn, Color("#FAF9F6"), GameConstants.COL_TEXT_MUTED, Color(0, 0, 0, 0.12), 8, 12)
	restore_btn.pressed.connect(func():
		GameApp.billing.restore_purchases()
		_status_lbl.text = "Mock restore completed (no live Play Billing configured)."
	)
	tabs.add_child(restore_btn)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	scroll.offset_left = 36
	scroll.offset_right = -36
	scroll.offset_top = 138
	scroll.offset_bottom = -58
	add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_list_box)

	_status_lbl = UiTheme.make_label("", 13, GameConstants.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_status_lbl.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_status_lbl.offset_top = -42
	_status_lbl.offset_bottom = -16
	add_child(_status_lbl)

func refresh() -> void:
	_coins_lbl.text = "COINS  %d" % GameApp.inventory.coins
	for key in _tab_btns.keys():
		var sel: bool = (key == _tab)
		UiTheme.style_button(
			_tab_btns[key],
			GameConstants.COL_PLAYER if sel else Color("#FAF9F6"),
			Color("#F4F2EE") if sel else GameConstants.COL_TEXT_DARK,
			Color(0, 0, 0, 0.12), 8, 13
		)
	for c in _list_box.get_children():
		c.queue_free()

	match _tab:
		"items":
			_populate_items()
		"characters":
			_populate_characters()
		"skins":
			_populate_skins()

	# Honest opt-in test rewarded ad card at bottom
	var ad_card := _make_row_card(
		"Optional Rewarded Ad (Dev Mock)",
		"Earn +50 non-cash coins. Normal retry & all 100 levels remain completely free.",
		"Mock AdMob test mode",
		"+50 COINS (TEST)",
		true,
		func():
			GameApp.ads.simulated_outcome = MockAds.SimulatedOutcome.EARNED
			GameApp.ads.show_rewarded("shop_coins", "coins:50")
			GameApp.save_user_data()
			_status_lbl.text = "Granted +50 test coins via MockAds."
			refresh()
	)
	_list_box.add_child(ad_card)

func _populate_items() -> void:
	for it in GameApp.catalog.get_all_items():
		var iid := str(it["id"])
		var qty := GameApp.inventory.get_item_qty(iid)
		var cost := int(it.get("coin_cost", 0))
		var row := _make_row_card(
			"%s   (Owned: %d)" % [str(it["name"]), qty],
			str(it["effect"]),
			"Duration: %s" % str(it.get("duration", "Instant")),
			"BUY  %d COINS" % cost,
			GameApp.inventory.coins >= cost,
			func():
				if GameApp.economy.buy_item_with_coins(iid):
					GameApp.save_user_data()
					GameApp.play_sfx("ui_click")
					_status_lbl.text = "Purchased 1× %s." % str(it["name"])
				refresh()
		)
		_list_box.add_child(row)

func _populate_characters() -> void:
	for ch in GameApp.characters.catalog:
		var unlocked := GameApp.characters.is_unlocked(ch.id)
		var btn_txt := "SHOWROOM" if unlocked else ("UNLOCK %d COINS" % ch.unlock_coin_cost)
		var can := unlocked or (GameApp.inventory.coins >= ch.unlock_coin_cost)
		var row := _make_row_card(
			"%s   —   %s" % [ch.display_name, "UNLOCKED" if unlocked else "LOCKED"],
			ch.ability_desc,
			"Cooldown: %.1fs  ·  Charges: %d  ·  Optional assist" % [ch.cooldown, ch.charge_limit],
			btn_txt,
			can,
			func():
				if unlocked:
					open_characters.emit()
				elif GameApp.economy.buy_character_with_coins(ch.id):
					GameApp.save_user_data()
					GameApp.play_sfx("exit")
					_status_lbl.text = "Unlocked %s!" % ch.display_name
					refresh()
		)
		_list_box.add_child(row)

func _populate_skins() -> void:
	for sk in GameApp.catalog.get_all_skins():
		var sid := str(sk["id"])
		var owned := GameApp.inventory.owns_skin(sid)
		var equipped := (GameApp.inventory.equipped_skin == sid)
		var cost := int(sk.get("coin_cost", 0))
		var lbl := "EQUIPPED" if equipped else ("EQUIP" if owned else "BUY  %d COINS" % cost)
		var can := (not equipped) and (owned or GameApp.inventory.coins >= cost)
		var row := _make_row_card(
			str(sk["name"]),
			str(sk.get("effect", "Cosmetic scarf accent.")),
			"Color: %s   ·   Cosmetic only" % str(sk.get("accent_color", "#2FA69B")),
			lbl,
			can,
			func():
				if owned:
					GameApp.inventory.equip_skin(sid)
					GameApp.save_user_data()
					_status_lbl.text = "Equipped %s." % str(sk["name"])
				elif GameApp.economy.buy_skin_with_coins(sid):
					GameApp.save_user_data()
					_status_lbl.text = "Unlocked & equipped %s." % str(sk["name"])
				refresh()
		)
		_list_box.add_child(row)

func _make_row_card(title: String, desc: String, meta: String, btn_text: String, enabled: bool, on_click: Callable) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#FAF9F6"), Color(0, 0, 0, 0.08), 12, 1))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	pc.add_child(m)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	m.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	hb.add_child(vb)

	vb.add_child(UiTheme.make_label(title, 16, GameConstants.COL_TEXT_DARK))
	vb.add_child(UiTheme.make_label(desc, 13, GameConstants.COL_TEXT_MUTED))
	vb.add_child(UiTheme.make_label(meta, 12, GameConstants.COL_TEXT_MUTED.lightened(0.15)))

	var btn := Button.new()
	btn.text = btn_text
	btn.disabled = not enabled
	btn.custom_minimum_size = Vector2(180, 42)
	UiTheme.style_button(btn, GameConstants.COL_PLAYER, Color("#F4F2EE"), Color.TRANSPARENT, 8, 13)
	btn.pressed.connect(on_click)
	hb.add_child(btn)
	return pc
