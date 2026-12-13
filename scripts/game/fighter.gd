class_name Fighter
extends CharacterBody3D
## Oyuncu, düşman ve müttefiklerin ortak savaşçı temeli (KayKit animasyonlarıyla).
##
## * Saldırı: 3 vuruşluk kombo (son vuruş daha güçlü); iki elli silahta geniş vuruşlar.
## * Blok: önden gelen darbeyi keser (kalkanla daha çok); dayanıklılık biterse blok kırılır.
## * Kaçınma: girdi yönüne (ileri/geri/sol/sağ) kısa atılma, sırasında darbe almaz.
## * Hedefe dönük hareket ([member face_target]): kilitlenince yan/geri adım animasyonları.
## Hareket kararını alt sınıf verir (oyuncu girdisi ya da yapay zekâ): [method _decide_movement].

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal died(fighter: Fighter)
signal hit_received(damage: float, from: Fighter, blocked: bool)
signal attack_landed(target: Fighter)

enum State { FREE, ATTACKING, STAGGERED, DODGING, DEAD }

const ATTACKS := {
	EquipmentItem.WeaponKind.ONE_HANDED: [&"1H_Melee_Attack_Slice_Diagonal", &"1H_Melee_Attack_Slice_Horizontal", &"1H_Melee_Attack_Chop"],
	EquipmentItem.WeaponKind.TWO_HANDED: [&"2H_Melee_Attack_Slice", &"2H_Melee_Attack_Chop", &"2H_Melee_Attack_Spin"],
	EquipmentItem.WeaponKind.NONE: [&"Unarmed_Melee_Attack_Punch_A", &"Unarmed_Melee_Attack_Punch_B", &"Unarmed_Melee_Attack_Kick"],
}
## Animasyonun hangi anında darbe sayılır (oran).
const HIT_MOMENT := {
	&"1H_Melee_Attack_Slice_Diagonal": 0.38, &"1H_Melee_Attack_Slice_Horizontal": 0.4,
	&"1H_Melee_Attack_Chop": 0.45, &"2H_Melee_Attack_Slice": 0.42, &"2H_Melee_Attack_Chop": 0.5,
	&"2H_Melee_Attack_Spin": 0.4, &"Unarmed_Melee_Attack_Punch_A": 0.35,
	&"Unarmed_Melee_Attack_Punch_B": 0.35, &"Unarmed_Melee_Attack_Kick": 0.45,
}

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
@export var attack_range: float = 1.8
@export var attack_arc_degrees: float = 80.0
@export var attack_speed: float = 1.25
## Verilen hasar çarpanı (yapay zekâyı oyuncuya göre dengelemek için).
@export var damage_multiplier: float = 1.0
## Bir vuruş en fazla kaç rakibe isabet eder.
@export var max_targets_per_swing: int = 2
@export_group("Savunma")
@export var dodge_speed: float = 7.0
## Sendelemenin süresi (sn). Darbe animasyonu daha uzun olsa da bu sürede kontrol geri gelir.
@export var stagger_time: float = 0.4
## Sendeledikten sonra bu süre boyunca yeni darbeler sendeletmez (üst üste dayak yemeyi önler).
@export var stagger_immunity: float = 1.4
@export var block_arc_degrees: float = 130.0
@export_group("Dayanıklılık")
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 28.0
@export var attack_cost: float = 12.0
@export var dodge_cost: float = 22.0
@export var block_cost: float = 14.0

var health: float
var stamina: float
var state: State = State.FREE
var blocking := false
## Doluysa savaşçı bu hedefe dönük kalır ve yan/geri adım animasyonlarını kullanır.
var face_target: Fighter
## Bu savaşçıya şu an kaç rakip saldırıyor (yapay zekâ sırayla saldırsın diye).
var attackers: int = 0

var _state_time := 0.0
var _state_length := 0.0
var _hit_at := 0.0
var _hit_done := false
var _cooldown := 0.0
var _immunity := 0.0
var _stamina_wait := 0.0
var _combo := 0
var _combo_queued := false
var _combo_reset := 0.0
var _current_attack: StringName
## Her yeni vuruşta artar; yapay zekâ aynı vuruşa iki kez tepki vermesin diye.
var _current_attack_id: int = 0
var _attack_target: Fighter
var _dodge_dir := Vector3.ZERO
var _move_dir := Vector3.ZERO
var _move_speed := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var humanoid: Humanoid = $Humanoid


