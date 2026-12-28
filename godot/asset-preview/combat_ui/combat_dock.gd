extends Control

signal cast_requested(skill_id: String, cost: int)
signal end_turn_requested

const HERO_DECKS := {
	"hero_001": [
		{"id": "attack", "card_type": "attack", "title": "STRIKE", "cost": 1, "desc": "Deal 6 damage.", "icon": "res://combat_ui/assets/icon_sword_strike.png"},
		{"id": "heavy",  "card_type": "heavy",  "title": "HEAVY",  "cost": 2, "desc": "Deal 9 damage.", "icon": "res://combat_ui/assets/icon_greatsword_heavy.png"},
		{"id": "guard",  "card_type": "guard",  "title": "GUARD",  "cost": 1, "desc": "Allies gain 6 Block.", "icon": "res://combat_ui/assets/icon_shield_guard.png"},
		{"id": "skill",  "card_type": "skill",  "title": "HEAL",   "cost": 1, "desc": "Restore 6 HP to all.", "icon": "res://combat_ui/assets/icon_flask_heal.png"},
	],
	"hero_002": [
		{"id": "lantern",  "card_type": "attack", "title": "LANTERN",  "cost": 1, "desc": "Restore 6 HP to all.", "icon": "res://combat_ui/skills/hero_002_veyra_lantern.png"},
		{"id": "radiance", "card_type": "heavy",  "title": "RADIANCE", "cost": 2, "desc": "5 AoE dmg + 4 heal.", "icon": "res://combat_ui/skills/hero_002_veyra_radiance.png"},
		{"id": "guard",    "card_type": "guard",  "title": "GUARD",    "cost": 1, "desc": "Allies gain 6 Block.", "icon": "res://combat_ui/assets/icon_shield_guard.png"},
		{"id": "skill",    "card_type": "skill",  "title": "HEAL",     "cost": 1, "desc": "Restore 6 HP to all.", "icon": "res://combat_ui/assets/icon_flask_heal.png"},
	],
	"hero_003": [
		{"id": "shot",   "card_type": "attack", "title": "SHOT",   "cost": 1, "desc": "Frost arrow: 6 dmg.", "icon": "res://combat_ui/skills/hero_003_cael_shot.png"},
		{"id": "volley", "card_type": "heavy",  "title": "VOLLEY", "cost": 2, "desc": "5 AoE frost dmg.", "icon": "res://combat_ui/skills/hero_003_cael_volley.png"},
		{"id": "guard",  "card_type": "guard",  "title": "GUARD",  "cost": 1, "desc": "Allies gain 6 Block.", "icon": "res://combat_ui/assets/icon_shield_guard.png"},
		{"id": "skill",  "card_type": "skill",  "title": "HEAL",   "cost": 1, "desc": "Restore 6 HP to all.", "icon": "res://combat_ui/assets/icon_flask_heal.png"},
	],
}

@export var max_mana := 3
@export var current_mana := 3
@export var arc_drop_px := 20.0
@export var outer_tilt_deg := 4.0
@export var inner_tilt_deg := 1.3
@export var card_spacing_px := 233.0
@export var inner_bottom_y := 1832.0
@export var hand_center_x := 540.0

var active_hero_id := "hero_001"
var _cards: Array[Control] = []
var _locked_index := -1
var _hover_index := -1
var _dock_locked := false
var _end_turn_ready := false
var _static_mana_qa := false
var _seal_tween: Tween = null
var _end_turn_pulse_tw: Tween = null
var _end_turn_glow: TextureRect = null

@onready var mana_anchor: Marker2D = $ManaAnchor
@onready var end_turn_anchor: Marker2D = $EndTurnAnchor
@onready var mana_socket: TextureRect = $ManaSocket
@onready var mana_label: Label = $ManaSocket/ManaLabel
@onready var end_turn_seal: TextureButton = $EndTurnSeal
@onready var hand_row: Control = $HandRow


func _ready() -> void:
	for child in hand_row.get_children():
		if child is Control and child.has_method("set_expanded"):
			var idx := _cards.size()
			_cards.append(child)
			child.focus_requested.connect(_on_card_focus_requested.bind(idx))
			child.focus_released.connect(_on_card_focus_released.bind(idx))
			if child.has_signal("card_clicked"):
				child.card_clicked.connect(_on_card_clicked)
	if end_turn_seal:
		end_turn_seal.pivot_offset = end_turn_seal.size * 0.5
		end_turn_seal.pressed.connect(_on_end_turn_pressed)
		_build_end_turn_glow()
	set_turn_state("hero_001", 3, 3, false, false)


