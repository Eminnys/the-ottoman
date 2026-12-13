class_name Player
extends Fighter
## Oyuncu: üçüncü şahıs kamera, WASD hareket, Shift koşu, sol tık saldırı (kombo), sağ tık blok,
## Boşluk kaçınma, Q hedef kilitleme.

const KEYS := {
	&"ileri": [KEY_W], &"geri": [KEY_S], &"sol": [KEY_A], &"sag": [KEY_D],
	&"kos": [KEY_SHIFT], &"kacin": [KEY_SPACE], &"yuru": [KEY_ALT], &"kilitle": [KEY_Q],
	&"etkiles": [KEY_E], &"envanter": [KEY_I, KEY_TAB], &"emir": [KEY_F],
}

## Savaştan sonra canın yenilenmeye başlaması için geçmesi gereken süre ve hızı.
const REGEN_DELAY := 6.0
const REGEN_PER_SEC := 4.0

## E ile bir şeyle etkileşildiğinde (konuşma, ganimet...) sonucu bildirir.
signal interacted(text: String)
signal inventory_requested
signal order_given(follow: bool)
signal lock_changed(target: Fighter)

var _since_hit := 99.0
var _allies_following := false

@export var mouse_sensitivity: float = 0.0028

var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.32
var _block_held := false
var _shake: float = 0.0
## Girdi kapalıyken (envanter açık, diyalog) oyuncu hareket etmez.
var input_enabled := true

@onready var _pivot: Node3D = $CameraPivot
@onready var _arm: SpringArm3D = $CameraPivot/SpringArm3D


## Seçilen sınıfı, Humanoid hazırlanmadan (çocukların _ready'sinden önce) uygula.
func _enter_tree() -> void:
	var c := GameState.class_data()
	var h: Humanoid = $Humanoid
	h.base_scene = load(c["face"])
	h.starting_equipment = GameState.load_items(c["gear"])
	var inv: Inventory = $Inventory
	inv.items = GameState.load_items(c["bag"])
	max_health = c["hp"]
	attack_speed = c["attack_speed"]
	dodge_cost = c["dodge_cost"]
	display_name = c["name"]


func _ready() -> void:
	super._ready()
	var inv: Inventory = $Inventory
	inv.humanoid = humanoid
	hit_received.connect(func(_d: float, _f: Fighter, _b: bool) -> void: _since_hit = 0.0)
	_register_keys()
	_cam_yaw = rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_pivot.top_level = true  # kamera karakterle birlikte dönmesin
	Effects.camera_shake.connect(func(s: float) -> void: _shake = maxf(_shake, s))


static func _register_keys() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		_cam_yaw -= mm.relative.x * mouse_sensitivity
		_cam_pitch = clampf(_cam_pitch - mm.relative.y * mouse_sensitivity, -1.1, 0.5)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_block_held = event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and event.button_index != MOUSE_BUTTON_MIDDLE:
		var mb := event as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			attack()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_arm.spring_length = maxf(1.6, _arm.spring_length - 0.25)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_arm.spring_length = minf(7.0, _arm.spring_length + 0.25)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		toggle_lock()
	elif event.is_action_pressed(&"kacin") and input_enabled:
		dodge(_move_dir)
	elif event.is_action_pressed(&"kilitle") and input_enabled and is_alive():
		toggle_lock()
	elif event.is_action_pressed(&"etkiles") and input_enabled and is_alive():
		var target := nearest_interactable()
		if target:
			var text := target.interact(self)
			if text != "":
				interacted.emit(text)
	elif event.is_action_pressed(&"envanter") and is_alive():
		inventory_requested.emit()
	elif event.is_action_pressed(&"emir") and is_alive() and input_enabled:
		_allies_following = not _allies_following
		for node in get_tree().get_nodes_in_group(&"fighters"):
			if node is AIFighter and node.team == team:
				node.follow_target = self if _allies_following else null
				if not _allies_following:
					node.home = node.global_position
		order_given.emit(_allies_following)


## Hedef kilitleme: önündeki en yakın düşmana kilitlen / kilidi bırak.
func toggle_lock() -> void:
	if face_target:
		face_target = null
	else:
		face_target = _find_lock_target()
	lock_changed.emit(face_target)


func _find_lock_target() -> Fighter:
	var cam_fwd := Vector3(0, 0, -1).rotated(Vector3.UP, _cam_yaw)
	var best: Fighter = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var f := node as Fighter
		if f.team == team or not f.is_alive():
			continue
		var to := f.global_position - global_position
		to.y = 0
		var d := to.length()
		if d > 16.0:
			continue
		var angle := cam_fwd.angle_to(to.normalized())
		var score := d + angle * 6.0  # ekranın ortasına yakın olanı tercih et
		if score < best_score:
			best = f
			best_score = score
	return best


func nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group(&"interactables"):
		var it := node as Interactable
		var d := global_position.distance_to(it.global_position)
		if d < it.radius and d < best_d and it.can_interact(self):
			best = it
			best_d = d
	return best


func _process(delta: float) -> void:
	# Kilitli hedef ölür ya da uzaklaşırsa sıradakine geç / kilidi bırak
	if face_target and (not is_instance_valid(face_target) or not face_target.is_alive()
			or face_target.global_position.distance_to(global_position) > 20.0):
		face_target = _find_lock_target()
		lock_changed.emit(face_target)
	if face_target:
		var to := face_target.global_position - global_position
		_cam_yaw = lerp_angle(_cam_yaw, atan2(-to.x, -to.z), clampf(delta * 6.0, 0, 1))
	_since_hit += delta
	if _since_hit > REGEN_DELAY and is_alive() and health < max_health:
		health = minf(max_health, health + REGEN_PER_SEC * delta)
		health_changed.emit(health, max_health)
	_pivot.global_position = global_position + Vector3(0, 1.75, 0)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.15
	_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0) + jitter
	_shake = maxf(0.0, _shake - delta * 0.6)


func _decide_movement(_delta: float) -> void:
	blocking = _block_held and input_enabled
	if not input_enabled:
		_move_dir = Vector3.ZERO
		_move_speed = 0.0
		return
	var input := Vector2(
		Input.get_action_strength(&"sag") - Input.get_action_strength(&"sol"),
		Input.get_action_strength(&"geri") - Input.get_action_strength(&"ileri"))
	if input.length() > 1.0:
		input = input.normalized()
	_move_dir = Vector3(input.x, 0, input.y).rotated(Vector3.UP, _cam_yaw)
	if Input.is_action_pressed(&"yuru"):
		_move_speed = walk_speed
	elif Input.is_action_pressed(&"kos"):
		_move_speed = sprint_speed
	else:
		_move_speed = run_speed
	_move_speed *= input.length()


## Blok yaparken kameranın baktığı yöne dön (darbeyi karşılamak için).
func _apply_movement(delta: float) -> void:
	super._apply_movement(delta)
	if blocking and face_target == null:
		rotation.y = lerp_angle(rotation.y, _cam_yaw, clampf(turn_speed * delta, 0, 1))


## Saldırırken kameranın baktığı yöne dön (fareyle nişan alınabilsin).
func attack(target: Fighter = null) -> void:
	if not input_enabled:
		return
	if can_act() and face_target == null:
		rotation.y = _cam_yaw
	super.attack(face_target if target == null else target)
