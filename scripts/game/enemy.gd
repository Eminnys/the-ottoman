class_name Enemy
extends Fighter
## Basit düşman yapay zekâsı: oyuncuyu görünce kovalar, menzile girince saldırır.

@export var sight_range: float = 18.0
@export var engage_range: float = 1.6
## Saldırılar arasındaki rastgele bekleme (oyuncuya nefes alacak zaman tanır).
@export var think_delay: Vector2 = Vector2(0.6, 1.6)

var _target: Fighter
var _wait: float = 0.0
var _bar: MeshInstance3D


func _ready() -> void:
	super._ready()
	_bar = _make_health_bar()
	health_changed.connect(_on_health_changed)
	died.connect(func(_f: Fighter) -> void: _bar.get_parent().visible = false)


## Başın üstünde, kameraya dönük ince kırmızı bir can barı.
func _make_health_bar() -> MeshInstance3D:
	var root := Node3D.new()
	root.position = Vector3(0, 2.05, 0)
	add_child(root)
	var back := _bar_quad(Color(0.1, 0.1, 0.1, 0.8), 0.0)
	root.add_child(back)
	var fill := _bar_quad(Color(0.85, 0.15, 0.1), 0.001)
	root.add_child(fill)
	root.visible = false  # ilk darbeye kadar gizli
	return fill


func _bar_quad(color: Color, z_bias: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.07)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = 1 if z_bias > 0 else 0
	mat.no_depth_test = true
	quad.material = mat
	mi.mesh = quad
	return mi


func _on_health_changed(current: float, maximum: float) -> void:
	if _bar == null:
		return
	_bar.get_parent().visible = current < maximum and current > 0
	var ratio := clampf(current / maximum, 0.0, 1.0)
	(_bar.mesh as QuadMesh).size.x = 0.7 * ratio
	(_bar.mesh as QuadMesh).center_offset.x = -0.35 * (1.0 - ratio)


func _decide_movement(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if _target == null or not _target.is_alive():
		_target = _find_target()
	if _target == null:
		_move_dir = Vector3.ZERO
		_move_speed = 0.0
		return
	var to := _target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > engage_range:
		_move_dir = to
		_move_speed = run_speed if dist > 4.0 else walk_speed
	else:
		_move_dir = to * 0.001  # sadece hedefe dön
		_move_speed = 0.0
		if _wait <= 0.0 and can_act():
			rotation.y = atan2(-to.x, -to.z)
			attack()
			_wait = randf_range(think_delay.x, think_delay.y)


func _find_target() -> Fighter:
	var best: Fighter = null
	var best_d := sight_range
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var f := node as Fighter
		if f.team == team or not f.is_alive():
			continue
		var d := global_position.distance_to(f.global_position)
		if d < best_d:
			best = f
			best_d = d
	return best