func _build_end_turn_glow() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("#FFD86B", 0.78), Color("#FF9E3B", 0.35), Color("#FF9E3B", 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new()
	gt.width = 256
	gt.height = 256
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = grad
	_end_turn_glow = TextureRect.new()
	_end_turn_glow.name = "EndTurnReadyGlow"
	_end_turn_glow.texture = gt
	_end_turn_glow.size = Vector2(236, 236)
	_end_turn_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_turn_glow.visible = false
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_end_turn_glow.material = add_mat
	add_child(_end_turn_glow)
	move_child(_end_turn_glow, end_turn_seal.get_index())


func set_turn_state(hero_id: String, actions_left: int, actions_max: int, end_turn_ready: bool, animate_slide: bool = true) -> void:
	if not HERO_DECKS.has(hero_id):
		hero_id = "hero_001"
	var hero_changed := (hero_id != active_hero_id)
	active_hero_id = hero_id
	max_mana = maxi(1, actions_max)
	current_mana = clampi(actions_left, 0, max_mana)
	_end_turn_ready = end_turn_ready
	_dock_locked = end_turn_ready or (current_mana <= 0)
	_locked_index = -1
	_hover_index = -1

	var deck: Array = HERO_DECKS[hero_id]
	for i in range(_cards.size()):
		var c := _cards[i]
		if i < deck.size():
			var d: Dictionary = deck[i]
			c.visible = true
			c.set_meta("skill_id", str(d["id"]))
			c.card_type = str(d["card_type"])
			c.title = str(d["title"])
			c.cost = int(d["cost"])
			c.description = str(d["desc"])
			var ic_path := str(d.get("icon", ""))
			if not ResourceLoader.exists(ic_path):
				ic_path = str(d.get("fallback", ic_path))
			if ResourceLoader.exists(ic_path):
				c.icon_texture = load(ic_path) as Texture2D
		else:
			c.visible = false

	_apply_layout()
	_sync_mana(true)
	_update_lock_and_end_turn_visuals()

	if animate_slide and (hero_changed or not _dock_locked) and not _dock_locked:
		hand_row.position.y = 30.0
		hand_row.modulate = Color(1.0, 1.0, 1.0, 0.35)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(hand_row, "position:y", 0.0, 0.20)
		tw.tween_property(hand_row, "modulate", Color.WHITE, 0.20)


func set_hero_deck(hero_id: String) -> void:
	set_turn_state(hero_id, current_mana, max_mana, _end_turn_ready, false)


func _update_lock_and_end_turn_visuals() -> void:
	if _dock_locked:
		hand_row.position.y = 0.0
		hand_row.modulate = Color(0.56, 0.60, 0.68, 0.78)
	else:
		hand_row.modulate = Color.WHITE

	if _end_turn_pulse_tw and _end_turn_pulse_tw.is_valid():
		_end_turn_pulse_tw.kill()
		_end_turn_pulse_tw = null

	if end_turn_seal:
		if _end_turn_ready:
			end_turn_seal.modulate = Color(1.22, 1.14, 0.96, 1.0)
			if _end_turn_glow:
				_end_turn_glow.visible = true
				_end_turn_glow.position = end_turn_anchor.position - _end_turn_glow.size * 0.5
				_end_turn_glow.modulate.a = 0.95
			_end_turn_pulse_tw = create_tween().set_loops()
			_end_turn_pulse_tw.tween_property(end_turn_seal, "scale", Vector2(1.09, 1.09), 0.45).set_trans(Tween.TRANS_SINE)
			_end_turn_pulse_tw.parallel().tween_property(_end_turn_glow, "modulate:a", 1.0, 0.45)
			_end_turn_pulse_tw.tween_property(end_turn_seal, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
			_end_turn_pulse_tw.parallel().tween_property(_end_turn_glow, "modulate:a", 0.55, 0.45)
		else:
			end_turn_seal.scale = Vector2.ONE
			end_turn_seal.modulate = Color.WHITE
			if _end_turn_glow:
				_end_turn_glow.visible = false


func _apply_layout() -> void:
	if mana_anchor and mana_socket:
		mana_socket.position = mana_anchor.position - mana_socket.size * 0.5
	if end_turn_anchor and end_turn_seal:
		end_turn_seal.position = end_turn_anchor.position - end_turn_seal.size * 0.5
		end_turn_seal.pivot_offset = end_turn_seal.size * 0.5
	if _end_turn_glow and end_turn_anchor:
		_end_turn_glow.position = end_turn_anchor.position - _end_turn_glow.size * 0.5

	var visible_cards: Array[Control] = []
	for c in _cards:
		if c.visible:
			visible_cards.append(c)

	var count := visible_cards.size()
	var mid_idx := (count - 1) * 0.5
	var spacing := card_spacing_px if count >= 4 else 252.0
	for i in range(count):
		var c := visible_cards[i]
		var offset_i := float(i) - mid_idx
		var cx := hand_center_x + offset_i * spacing
		var is_outer := (count >= 3) and (i == 0 or i == count - 1)
		var bottom_y := inner_bottom_y + (arc_drop_px if is_outer else 0.0)
		var tilt := 0.0
		if count == 4:
			match i:
				0: tilt = -outer_tilt_deg
				1: tilt = -inner_tilt_deg
				2: tilt = inner_tilt_deg
				3: tilt = outer_tilt_deg
		elif count == 3:
			match i:
				0: tilt = -outer_tilt_deg * 0.85
				1: tilt = 0.0
				2: tilt = outer_tilt_deg * 0.85
		elif count == 2:
			tilt = -2.2 if i == 0 else 2.2
			bottom_y = inner_bottom_y + 6.0
		c.pivot_offset = Vector2(107.5, 252.0)
		c.position = Vector2(cx - 107.5, bottom_y - 252.0)
		c.rest_rotation_deg = tilt


func _on_card_clicked(card: Control) -> void:
	if _dock_locked or current_mana <= 0:
		return
	_pulse_mana_socket()
	var sid := str(card.get_meta("skill_id", card.card_type))
	cast_requested.emit(sid, 1)


func _on_end_turn_pressed() -> void:
	play_seal_bounce()
	end_turn_requested.emit()


func play_seal_bounce() -> void:
	if not end_turn_seal:
		return
	if _seal_tween and _seal_tween.is_valid():
		_seal_tween.kill()
	_seal_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_seal_tween.tween_property(end_turn_seal, "scale", Vector2(0.84, 0.84), 0.08)
	_seal_tween.tween_property(end_turn_seal, "scale", Vector2(1.08, 1.08), 0.12)
	_seal_tween.tween_property(end_turn_seal, "scale", Vector2.ONE, 0.12)


func _pulse_mana_socket() -> void:
	if not mana_socket:
		return
	mana_socket.pivot_offset = mana_socket.size * 0.5
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mana_socket, "scale", Vector2(1.12, 1.12), 0.09)
	tw.tween_property(mana_socket, "scale", Vector2.ONE, 0.16)


func toggle_card_focus(idx: int) -> void:
	if _dock_locked or idx < 0 or idx >= _cards.size() or not _cards[idx].visible:
		return
	_locked_index = -1 if _locked_index == idx else idx
	_refresh_cards(false)


func reset_hand() -> void:
	_locked_index = -1
	_hover_index = -1
	_static_mana_qa = false
	_sync_mana(false)
	_refresh_cards(false)


func toggle_mana() -> void:
	if current_mana == max_mana:
		current_mana = 1
		_static_mana_qa = true
	else:
		current_mana = max_mana
		_static_mana_qa = false
	_sync_mana(false)


func set_qa_ui(expanded_idx: int, mana: int) -> void:
	_static_mana_qa = (mana < max_mana)
	current_mana = mana
	_locked_index = expanded_idx
	_hover_index = -1
	_sync_mana(true)
	_refresh_cards(true)


func _sync_mana(instant: bool) -> void:
	if mana_label:
		mana_label.text = "%d/%d" % [current_mana, max_mana]
	for c in _cards:
		if c.visible:
			# Sequential demo mode: every card costs 1 action point so 2-mana cards are never locked out!
			c.is_playable = (current_mana >= 1) and (not _dock_locked)
	_refresh_cards(instant)


func _on_card_focus_requested(_card: Control, idx: int) -> void:
	if _dock_locked or _locked_index != -1:
		return
	_hover_index = idx
	_refresh_cards(false)


func _on_card_focus_released(_card: Control, idx: int) -> void:
	if _dock_locked or _locked_index != -1:
		return
	if _hover_index == idx:
		_hover_index = -1
	_refresh_cards(false)


func _refresh_cards(instant: bool) -> void:
	var active := -1 if _dock_locked else (_locked_index if _locked_index != -1 else _hover_index)
	for i in range(_cards.size()):
		var c := _cards[i]
		if not c.visible:
			continue
		c.set_expanded(i == active, instant)
		c.set_dimmed(active != -1 and i != active, instant)
