extends Node3D
## Ekipman test sahnesi: eşyaları tek tek kuşan/çıkar, animasyonları dene, kamerayı döndür.
##
## Kontroller:
##   Sol panel: eşya düğmeleri (tıkla = kuşan / çıkar), animasyon düğmeleri
##   Sağ fare tuşu + sürükle: kamerayı karakterin etrafında döndür
##   Fare tekerleği: yakınlaş / uzaklaş

const ITEM_DIR := "res://assets/equipment/items/"
const ANIMATIONS: Array[Array] = [
	[&"Idle", "Bekle"],
	[&"Walking_A", "Yürü"],
	[&"Running_A", "Koş"],
	[&"1H_Melee_Attack_Slice_Diagonal", "Kılıç 1"],
	[&"1H_Melee_Attack_Chop", "Kılıç 2"],
	[&"Blocking", "Blok"],
	[&"Dodge_Left", "Kaçın"],
	[&"Hit_A", "Darbe al"],
	[&"Death_A", "Öl"],
	[&"Cheer", "Sevin"],
]

@export var orbit_distance: float = 3.2
@export var orbit_height: float = 1.1

var _yaw: float = 0.35
var _pitch: float = -0.12
var _dragging := false
var _item_buttons: Dictionary[EquipmentItem, Button] = {}

@onready var _humanoid: Humanoid = $Humanoid
@onready var _camera: Camera3D = $Camera3D
@onready var _items_box: VBoxContainer = %Items
@onready var _anims_box: VBoxContainer = %Animations


func _ready() -> void:
	for item in _load_items():
		var button := Button.new()
		button.toggle_mode = true
		button.text = item.display_name
		button.button_pressed = _humanoid.is_equipped(item)
		button.toggled.connect(_on_item_toggled.bind(item))
		_items_box.add_child(button)
		_item_buttons[item] = button
	for pair in ANIMATIONS:
		var button := Button.new()
		button.text = pair[1]
		button.pressed.connect(_humanoid.play.bind(pair[0]))
		_anims_box.add_child(button)
	_humanoid.equipment_changed.connect(_sync_buttons.unbind(1))
	_update_camera()


func _load_items() -> Array[EquipmentItem]:
	var items: Array[EquipmentItem] = []
	for file in ResourceLoader.list_directory(ITEM_DIR):
		if file.ends_with(".tres"):
			var item := load(ITEM_DIR + file) as EquipmentItem
			if item:
				items.append(item)
	items.sort_custom(func(a: EquipmentItem, b: EquipmentItem) -> bool: return a.slot < b.slot)
	return items


func _on_item_toggled(on: bool, item: EquipmentItem) -> void:
	if on:
		_humanoid.equip(item)
	elif _humanoid.is_equipped(item):
		_humanoid.unequip(item.slot)


func _sync_buttons() -> void:
	for item: EquipmentItem in _item_buttons:
		_item_buttons[item].set_pressed_no_signal(_humanoid.is_equipped(item))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			orbit_distance = maxf(1.2, orbit_distance - 0.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			orbit_distance = minf(8.0, orbit_distance + 0.2)
		_update_camera()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.008
		_pitch = clampf(_pitch - mm.relative.y * 0.006, -1.2, 0.6)
		_update_camera()


func _update_camera() -> void:
	var target := Vector3(0, orbit_height, 0)
	var offset := Vector3(0, 0, orbit_distance).rotated(Vector3.RIGHT, _pitch).rotated(Vector3.UP, _yaw)
	_camera.look_at_from_position(target + offset, target)


## Test/ekran görüntüsü için: kamerayı belirli bir açıya getir.
func set_view(yaw: float, pitch: float, distance: float, height: float) -> void:
	_yaw = yaw
	_pitch = pitch
	orbit_distance = distance
	orbit_height = height
	_update_camera()
