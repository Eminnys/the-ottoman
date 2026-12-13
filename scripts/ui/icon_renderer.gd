extends Node
## Eşya ikonlarını oyun içinde, eşyanın kendi 3D modelinden render eder ve önbelleğe alır.
## Ayrı bir görünmez SubViewport'ta sırayla çalışır; ikon hazır olunca [signal icon_ready] yayılır.

signal icon_ready(item: EquipmentItem, texture: Texture2D)

const SIZE := 128

var _cache: Dictionary[StringName, Texture2D] = {}
var _queue: Array[EquipmentItem] = []
var _busy := false
var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_viewport.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	_viewport.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.72, 0.68)
	env.environment.ambient_light_energy = 0.9
	_viewport.add_child(env)


## İkon hazırsa hemen döner; değilse null döner ve sıraya alır (hazır olunca sinyal gelir).
func get_icon(item: EquipmentItem) -> Texture2D:
	if _cache.has(item.id):
		return _cache[item.id]
	if not _queue.has(item):
		_queue.append(item)
		_process_queue()
	return null


func _process_queue() -> void:
	if _busy:
		return
	_busy = true
	while not _queue.is_empty():
		var item: EquipmentItem = _queue.pop_front()
		if _cache.has(item.id):
			continue
		var tex := await _render(item)
		_cache[item.id] = tex
		icon_ready.emit(item, tex)
	_busy = false


func _render(item: EquipmentItem) -> Texture2D:
	for c in _stage.get_children():
		c.free()
	var model: Node3D = item.scene.instantiate()
	_stage.add_child(model)
	# Giysi/şapka bir KayKit karakterinin parçasıysa yalnızca o parçayı göster.
	if not item.parts.is_empty() or item.node_name != &"":
		for ba in model.find_children("*", "BoneAttachment3D", true, false):
			if item.node_name == &"" or ba.find_child(String(item.node_name), true, false) == null:
				ba.visible = false
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var keep := item.parts.has(Humanoid._part_name(mi.name)) or mi.name == String(item.node_name)
			if item.node_name != &"" and mi.get_parent() is BoneAttachment3D:
				keep = mi.name == String(item.node_name)
			mi.visible = keep
			if keep and item.texture:
				Humanoid._retexture(mi, item.texture)
	elif item.texture:
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			Humanoid._retexture(mi, item.texture)
	# Giyilen eşyalar iskelet animasyonsuz kalınca dinlenme pozunda görünür; ikon için yeterli.
	var aabb := _world_aabb(model)
	var center := aabb.get_center()
	var size := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	_camera.size = size * 1.15
	var dir := Vector3(0.45, 0.25, 1.0).normalized()
	_camera.look_at_from_position(center + dir * (size * 3.0), center)
	_camera.near = 0.01
	_camera.far = size * 10.0
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _viewport.get_texture().get_image()
	return ImageTexture.create_from_image(img)


func _world_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var box := mi.global_transform * mi.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result
