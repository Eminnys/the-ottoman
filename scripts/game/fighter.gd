class_name Fighter
extends CharacterBody3D
## Oyuncu ve düşmanların ortak savaşçı temeli: can, saldırı, darbe alma, ölüm, animasyon durumu.
## Hareket kararını alt sınıf verir (oyuncu girdisi ya da yapay zekâ): [method _decide_movement].

signal health_changed(current: float, maximum: float)
signal died(fighter: Fighter)

enum State { FREE, ATTACKING, STAGGERED, ROLLING, DEAD }

@export var team: int = 0
@export var max_health: float = 100.0
@export var walk_speed: float = 1.8
@export var run_speed: float = 4.2
@export var sprint_speed: float = 6.0
@export var turn_speed: float = 10.0
@export_group("Saldırı")
@export var attack_damage: float = 25.0
@export var attack_range: float = 1.9
@export var attack_arc_degrees: float = 80.0
## Saldırı animasyonunun hangi anında darbe sayılır (0-1 arası oran).
@export var attack_hit_moment: float = 0.42
@export var attack_cooldown: float = 0.25
@export var roll_speed: float = 6.5

var health: float
var state: State = State.FREE
var _state_time: float = 0.0
var _state_length: float = 0.0
var _hit_done := false
var _cooldown := 0.0
var _move_dir := Vector3.ZERO
var _move_speed := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var humanoid: Humanoid = $Humanoid


func _ready() -> void:
	health = max_health
	add_to_group(&"fighters")
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	match state:
		State.FREE:
			_decide_movement(delta)
			_apply_movement(delta)
		State.ATTACKING:
			_tick_attack(delta)
		State.STAGGERED:
			_tick_timed(delta)
		State.ROLLING:
			var fwd := -global_basis.z
			velocity.x = fwd.x * roll_speed
			velocity.z = fwd.z * roll_speed
			_tick_timed(delta)
		State.DEAD:
			velocity.x = 0.0
			velocity.z = 0.0
	move_and_slide()


## Alt sınıflar burada _move_dir (dünya yönü, yatay) ve _move_speed değerlerini ayarlar.
func _decide_movement(_delta: float) -> void:
	pass


func _apply_movement(delta: float) -> void:
	var dir := Vector3(_move_dir.x, 0, _move_dir.z)
	if dir.length() > 0.01:
		dir = dir.normalized()
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0, 1))
	velocity.x = dir.x * _move_speed
	velocity.z = dir.z * _move_speed
	_update_locomotion_anim()


func _update_locomotion_anim() -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var anim: StringName
	if speed < 0.2:
		anim = &"Sword_Idle" if has_weapon() else &"Idle"
	elif speed < (walk_speed + run_speed) * 0.5:
		anim = &"Walk"
	elif speed < (run_speed + sprint_speed) * 0.5:
		anim = &"Jog_Fwd"
	else:
		anim = &"Sprint"
	if humanoid.animation_player.current_animation != anim:
		humanoid.play(anim, 0.2)


func has_weapon() -> bool:
	return humanoid.get_equipped(EquipmentItem.Slot.MAIN_HAND) != null


func is_alive() -> bool:
	return state != State.DEAD


func can_act() -> bool:
	return state == State.FREE and _cooldown <= 0.0


# --- Eylemler -----------------------------------------------------------------

func attack() -> void:
	if not can_act():
		return
	_enter_timed(State.ATTACKING, &"Sword_Attack" if has_weapon() else &"Punch_Jab", 1.0)
	_hit_done = false
	velocity.x = 0.0
	velocity.z = 0.0


func roll() -> void:
	if state != State.FREE:
		return
	if _move_dir.length() > 0.1:
		rotation.y = atan2(-_move_dir.x, -_move_dir.z)
	_enter_timed(State.ROLLING, &"Roll", 1.15)


func take_hit(damage: float, from: Fighter) -> void:
	if state == State.DEAD or state == State.ROLLING:
		return  # yuvarlanırken darbe almaz
	health = maxf(0.0, health - damage)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		_die()
		return
	if from:
		var to_attacker := from.global_position - global_position
		rotation.y = atan2(-to_attacker.x, -to_attacker.z)
	_enter_timed(State.STAGGERED, &"Hit_Chest", 1.3)


func _die() -> void:
	state = State.DEAD
	humanoid.play(&"Death01", 0.1)
	collision_layer = 0
	collision_mask = 1  # sadece zemine düşsün
	died.emit(self)


# --- Zamanlı durumlar -----------------------------------------------------------

func _enter_timed(new_state: State, anim: StringName, speed: float) -> void:
	state = new_state
	_state_time = 0.0
	humanoid.animation_player.speed_scale = speed
	humanoid.play(anim, 0.1)
	var a := humanoid.animation_player.get_animation(anim)
	_state_length = (a.length if a else 0.6) / speed


func _tick_timed(delta: float) -> void:
	_state_time += delta
	if _state_time >= _state_length:
		_end_timed()


func _tick_attack(delta: float) -> void:
	_state_time += delta
	if not _hit_done and _state_time >= _state_length * attack_hit_moment:
		_hit_done = true
		_deal_damage()
	if _state_time >= _state_length:
		_cooldown = attack_cooldown
		_end_timed()


func _end_timed() -> void:
	state = State.FREE
	humanoid.animation_player.speed_scale = 1.0
	_update_locomotion_anim()


func _deal_damage() -> void:
	var forward := -global_basis.z
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var other := node as Fighter
		if other == self or other.team == team or not other.is_alive():
			continue
		var to_other := other.global_position - global_position
		to_other.y = 0.0
		if to_other.length() > attack_range:
			continue
		if rad_to_deg(forward.angle_to(to_other.normalized())) > attack_arc_degrees * 0.5:
			continue
		other.take_hit(attack_damage, self)
