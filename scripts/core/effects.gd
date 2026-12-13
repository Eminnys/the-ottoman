extends Node
## Görsel geri bildirim: darbe kıvılcımı/toz, kısa duraksama (hit-stop), kamera sarsıntısı.

signal camera_shake(strength: float)

var _hitstop_active := false


## Darbe noktasında parçacık çıkarır. Blokta sarı kıvılcım, isabette koyu kırmızı toz.
func hit(position: Vector3, blocked: bool) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 14 if blocked else 18
	p.lifetime = 0.35 if blocked else 0.55
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0 if blocked else 1.2
	p.initial_velocity_max = 4.5 if blocked else 2.6
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.06
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 4
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.35) if blocked else Color(0.55, 0.05, 0.04)
	mesh.material = mat
	p.mesh = mesh
	tree.current_scene.add_child(p)
	p.global_position = position
	p.emitting = true
	p.finished.connect(p.queue_free)
	camera_shake.emit(0.06 if blocked else 0.12)
	_hitstop(0.045 if blocked else 0.06)


func _hitstop(duration: float) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false
