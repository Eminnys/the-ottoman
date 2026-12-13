extends Node3D
## Oynanabilir prototip: oyuncu bir grup haydutla savaşır.
##
## Tuşlar: WASD hareket, Shift koşu, Alt yürü, Sol tık saldırı, Boşluk yuvarlan,
##         I ekipman paneli, R yeniden başla, Esc fareyi serbest bırak.

const ENEMY_SCENE: PackedScene = preload("res://scenes/game/enemy.tscn")
const ITEM_DIR := "res://assets/equipment/items/"

@export var enemy_count: int = 3

var _alive_enemies: int = 0
var _item_buttons: Dictionary[EquipmentItem, Button] = {}

@onready var _player: Player = $Player
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _enemy_label: Label = %EnemyLabel
@onready var _message: Label = %Message
@onready var _inventory: PanelContainer = %Inventory
@onready var _items_box: VBoxContainer = %Items


func _ready() -> void:
	_player.health_changed.connect(_on_player_health)
	_player.died.connect(_on_player_died.unbind(1))
	_on_player_health(_player.health, _player.max_health)
	_spawn_enemies()
	_build_inventory()
	_inventory.visible = false
	_message.text = ""


func _spawn_enemies() -> void:
	for i in enemy_count:
		var enemy: Enemy = ENEMY_SCENE.instantiate()
		# Oyuncunun önünde, kayalardan uzak bir sıra halinde
		var x := (float(i) - (enemy_count - 1) * 0.5) * 3.5
		enemy.position = Vector3(x, 0.1, -14.0 - absf(x) * 0.3)
		add_child(enemy)
		enemy.died.connect(_on_enemy_died.unbind(1))
		_alive_enemies += 1
	_update_enemy_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_R:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().reload_current_scene()
			KEY_I:
				_toggle_inventory()
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not _inventory.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _toggle_inventory() -> void:
	_inventory.visible = not _inventory.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _inventory.visible else Input.MOUSE_MODE_CAPTURED
	_sync_inventory()


func _build_inventory() -> void:
	var items: Array[EquipmentItem] = []
	for file in ResourceLoader.list_directory(ITEM_DIR):
		if file.ends_with(".tres"):
			var item := load(ITEM_DIR + file) as EquipmentItem
			if item:
				items.append(item)
	items.sort_custom(func(a: EquipmentItem, b: EquipmentItem) -> bool: return a.slot < b.slot)
	for item in items:
		var button := Button.new()
		button.toggle_mode = true
		button.text = item.display_name
		button.toggled.connect(_on_item_toggled.bind(item))
		_items_box.add_child(button)
		_item_buttons[item] = button
	_player.humanoid.equipment_changed.connect(_sync_inventory.unbind(1))


func _on_item_toggled(on: bool, item: EquipmentItem) -> void:
	if on:
		_player.humanoid.equip(item)
	elif _player.humanoid.is_equipped(item):
		_player.humanoid.unequip(item.slot)


func _sync_inventory() -> void:
	for item: EquipmentItem in _item_buttons:
		_item_buttons[item].set_pressed_no_signal(_player.humanoid.is_equipped(item))


func _on_player_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func _on_player_died() -> void:
	_message.text = "Şehit düştün...\nR ile yeniden başla"


func _on_enemy_died() -> void:
	_alive_enemies -= 1
	_update_enemy_label()
	if _alive_enemies <= 0 and _player.is_alive():
		_message.text = "Zafer!\nR ile yeniden başla"


func _update_enemy_label() -> void:
	_enemy_label.text = "Kalan haydut: %d" % _alive_enemies
