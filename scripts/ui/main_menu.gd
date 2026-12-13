extends Node3D
## Ana menü: ocak başında dört savaşçı; birini seç ve obaya gir.

const GAME_SCENE := "res://scenes/game/oba.tscn"

var _chars: Array[Humanoid] = []
var _cards: Array[Button] = []
var _selected := 0
var _t := 0.0
var _desc: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_stage()
	_build_ui()
	_select(GameState.selected_class)


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.14, 0.18, 0.35)
	sky_mat.sky_horizon_color = Color(0.85, 0.5, 0.3)
	sky_mat.ground_horizon_color = Color(0.4, 0.3, 0.22)
	sky_mat.ground_bottom_color = Color(0.1, 0.08, 0.06)
	sky.sky_material = sky_mat
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.glow_enabled = true
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-18, 140, 0)
	sun.light_color = Color(1.0, 0.7, 0.45)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	add_child(sun)

	# Önden yumuşak dolgu ışığı: ateş ve güneş arkada kaldığı için yüzler karanlık olmasın
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 15, 0)
	fill.light_color = Color(1.0, 0.85, 0.7)
	fill.light_energy = 0.9
	add_child(fill)

	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 9.0
	disc.bottom_radius = 9.0
	disc.height = 0.1
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.32, 0.38, 0.18)
	disc.material = gm
	ground.mesh = disc
	ground.position.y = -0.05
	add_child(ground)

	var fire := Campfire.new()
	fire.position = Vector3(0, 0, -3.4)
	add_child(fire)
	var ocak: Node3D = load("res://assets/props/ocak.glb").instantiate()
	ocak.position = Vector3(0, 0, -3.4)
	add_child(ocak)
	var otag: Node3D = load("res://assets/props/otag.glb").instantiate()
	otag.position = Vector3(-1.5, 0, -6.5)
	add_child(otag)
	var tree: Node3D = load("res://assets/props/agac.glb").instantiate()
	tree.position = Vector3(6.5, 0, -5)
	add_child(tree)

	for i in GameState.CLASSES.size():
		var c: Dictionary = GameState.CLASSES[i]
		var h := Humanoid.new()
		h.base_scene = load(c["face"])
		h.starting_equipment = GameState.load_items(c["gear"])
		h.idle_animation = &"Idle"
		var x := (i - (GameState.CLASSES.size() - 1) * 0.5) * 1.55
		h.position = Vector3(x, 0, -0.6 - absf(x) * 0.25)
		h.rotation.y = -x * 0.12
		add_child(h)
		_chars.append(h)

	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.9, 6.2), Vector3(0, 0.95, -0.5))


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var title := Label.new()
	title.text = "THE OTTOMAN"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.5))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	title.add_theme_constant_override("outline_size", 12)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.position.y = 30
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ui.add_child(title)
	var sub := Label.new()
	sub.text = "Kuruluş · Kayı Obası — savaşçını seç"
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sub.add_theme_constant_override("outline_size", 6)
	sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sub.position.y = 112
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ui.add_child(sub)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.position.y -= 30
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	ui.add_child(bottom)

	_desc = Label.new()
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.add_theme_font_size_override("font_size", 19)
	_desc.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_desc.add_theme_constant_override("outline_size", 6)
	bottom.add_child(_desc)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	bottom.add_child(row)
	for i in GameState.CLASSES.size():
		var b := Button.new()
		b.text = GameState.CLASSES[i]["name"]
		b.custom_minimum_size = Vector2(170, 52)
		b.add_theme_font_size_override("font_size", 22)
		b.toggle_mode = true
		b.mouse_entered.connect(_select.bind(i))
		b.pressed.connect(_select.bind(i))
		row.add_child(b)
		_cards.append(b)

	var start := Button.new()
	start.text = "Obaya Gir  ▶"
	start.custom_minimum_size = Vector2(260, 56)
	start.add_theme_font_size_override("font_size", 24)
	start.pressed.connect(_start)
	var center := CenterContainer.new()
	center.add_child(start)
	bottom.add_child(center)


func _select(i: int) -> void:
	_selected = i
	for k in _cards.size():
		_cards[k].set_pressed_no_signal(k == i)
	var c: Dictionary = GameState.CLASSES[i]
	_desc.text = "%s — %s\nCan %d" % [c["name"], c["desc"], c["hp"]]
	for k in _chars.size():
		if _chars[k].animation_player:
			_chars[k].play(&"Cheer" if k == i else &"Idle", 0.25)


func _process(delta: float) -> void:
	_t += delta
	for k in _chars.size():
		var target_y := 0.12 if k == _selected else 0.0
		_chars[k].position.y = lerpf(_chars[k].position.y, target_y, delta * 6.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match (event as InputEventKey).physical_keycode:
			KEY_LEFT, KEY_A:
				_select(posmod(_selected - 1, _chars.size()))
			KEY_RIGHT, KEY_D:
				_select(posmod(_selected + 1, _chars.size()))
			KEY_ENTER, KEY_SPACE:
				_start()


func _start() -> void:
	GameState.selected_class = _selected
	get_tree().change_scene_to_file(GAME_SCENE)
