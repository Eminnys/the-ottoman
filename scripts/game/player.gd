class_name Player
extends Fighter
## Oyuncu: üçüncü şahıs kamera, WASD hareket, Shift koşu, sol tık saldırı, Boşluk yuvarlanma.

const KEYS := {
	&"ileri": [KEY_W], &"geri": [KEY_S], &"sol": [KEY_A], &"sag": [KEY_D],
	&"kos": [KEY_SHIFT], &"yuvarlan": [KEY_SPACE], &"yuru": [KEY_ALT],
}

@export var mouse_sensitivity: float = 0.0028

var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.25

@onready var _pivot: Node3D = $CameraPivot
@onready var _arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	super._ready()
	_register_keys()
	_cam_yaw = rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_pivot.top_level = true  # kamera karakterle birlikte dönmesin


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
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			attack()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_arm.spring_length = maxf(1.6, _arm.spring_length - 0.25)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_arm.spring_length = minf(7.0, _arm.spring_length + 0.25)
	elif event.is_action_pressed(&"yuvarlan"):
		roll()


func _process(_delta: float) -> void:
	_pivot.global_position = global_position + Vector3(0, 1.55, 0)
	_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0)


func _decide_movement(_delta: float) -> void:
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


## Saldırırken kameranın baktığı yöne dön (fareyle nişan alınabilsin).
func attack() -> void:
	if can_act():
		rotation.y = _cam_yaw
	super.attack()
