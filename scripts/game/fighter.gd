class_name Fighter
extends CharacterBody3D
## Oyuncu, düşman ve müttefiklerin ortak savaşçı temeli.
## Can, saldırı, blok, darbe alma, sendeleme, ölüm ve animasyon durumu burada.
## Hareket kararını alt sınıf verir (oyuncu girdisi ya da yapay zekâ): [method _decide_movement].

signal health_changed(current: float, maximum: float)
signal died(fighter: Fighter)
signal hit_received(damage: float, from: Fighter, blocked: bool)
signal attack_landed(target: Fighter)

enum State { FREE, ATTACKING, STAGGERED, ROLLING, DEAD }

@export var team: int = 0
@export var display_name: String = ""
@export var max_health: float = 100.0
@export var walk_speed: float = 1.8
@export var run_speed: float = 4.2
@export var sprint_speed: float = 6.0
@export var turn_speed: float = 10.0
@export_group("Saldırı")
## Silah yokken (yumruk) hasar. Silah varsa silahın hasarı kullanılır.
@export var attack_damage: float = 8.0
@export var attack_range: float = 1.9
@export var attack_arc_degrees: float = 75.0
## Saldırı animasyonunun hangi anında darbe sayılır (0-1 arası oran).
@export var attack_hit_moment: float = 0.42
@export var attack_speed: float = 1.15
@export var attack_cooldown: float = 0.2
## Verilen hasar çarpanı (yapay zekâyı oyuncuya göre dengelemek için).
@export var damage_multiplier: float = 1.0
## Bir vuruş en fazla kaç rakibe isabet eder.
@export var max_targets_per_swing: int = 2
@export var roll_speed: float = 6.5
@export_group("Dayanıklılık")
## Sendelemenin süresi (sn). Darbe animasyonu daha uzun olsa da bu sürede kontrol geri gelir.
@export var stagger_time: float = 0.45
## Sendeledikten sonra bu süre boyunca yeni darbeler sendeletmez (üst üste dayak yemeyi önler).
@export var stagger_immunity: float = 1.4
## Blokta önden gelen darbelerin ne kadarı engellenir.
@export var block_reduction: float = 0.85
@export var block_arc_degrees: float = 120.0

var health: float
var state: State = State.FREE
var blocking := false
## Bu savaşçıya şu an kaç rakip saldırıyor (yapay zekâ sırayla saldırsın diye).
var attackers: int = 0

var _state_time: float = 0.0
var _state_length: float = 0.0
var _hit_done := false
var _cooldown := 0.0
var _immunity := 0.0
var _attack_target: Fighter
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
	_immunity = maxf(0.0, _immunity - delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	match state:
		State.FREE:
			_decide_movement(delta)
			# _decide_movement içinde saldırı/yuvarlanma başlamış olabilir: o zaman
			# hareket animasyonu yeni eylemin animasyonunu ezmesin.
			if state == State.FREE:
				_apply_movement(delta)
		State.ATTACKING:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_tick_attack(delta)
		State.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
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
	var speed := _move_speed * (0.45 if blocking else 1.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_update_locomotion_anim()


func _update_locomotion_anim() -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var anim: StringName
	if speed < 0.2:
		anim = &"Sword_Idle" if (has_weapon() or blocking) else &"Idle"
	elif speed < (walk_speed + run_speed) * 0.5:
		anim = &"Walk"
	elif speed < (run_speed + sprint_speed) * 0.5:
		anim = &"Jog_Fwd"
	else:
		anim = &"Sprint"
	if humanoid.animation_player.current_animation != anim:
		humanoid.play(anim, 0.2)


# --- Ekipmandan gelen değerler -----------------------------------------------

func has_weapon() -> bool:
	return humanoid.get_equipped(EquipmentItem.Slot.MAIN_HAND) != null


func weapon_damage() -> float:
	var w := humanoid.get_equipped(EquipmentItem.Slot.MAIN_HAND)
	return w.damage if w and w.damage > 0 else attack_damage


func total_armor() -> float:
	var sum := 0.0
	for slot: EquipmentItem.Slot in EquipmentItem.Slot.values():
		var item := humanoid.get_equipped(slot)
		if item:
			sum += item.armor
	return sum


func is_alive() -> bool:
	return state != State.DEAD


func can_act() -> bool:
	return state == State.FREE and _cooldown <= 0.0


# --- Eylemler -----------------------------------------------------------------

func attack(target: Fighter = null) -> void:
	if not can_act():
		return
	blocking = false
	_attack_target = target
	if target:
		target.attackers += 1
	_enter_timed(State.ATTACKING, &"Sword_Attack" if has_weapon() else &"Punch_Jab", attack_speed)
	_hit_done = false


func roll() -> void:
	if state != State.FREE:
		return
	blocking = false
	if _move_dir.length() > 0.1:
		rotation.y = atan2(-_move_dir.x, -_move_dir.z)
	_enter_timed(State.ROLLING, &"Roll", 1.15)


func take_hit(damage: float, from: Fighter) -> void:
	if state == State.DEAD or state == State.ROLLING:
		return  # yuvarlanırken darbe almaz
	var blocked := false
	if blocking and state == State.FREE and from:
		var to_attacker := (from.global_position - global_position) * Vector3(1, 0, 1)
		if rad_to_deg((-global_basis.z).angle_to(to_attacker.normalized())) < block_arc_degrees * 0.5:
			blocked = true
			damage *= 1.0 - block_reduction
	damage *= 100.0 / (100.0 + total_armor())
	health = maxf(0.0, health - damage)
	health_changed.emit(health, max_health)
	hit_received.emit(damage, from, blocked)
	Effects.hit(global_position + Vector3(0, 1.3, 0), blocked)
	if health <= 0.0:
		_die()
		return
	if blocked or _immunity > 0.0 or state == State.ATTACKING:
		return  # blokta, korunma süresinde ya da saldırı ortasında sendelemez
	if from:
		var to := from.global_position - global_position
		rotation.y = atan2(-to.x, -to.z)
	_immunity = stagger_immunity
	_enter_timed(State.STAGGERED, &"Hit_Chest", 1.6)
	_state_length = stagger_time


func _die() -> void:
	_release_target()
	state = State.DEAD
	blocking = false
	humanoid.animation_player.speed_scale = 1.0
	humanoid.play(&"Death01", 0.1)
	collision_layer = 0
	collision_mask = 1  # sadece zemine düşsün
	died.emit(self)


# --- Zamanlı durumlar -----------------------------------------------------------

func _enter_timed(new_state: State, anim: StringName, speed: float) -> void:
	state = new_state
	_state_time = 0.0
	humanoid.animation_player.speed_scale = speed
	humanoid.play(anim, 0.08)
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
	if state == State.ATTACKING:
		_release_target()
	state = State.FREE
	humanoid.animation_player.speed_scale = 1.0
	_update_locomotion_anim()


func _release_target() -> void:
	if _attack_target and is_instance_valid(_attack_target):
		_attack_target.attackers = maxi(0, _attack_target.attackers - 1)
	_attack_target = null


func _deal_damage() -> void:
	var forward := -global_basis.z
	var hits: Array[Fighter] = []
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
		hits.append(other)
	hits.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
	for other in hits.slice(0, max_targets_per_swing):
		other.take_hit(weapon_damage() * damage_multiplier, self)
		attack_landed.emit(other)
