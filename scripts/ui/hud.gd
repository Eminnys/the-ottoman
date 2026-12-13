class_name HUD
extends CanvasLayer
## Oyun arayüzü: can barı, akçe, görev, etkileşim ipucu, mesaj günlüğü, konuşma altyazısı,
## envanter ekranı (I / Tab).

var player: Player
var inventory: Inventory

var _health: ProgressBar
var _health_text: Label
var _stamina: ProgressBar
var _lock_marker: Label
var _akce: Label
var _objective: Label
var _prompt: Label
var _speech: Label
var _speech_time := 0.0
var _log: VBoxContainer
var _center: Label
var _inventory_screen: InventoryScreen


func setup(p_player: Player) -> void:
	player = p_player
	inventory = player.get_node("Inventory")
	player.health_changed.connect(_on_health)
	player.stamina_changed.connect(func(c: float, m: float) -> void:
		_stamina.max_value = m
		_stamina.value = c)
	inventory.changed.connect(_on_inventory_changed)
	_on_health(player.health, player.max_health)
	_on_inventory_changed()
	_inventory_screen.setup(player, inventory)


func _ready() -> void:
	layer = 5
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(20, 18)
	add_child(top_left)
	var bar_box := Control.new()
	bar_box.custom_minimum_size = Vector2(320, 26)
	top_left.add_child(bar_box)
	_health = ProgressBar.new()
	_health.size = Vector2(320, 26)
	_health.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.72, 0.12, 0.1)
	fill.set_corner_radius_all(3)
	_health.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.08, 0.06, 0.75)
	bg.set_corner_radius_all(3)
	_health.add_theme_stylebox_override("background", bg)
	bar_box.add_child(_health)
	_health_text = _outlined_label(16)
	_health_text.position = Vector2(8, 1)
	bar_box.add_child(_health_text)
	_stamina = ProgressBar.new()
	_stamina.custom_minimum_size = Vector2(320, 10)
	_stamina.show_percentage = false
	_stamina.value = 100
	var sfill := StyleBoxFlat.new()
	sfill.bg_color = Color(0.85, 0.75, 0.25)
	sfill.set_corner_radius_all(2)
	_stamina.add_theme_stylebox_override("fill", sfill)
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.1, 0.08, 0.06, 0.6)
	_stamina.add_theme_stylebox_override("background", sbg)
	top_left.add_child(_stamina)
	_akce = _outlined_label(18)
	_akce.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	top_left.add_child(_akce)

	_objective = _outlined_label(18)
	_objective.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_objective.position = Vector2(-520, 18)
	_objective.size = Vector2(500, 80)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_objective)

	_prompt = _outlined_label(22)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-300, 90)
	_prompt.size = Vector2(600, 40)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prompt)

	_speech = _outlined_label(22)
	_speech.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speech.position = Vector2(-500, -150)
	_speech.size = Vector2(1000, 80)
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	add_child(_speech)

	_log = VBoxContainer.new()
	_log.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_log.position = Vector2(20, -230)
	_log.size = Vector2(600, 180)
	_log.alignment = BoxContainer.ALIGNMENT_END
	add_child(_log)

	_center = _outlined_label(44)
	_center.set_anchors_preset(Control.PRESET_CENTER)
	_center.position = Vector2(-400, -140)
	_center.size = Vector2(800, 120)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_center)

	var help := _outlined_label(14)
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.position = Vector2(20, -30)
	help.text = "WASD hareket · Fare kamera · Sol tık saldır (art arda: kombo) · Sağ tık blok · Boşluk kaçın · Q kilitlen · Shift koş · E etkileş · I envanter · F alpler peşimden · R yeniden başla · M menü"
	help.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75, 0.85))
	add_child(help)

	_lock_marker = _outlined_label(28)
	_lock_marker.text = "◆"
	_lock_marker.add_theme_color_override("font_color", Color(1, 0.35, 0.25))
	_lock_marker.visible = false
	add_child(_lock_marker)

	_inventory_screen = InventoryScreen.new()
	_inventory_screen.visible = false
	add_child(_inventory_screen)


func _outlined_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _process(delta: float) -> void:
	if _speech_time > 0:
		_speech_time -= delta
		if _speech_time <= 0:
			_speech.text = ""
	if player:
		var cam := get_viewport().get_camera_3d()
		var locked := player.face_target
		if locked and is_instance_valid(locked) and cam:
			var p := locked.global_position + Vector3(0, 2.25, 0)
			_lock_marker.visible = not cam.is_position_behind(p)
			_lock_marker.position = cam.unproject_position(p) - Vector2(9, 18)
		else:
			_lock_marker.visible = false
		var target := player.nearest_interactable()
		_prompt.text = "[E] %s" % target.prompt if target and not _inventory_screen.visible else ""


func is_inventory_open() -> bool:
	return _inventory_screen.visible


func toggle_inventory() -> void:
	_inventory_screen.visible = not _inventory_screen.visible
	if _inventory_screen.visible:
		_inventory_screen.refresh()
	player.input_enabled = not _inventory_screen.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _inventory_screen.visible else Input.MOUSE_MODE_CAPTURED


func set_objective(text: String) -> void:
	_objective.text = text


func say(text: String, seconds: float = 5.0) -> void:
	_speech.text = text
	_speech_time = seconds


func show_center(text: String) -> void:
	_center.text = text


func log_message(text: String, color: Color = Color(0.95, 0.92, 0.85)) -> void:
	var l := _outlined_label(17)
	l.text = text
	l.add_theme_color_override("font_color", color)
	_log.add_child(l)
	while _log.get_child_count() > 6:
		_log.get_child(0).free()
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.5)
	tw.tween_callback(l.queue_free)


func _on_health(current: float, maximum: float) -> void:
	_health.max_value = maximum
	_health.value = current
	_health_text.text = "Can  %d / %d" % [current, maximum]


func _on_inventory_changed() -> void:
	_akce.text = "%d akçe" % inventory.akce