func _ready() -> void:
	health = max_health
	stamina = max_stamina
	add_to_group(&"fighters")
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_immunity = maxf(0.0, _immunity - delta)
	_combo_reset -= delta
	if _combo_reset <= 0.0 and state != State.ATTACKING:
		_combo = 0
	_regen_stamina(delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	match state:
		State.FREE:
			_decide_movement(delta)
			# _decide_movement içinde saldırı/kaçınma başlamış olabilir: o zaman
			# hareket animasyonu yeni eylemin animasyonunu ezmesin.
			if state == State.FREE:
				_apply_movement(delta)
		State.ATTACKING:
			# Saldırırken hafifçe öne kay (vuruşa ağırlık versin)
			var fwd := -global_basis.z
			var push := 1.6 if _state_time < _hit_at else 0.0
			velocity.x = fwd.x * push
			velocity.z = fwd.z * push
			_tick_attack(delta)
		State.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
			_tick_timed(delta)
		State.DODGING:
			var k := 1.0 - clampf(_state_time / maxf(_state_length, 0.01), 0, 1) * 0.6
			velocity.x = _dodge_dir.x * dodge_speed * k
			velocity.z = _dodge_dir.z * dodge_speed * k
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
	var facing_target := face_target != null and is_instance_valid(face_target) and face_target.is_alive()
	if facing_target:
		var to := face_target.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(turn_speed * delta, 0, 1))
	elif dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(turn_speed * delta, 0, 1))
	var speed := _move_speed * (0.4 if blocking else 1.0)
	if facing_target:
		speed = minf(speed, run_speed * 0.8)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_update_locomotion_anim()


func _update_locomotion_anim() -> void:
	var flat := Vector3(velocity.x, 0, velocity.z)
	var speed := flat.length()
	var anim: StringName
	var anim_speed := 1.0
	if blocking:
		anim = &"Blocking"
	elif speed < 0.2:
		match weapon_kind():
			EquipmentItem.WeaponKind.TWO_HANDED: anim = &"2H_Melee_Idle"
			EquipmentItem.WeaponKind.ONE_HANDED: anim = &"Idle"
			_: anim = &"Unarmed_Idle"
	elif face_target and is_instance_valid(face_target):
		# Hedefe dönükken hareketin karaktere göre yönüne bak
		var local := global_basis.inverse() * flat
		if absf(local.x) > absf(local.z):
			anim = &"Running_Strafe_Right" if local.x > 0 else &"Running_Strafe_Left"
		elif local.z > 0:
			anim = &"Walking_Backwards"
		else:
			anim = &"Running_A"
		anim_speed = clampf(speed / run_speed, 0.6, 1.2)
	elif speed < (walk_speed + run_speed) * 0.5:
		anim = &"Walking_A"
	else:
		anim = &"Running_A"
		anim_speed = clampf(speed / run_speed, 0.8, 1.4)
	humanoid.animation_player.speed_scale = anim_speed
	if humanoid.animation_player.current_animation != anim:
		humanoid.play(anim, 0.18)


# --- Ekipmandan gelen değerler -----------------------------------------------

func weapon_kind() -> EquipmentItem.WeaponKind:
	var w := humanoid.get_equipped(EquipmentItem.Slot.MAIN_HAND)
	return w.weapon_kind if w else EquipmentItem.WeaponKind.NONE


func has_weapon() -> bool:
	return weapon_kind() != EquipmentItem.WeaponKind.NONE


func has_shield() -> bool:
	return humanoid.get_equipped(EquipmentItem.Slot.OFF_HAND) != null


func weapon_damage() -> float:
	var w := humanoid.get_equipped(EquipmentItem.Slot.MAIN_HAND)
	return w.damage if w and w.damage > 0 else attack_damage


func total_armor() -> float:
	var sum := 0.0
	for item in humanoid.get_all_equipped():
		sum += item.armor
	return sum


func block_reduction() -> float:
	if has_shield():
		return 0.95
	return 0.8 if has_weapon() else 0.5


func is_alive() -> bool:
	return state != State.DEAD


func can_act() -> bool:
	return state == State.FREE and _cooldown <= 0.0


func _use_stamina(amount: float) -> bool:
	if stamina < amount * 0.5:
		return false
	stamina = maxf(0.0, stamina - amount)
	_stamina_wait = 0.7
	stamina_changed.emit(stamina, max_stamina)
	return true


func _regen_stamina(delta: float) -> void:
	_stamina_wait -= delta
	if _stamina_wait > 0.0 or stamina >= max_stamina or state == State.DEAD:
		return
	stamina = minf(max_stamina, stamina + stamina_regen * delta * (0.5 if blocking else 1.0))
	stamina_changed.emit(stamina, max_stamina)


# --- Eylemler -----------------------------------------------------------------

func attack(target: Fighter = null) -> void:
	if state == State.ATTACKING:
		# Kombo: vuruşun ikinci yarısında basılırsa sıradaki vuruş kuyruğa girer
		if _state_time > _state_length * 0.45:
			_combo_queued = true
		return
	if not can_act() or not _use_stamina(attack_cost):
		return
	blocking = false
	_attack_target = target
	if target:
		target.attackers += 1
	_start_attack()


func _start_attack() -> void:
	var list: Array = ATTACKS[weapon_kind()]
	_current_attack = list[_combo % list.size()]
	_current_attack_id += 1
	var speed := attack_speed * (0.85 if weapon_kind() == EquipmentItem.WeaponKind.TWO_HANDED else 1.0)
	_enter_timed(State.ATTACKING, _current_attack, speed)
	_hit_at = _state_length * float(HIT_MOMENT.get(_current_attack, 0.42))
	_hit_done = false
	_combo_queued = false


