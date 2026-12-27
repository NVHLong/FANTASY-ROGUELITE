extends Control

@export var max_mana := 3
@export var current_mana := 3
@export var arc_drop_px := 20.0
@export var outer_tilt_deg := 4.0
@export var inner_tilt_deg := 1.3
@export var card_spacing_px := 233.0
@export var inner_bottom_y := 1848.0
@export var hand_center_x := 540.0

var _cards: Array[Control] = []
var _locked_index := -1
var _hover_index := -1

@onready var card_row_anchor: Marker2D = $CardRowAnchor
@onready var mana_anchor: Marker2D = $ManaAnchor
@onready var end_turn_anchor: Marker2D = $EndTurnAnchor
@onready var mana_socket: TextureRect = $ManaSocket
@onready var mana_label: Label = $ManaSocket/ManaLabel
@onready var end_turn_seal: TextureButton = $EndTurnSeal
@onready var hand_row: Control = $HandRow
@onready var status_hint: Label = $PreviewHeader


func _ready() -> void:
	for child in hand_row.get_children():
		if child is Control and child.has_method("set_expanded"):
			var idx := _cards.size()
			_cards.append(child)
			child.focus_requested.connect(_on_card_focus_requested.bind(idx))
			child.focus_released.connect(_on_card_focus_released.bind(idx))
	_apply_anchors()
	_sync_mana(true)


func _apply_anchors() -> void:
	if mana_anchor and mana_socket:
		mana_socket.position = mana_anchor.position - mana_socket.size * 0.5
	if end_turn_anchor and end_turn_seal:
		end_turn_seal.position = end_turn_anchor.position - end_turn_seal.size * 0.5

	# Rainbow arch ("cau vong") fan centered on hand_center_x (540)
	var count := _cards.size()
	var mid_idx := (count - 1) * 0.5
	for i in range(count):
		var c := _cards[i]
		var offset_i := float(i) - mid_idx
		var cx := hand_center_x + offset_i * card_spacing_px
		var is_outer := (i == 0 or i == count - 1)
		var bottom_y := inner_bottom_y + (arc_drop_px if is_outer else 0.0)
		var tilt := 0.0
		if count == 4:
			match i:
				0: tilt = -outer_tilt_deg
				1: tilt = -inner_tilt_deg
				2: tilt = inner_tilt_deg
				3: tilt = outer_tilt_deg
		else:
			tilt = signf(offset_i) * lerpf(inner_tilt_deg, outer_tilt_deg, absf(offset_i) / maxf(1.0, mid_idx))
		c.pivot_offset = Vector2(107.5, 252.0)
		c.position = Vector2(cx - 107.5, bottom_y - 252.0)
		c.rest_rotation_deg = tilt


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			match k.keycode:
				KEY_1:
					_toggle_lock(0)
				KEY_2:
					_toggle_lock(1)
				KEY_3:
					_toggle_lock(2)
				KEY_4:
					_toggle_lock(3)
				KEY_C:
					current_mana = 1 if current_mana == max_mana else max_mana
					_sync_mana(false)
				KEY_R:
					_locked_index = -1
					_hover_index = -1
					current_mana = max_mana
					_sync_mana(false)
					_refresh_cards(false)


func set_qa_state(expanded_idx: int, mana: int, tilted_linear: bool = true) -> void:
	current_mana = mana
	_locked_index = expanded_idx
	_hover_index = -1
	for c in _cards:
		c.tilted_linear_filter = tilted_linear
	_sync_mana(true)
	_refresh_cards(true)


func _sync_mana(instant: bool) -> void:
	if mana_label:
		mana_label.text = "%d/%d" % [current_mana, max_mana]
	for c in _cards:
		c.is_playable = (c.cost <= current_mana)
	_refresh_cards(instant)


func _toggle_lock(idx: int) -> void:
	_locked_index = -1 if _locked_index == idx else idx
	_refresh_cards(false)


func _on_card_focus_requested(_card: Control, idx: int) -> void:
	if _locked_index != -1:
		return
	_hover_index = idx
	_refresh_cards(false)


func _on_card_focus_released(_card: Control, idx: int) -> void:
	if _locked_index != -1:
		return
	if _hover_index == idx:
		_hover_index = -1
	_refresh_cards(false)


func _refresh_cards(instant: bool) -> void:
	var active := _locked_index if _locked_index != -1 else _hover_index
	for i in range(_cards.size()):
		var c := _cards[i]
		c.set_expanded(i == active, instant)
		c.set_dimmed(active != -1 and i != active, instant)
	if status_hint:
		var state_txt := "ARCH COMPACT HAND" if active == -1 else ("CARD %d EXPANDED (0 deg)" % [active + 1])
		status_hint.text = "COMBAT UI DIRECTION A  |  %s  |  MANA %d/%d  |  [1-4] Expand  [C] Mana  [R] Reset" % [state_txt, current_mana, max_mana]
