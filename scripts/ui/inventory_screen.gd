class_name InventoryScreen
extends Control
## Envanter ekranı: solda kuşanılan yuvalar, ortada dönen karakter önizlemesi, sağda çanta.
## Çantadaki eşyaya tıkla = kuşan, yuvaya tıkla = çıkar.

const SLOT_ORDER: Array[EquipmentItem.Slot] = [
	EquipmentItem.Slot.HEAD, EquipmentItem.Slot.BODY, EquipmentItem.Slot.ARMOR,
	EquipmentItem.Slot.LEGS, EquipmentItem.Slot.FEET, EquipmentItem.Slot.MAIN_HAND,
	EquipmentItem.Slot.OFF_HAND,
]
const HUMANOID_SCRIPT := preload("res://scripts/characters/humanoid.gd")

var fighter: Fighter
var inventory: Inventory

var _slot_buttons: Dictionary[EquipmentItem.Slot, Button] = {}
var _bag_grid: GridContainer
var _bag_title: Label
var _stats: Label
var _detail: Label
var _preview: Humanoid
var _preview_root: Node3D


func setup(p_fighter: Fighter, p_inventory: Inventory) -> void:
	fighter = p_fighter
	inventory = p_inventory
	inventory.changed.connect(refresh)
	fighter.humanoid.equipment_changed.connect(refresh.unbind(1))
	IconRenderer.icon_ready.connect(func(_i: EquipmentItem, _t: Texture2D) -> void: refresh())
	refresh()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.03, 0.82)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 80)  # üstteki can barıyla çakışmasın
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var title := Label.new()
	title.text = "Envanter"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.5))
	root.add_child(title)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)

	# Sol: kuşanılanlar
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	left.add_child(_header("Kuşanılanlar"))
	for slot in SLOT_ORDER:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(300, 58)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 48)
		b.pressed.connect(_on_slot_pressed.bind(slot))
		b.mouse_entered.connect(_show_detail.bind(slot, true))
		left.add_child(b)
		_slot_buttons[slot] = b
	row.add_child(left)

	# Orta: önizleme
	var preview_box := SubViewportContainer.new()
	preview_box.stretch = true
	preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_box.custom_minimum_size = Vector2(320, 420)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	preview_box.add_child(vp)
	_build_preview(vp)
	row.add_child(preview_box)

	# Sağ: çanta
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 430
	_bag_title = _header("Çanta")
	right.add_child(_bag_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 5
	_bag_grid.add_theme_constant_override("h_separation", 6)
	_bag_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_bag_grid)
	right.add_child(scroll)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(420, 90)
	_detail.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	right.add_child(_detail)
	row.add_child(right)

	_stats = Label.new()
	_stats.add_theme_font_size_override("font_size", 18)
	root.add_child(_stats)
	var hint := Label.new()
	hint.text = "Çantadaki eşyaya tıkla: kuşan   ·   Yuvaya tıkla: çıkar   ·   I / Tab: kapat"
	hint.add_theme_color_override("font_color", Color(0.7, 0.68, 0.6))
	root.add_child(hint)


func _header(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(0.9, 0.78, 0.5))
	return l


func _build_preview(vp: SubViewport) -> void:
	_preview_root = Node3D.new()
	vp.add_child(_preview_root)
	_preview = HUMANOID_SCRIPT.new()
	_preview.idle_animation = &"Sword_Idle"
	_preview_root.add_child(_preview)
	var cam := Camera3D.new()
	cam.fov = 32
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 4.6), Vector3(0, 0.95, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.65, 0.6)
	vp.add_child(env)


func _process(delta: float) -> void:
	if visible and _preview_root:
		_preview_root.rotate_y(delta * 0.5)


func refresh() -> void:
	if fighter == null or not is_inside_tree():
		return
	# Yuvalar
	for slot in SLOT_ORDER:
		var item := fighter.humanoid.get_equipped(slot)
		var b := _slot_buttons[slot]
		b.text = "  %s:  %s" % [EquipmentItem.slot_name(slot), item.display_name if item else "—"]
		b.icon = IconRenderer.get_icon(item) if item else null
	# Önizleme ekipmanını oyuncununkine eşitle
	if _preview and _preview.skeleton:
		for slot in SLOT_ORDER:
			var want := fighter.humanoid.get_equipped(slot)
			if _preview.get_equipped(slot) != want:
				if want:
					_preview.equip(want)
				else:
					_preview.unequip(slot)
	# Çanta
	for c in _bag_grid.get_children():
		c.queue_free()
	for item in inventory.items:
		var b := Button.new()
		b.custom_minimum_size = Vector2(78, 78)
		b.icon = IconRenderer.get_icon(item)
		b.expand_icon = true
		b.tooltip_text = "%s\n%s" % [item.display_name, item.stats_text()]
		if b.icon == null:
			b.text = item.display_name
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(inventory.equip_from_bag.bind(item))
		b.mouse_entered.connect(_show_item_detail.bind(item))
		_bag_grid.add_child(b)
	_bag_title.text = "Çanta (%d/%d)" % [inventory.items.size(), inventory.capacity]
	_stats.text = "Zırh: %d     Silah hasarı: %d     Can: %d/%d     Akçe: %d" % [
		fighter.total_armor(), fighter.weapon_damage(), fighter.health, fighter.max_health, inventory.akce]


func _on_slot_pressed(slot: EquipmentItem.Slot) -> void:
	inventory.unequip_to_bag(slot)


func _show_detail(slot: EquipmentItem.Slot, _equipped: bool) -> void:
	var item := fighter.humanoid.get_equipped(slot)
	if item:
		_show_item_detail(item)
	else:
		_detail.text = "%s yuvası boş." % EquipmentItem.slot_name(slot)


func _show_item_detail(item: EquipmentItem) -> void:
	_detail.text = "%s\n%s\n%s" % [item.display_name, item.stats_text(), item.description]