func dodge(direction: Vector3) -> void:
	if state != State.FREE or not _use_stamina(dodge_cost):
		return
	blocking = false
	var dir := Vector3(direction.x, 0, direction.z)
	if dir.length() < 0.1:
		dir = global_basis.z  # girdi yoksa geri sıçra
	dir = dir.normalized()
	_dodge_dir = dir
	var local := global_basis.inverse() * dir
	var anim: StringName
	if absf(local.x) > absf(local.z):
		anim = &"Dodge_Right" if local.x > 0 else &"Dodge_Left"
	else:
		anim = &"Dodge_Backward" if local.z > 0 else &"Dodge_Forward"
	_enter_timed(State.DODGING, anim, 0.9)
	_state_length = maxf(_state_length, 0.42)


func take_hit(damage: float, from: Fighter) -> void:
	if state == State.DEAD:
		return
	if state == State.DODGING and _state_time < _state_length * 0.75:
		return  # kaçınırken darbe almaz
	var blocked := false
	if blocking and state == State.FREE and from:
		var to_attacker := (from.global_position - global_position) * Vector3(1, 0, 1)
		if rad_to_deg((-global_basis.z).angle_to(to_attacker.normalized())) < block_arc_degrees * 0.5:
			blocked = _use_stamina(block_cost)
			if blocked:
				damage *= 1.0 - block_reduction()
	damage *= 100.0 / (100.0 + total_armor())
	health = maxf(0.0, health - damage)
	health_changed.emit(health, max_health)
	hit_received.emit(damage, from, blocked)
	Effects.hit(global_position + Vector3(0, 1.2, 0), blocked)
	if health <= 0.0:
		_die()
		return
	if blocked:
		_enter_timed(State.STAGGERED, &"Block_Hit", 1.6)
		_state_length = 0.3
		return
	if blocking:
		blocking = false  # blok kırıldı (arkadan ya da dayanıklılık bitti)
	if _immunity > 0.0 or state == State.ATTACKING:
		return  # korunma süresinde ya da saldırı ortasında sendelemez
	if from:
		var to := from.global_position - global_position
		rotation.y = atan2(-to.x, -to.z)
	_immunity = stagger_immunity
	_enter_timed(State.STAGGERED, &"Hit_A" if randf() < 0.5 else &"Hit_B", 1.3)
	_state_length = stagger_time


func _die() -> void:
	_release_target()
	state = State.DEAD
	blocking = false
	face_target = null
	humanoid.animation_player.speed_scale = 1.0
	humanoid.play(&"Death_A" if randf() < 0.5 else &"Death_B", 0.1)
	collision_layer = 0
	collision_mask = 1  # sadece zemine düşsün
	died.emit(self)


# --- Zamanlı durumlar -----------------------------------------------------------

func _enter_timed(new_state: State, anim: StringName, speed: float) -> void:
	state = new_state
	_state_time = 0.0
	humanoid.animation_player.speed_scale = speed
	humanoid.animation_player.stop()
	humanoid.play(anim, 0.08)
	var a := humanoid.animation_player.get_animation(anim)
	_state_length = (a.length if a else 0.6) / speed


func _tick_timed(delta: float) -> void:
	_state_time += delta
	if _state_time >= _state_length:
		_end_timed()


func _tick_attack(delta: float) -> void:
	_state_time += delta
	if not _hit_done and _state_time >= _hit_at:
		_hit_done = true
		_deal_damage()
	# Kombo: kuyruktaki vuruş, animasyonun bitmesini beklemeden başlar
	if _combo_queued and _hit_done and _state_time >= _state_length * 0.7:
		if _use_stamina(attack_cost):
			_combo = (_combo + 1) % 3
			_combo_reset = 1.0
			_start_attack()
			return
		_combo_queued = false
	if _state_time >= _state_length:
		_cooldown = 0.12
		_combo = (_combo + 1) % 3
		_combo_reset = 0.7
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
	var spin := _current_attack == &"2H_Melee_Attack_Spin"
	var arc := 360.0 if spin else attack_arc_degrees * (1.3 if weapon_kind() == EquipmentItem.WeaponKind.TWO_HANDED else 1.0)
	var reach := attack_range * (1.2 if weapon_kind() == EquipmentItem.WeaponKind.TWO_HANDED else 1.0)
	var hits: Array[Fighter] = []
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var other := node as Fighter
		if other == self or other.team == team or not other.is_alive():
			continue
		var to_other := other.global_position - global_position
		to_other.y = 0.0
		if to_other.length() > reach:
			continue
		if rad_to_deg(forward.angle_to(to_other.normalized())) > arc * 0.5:
			continue
		hits.append(other)
	hits.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
	# Komboyu bitiren 3. vuruş daha güçlü
	var dmg := weapon_damage() * damage_multiplier * (1.35 if _combo == 2 else 1.0)
	var limit := 4 if spin else max_targets_per_swing
	for other in hits.slice(0, limit):
		other.take_hit(dmg, self)
		attack_landed.emit(other)
