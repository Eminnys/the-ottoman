class_name AIFighter
extends Fighter
## Yapay zekâlı savaşçı (haydut ya da obanın alpi).
##
## * Görüş menzilinde rakip yoksa: evinin (home) çevresinde bekler/dolaşır.
## * Rakip görünce kovalar. Hedefe aynı anda en fazla [member max_attackers_per_target]
##   kişi saldırır; sırası gelmeyenler biraz uzakta çevresinde dolaşır (üst üste binmezler).
## * Darbe sonrası bazen geri çekilir, bazen blok yapar.

@export var sight_range: float = 18.0
## Evinden bu kadar uzaklaşınca kovalamayı bırakıp geri döner.
@export var leash_range: float = 35.0
@export var engage_range: float = 1.6
@export var wait_range: float = 3.2
@export var max_attackers_per_target: int = 2
## Saldırılar arasındaki rastgele bekleme (oyuncuya nefes alacak zaman tanır).
@export var think_delay: Vector2 = Vector2(0.7, 1.8)
@export_range(0, 1) var block_chance: float = 0.3
@export_range(0, 1) var dodge_chance: float = 0.15
@export_range(0, 1) var combo_chance: float = 0.35
@export var wander_radius: float = 4.0

var home: Vector3
## Doluysa (ör. oyuncu "peşimden gelin" dediğinde) savaş yokken onu takip eder.
var follow_target: Fighter
var _target: Fighter
var _wait: float = 0.0
var _retarget: float = 0.0
var _orbit_sign: float = 1.0
var _wander_point: Vector3
var _wander_wait: float = 0.0
var _block_time: float = 0.0
var _queue_combo := false
var _reacted_to: int = -1
var _bar: MeshInstance3D


func _ready() -> void:
	super._ready()
	home = global_position
	_wander_point = home
	_orbit_sign = 1.0 if randf() < 0.5 else -1.0
	_bar = _make_health_bar()
	health_changed.connect(_on_health_changed)
	died.connect(func(_f: Fighter) -> void: _bar.get_parent().visible = false)
	hit_received.connect(_on_hit_received)


func _decide_movement(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	_retarget -= delta
	_block_time = maxf(0.0, _block_time - delta)
	blocking = _block_time > 0.0
	if _retarget <= 0.0 or _target == null or not _target.is_alive():
		_target = _find_target()
		_retarget = 0.5
	if _target == null:
		face_target = null
		_idle_behaviour(delta)
		return

	var to := _target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	# Yakındayken hedefe dönük kal: yan/geri adımlarla dolaşır (canlı bir düello görüntüsü)
	face_target = _target if dist < 7.0 else null
	_react_to_attack(dist)
	if state != State.FREE:
		return
	var my_turn := _target.attackers < max_attackers_per_target or _attack_target == _target
	if dist > (engage_range if my_turn else wait_range):
		_move_dir = to
		_move_speed = run_speed if dist > 5.0 else walk_speed
		return
	if not my_turn:
		# Sıra bekle: hedefin çevresinde yavaşça dön
		_move_dir = to.normalized().cross(Vector3.UP) * _orbit_sign + to.normalized() * (dist - wait_range) * 0.5
		_move_speed = walk_speed
		return
	_move_dir = Vector3.ZERO
	_move_speed = 0.0
	if _wait <= 0.0 and can_act() and not blocking:
		rotation.y = atan2(-to.x, -to.z)
		attack(_target)
		# Bazen arka arkaya vur (kombo)
		if randf() < combo_chance:
			_queue_combo = true
		_wait = randf_range(think_delay.x, think_delay.y)


## Hedef saldırıya kalkınca bazen blok yap, bazen geri sıçra.
func _react_to_attack(dist: float) -> void:
	if _target.state != State.ATTACKING or dist > 2.6 or _reacted_to == _target._current_attack_id:
		return
	_reacted_to = _target._current_attack_id
	var r := randf()
	if r < block_chance:
		_block_time = randf_range(0.6, 1.2)
	elif r < block_chance + dodge_chance:
		dodge(-(_target.global_position - global_position))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _queue_combo and state == State.ATTACKING:
		attack(_target)  # saldırı sürerken çağrılınca kombo kuyruğa girer
		_queue_combo = false
	elif state != State.ATTACKING:
		_queue_combo = false


func _idle_behaviour(delta: float) -> void:
	if follow_target and follow_target.is_alive():
		home = follow_target.global_position  # kovalama sınırı da lideri izlesin
		var to_leader := follow_target.global_position - global_position
		to_leader.y = 0
		var d := to_leader.length()
		_move_dir = to_leader if d > 3.0 else Vector3.ZERO
		_move_speed = run_speed if d > 7.0 else walk_speed
		return
	var to_home := home - global_position
	to_home.y = 0
	if to_home.length() > leash_range * 0.5:
		_move_dir = to_home
		_move_speed = run_speed
		return
	_wander_wait -= delta
	var to_point := _wander_point - global_position
	to_point.y = 0
	if to_point.length() < 0.6:
		_move_dir = Vector3.ZERO
		_move_speed = 0.0
		if _wander_wait <= 0.0:
			var a := randf() * TAU
			_wander_point = home + Vector3(cos(a), 0, sin(a)) * randf() * wander_radius
			_wander_wait = randf_range(3.0, 8.0)
	else:
		_move_dir = to_point
		_move_speed = walk_speed


func _find_target() -> Fighter:
	var best: Fighter = null
	var best_d := sight_range
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var f := node as Fighter
		if f.team == team or not f.is_alive():
			continue
		if f.global_position.distance_to(home) > leash_range:
			continue
		var d := global_position.distance_to(f.global_position)
		# Az saldırılan hedefi tercih et (herkes aynı kişiye yığılmasın)
		d += f.attackers * 2.0
		if d < best_d:
			best = f
			best_d = d
	return best


func _on_hit_received(_damage: float, _from: Fighter, blocked: bool) -> void:
	if not blocked and randf() < block_chance:
		_block_time = randf_range(0.8, 1.4)


# --- Can barı ---------------------------------------------------------------

func _make_health_bar() -> MeshInstance3D:
	var root := Node3D.new()
	root.position = Vector3(0, 2.05, 0)
	add_child(root)
	root.add_child(_bar_quad(Color(0.1, 0.1, 0.1, 0.8), 0))
	var color := Color(0.85, 0.15, 0.1) if team != 0 else Color(0.25, 0.75, 0.3)
	var fill := _bar_quad(color, 1)
	root.add_child(fill)
	root.visible = false  # ilk darbeye kadar gizli
	return fill


func _bar_quad(color: Color, priority: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.07)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = priority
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
