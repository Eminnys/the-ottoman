class_name Wanderer
extends Node3D
## Hayvanlar için basit dolaşma: alanın içinde rastgele noktaya yavaşça yürür, bekler, otlar.

@export var area_center: Vector3
@export var area_radius: float = 6.0
@export var speed: float = 0.5

var _target: Vector3
var _wait := 0.0
var _t := randf() * 10.0


func _ready() -> void:
	_target = global_position


func _process(delta: float) -> void:
	_t += delta
	var to := _target - global_position
	to.y = 0
	if to.length() < 0.2:
		_wait -= delta
		# Otlarken başını hafifçe sallar
		rotation.x = sin(_t * 2.0) * 0.04
		if _wait <= 0:
			var a := randf() * TAU
			_target = area_center + Vector3(cos(a), 0, sin(a)) * randf() * area_radius
			_wait = randf_range(2.0, 7.0)
		return
	var dir := to.normalized()
	global_position += dir * speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 3.0)
	position.y = absf(sin(_t * 8.0)) * 0.03  # yürürken hafif zıplama
