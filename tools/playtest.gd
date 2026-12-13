extends Node
## Otomatik oyun testi (oba sahnesi): görev al, envanteri aç, haydut kampında savaş.
## Durumu yazdırır, ara ara ekran görüntüsü alır. Sahne olarak çalışır (autoload'lar yüklensin diye):
##   PLAYTEST_OUT=/klasor xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tools/playtest.tscn

var _oba: Node
var _player: Player
var _out: String


func _ready() -> void:
	_out = OS.get_environment("PLAYTEST_OUT")
	_oba = load("res://scenes/game/oba.tscn").instantiate()
	add_child(_oba)
	_player = _oba.get_node("Player")
	await _frames(90)
	await _shot("01_baslangic")

	# Ertuğrul Bey ile konuş
	_player.global_position = Vector3(1.5, 0.1, 6.6)
	_player._cam_yaw = PI
	await _frames(20)
	_press_interact()
	await _frames(30)
	print("görev: ", _oba.quest, " | hedef: ", _oba.hud._objective.text.replace("\n", " / "))
	await _shot("02_bey")

	# Envanter: aç, kalkanı ve sarığı kuşan
	_oba.hud.toggle_inventory()
	await _frames(60)
	var inv: Inventory = _player.get_node("Inventory")
	for item in inv.items.duplicate():
		if item.id in [&"kalkan", &"sarik"]:
			inv.equip_from_bag(item)
	await _frames(90)
	await _shot("03_envanter")
	_oba.hud.toggle_inventory()
	print("kuşanılanlar: ", _player.humanoid.get_all_equipped().map(func(i: EquipmentItem) -> String: return i.display_name))
	print("zırh: ", _player.total_armor(), " silah hasarı: ", _player.weapon_damage())

	# Alplere "peşimden gelin" de, haydut kampına git ve savaş
	var ev := InputEventAction.new()
	ev.action = &"emir"
	ev.pressed = true
	_player._unhandled_input(ev)
	_player.global_position = _oba.BANDIT_CAMP + Vector3(0, 0.1, 14)
	for n in get_tree().get_nodes_in_group(&"fighters"):
		if n is AIFighter and n.team == 0:
			n.global_position = _player.global_position + Vector3(randf_range(-2, 2), 0, 2.5)
	_player._cam_yaw = 0.0
	await _frames(30)
	await _shot("04_kamp")
	for frame in 1500:
		_drive(frame)
		await get_tree().physics_frame
		if frame % 150 == 0:
			_report(frame)
		if frame in [200, 500]:
			await _shot("05_savas_%d" % frame)
	_report(1500)
	await _shot("06_son")

	# Ganimet topla
	var bags := get_tree().get_nodes_in_group(&"interactables").filter(func(n: Node) -> bool: return n is LootBag)
	for bag in bags:
		if is_instance_valid(bag):
			_player.global_position = (bag as Node3D).global_position + Vector3(0.5, 0.1, 0)
			await _frames(3)
			_press_interact()
			await _frames(3)
	print("çanta: ", inv.items.map(func(i: EquipmentItem) -> String: return i.display_name), " akçe: ", inv.akce)
	print("görev: ", _oba.quest)

	# Kuşbakışı oba görüntüsü
	_player.global_position = Vector3(0, 0.1, 22)
	_player._cam_yaw = 0.0
	_player._cam_pitch = -0.35
	(_player.get_node("CameraPivot/SpringArm3D") as SpringArm3D).spring_length = 9.0
	await _frames(40)
	await _shot("07_oba")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if _out == "":
		return
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = &"etkiles"
	ev.pressed = true
	_player._unhandled_input(ev)


func _nearest_enemy() -> Fighter:
	var best: Fighter = null
	for n in get_tree().get_nodes_in_group(&"fighters"):
		var f := n as Fighter
		if f.team != 0 and f.is_alive():
			if best == null or _player.global_position.distance_to(f.global_position) < _player.global_position.distance_to(best.global_position):
				best = f
	return best


func _drive(frame: int) -> void:
	for a in [&"ileri", &"sol", &"sag", &"geri"]:
		Input.action_release(a)
	_player._block_held = false
	var e := _nearest_enemy()
	if e == null or not _player.is_alive():
		return
	var to := e.global_position - _player.global_position
	to.y = 0
	_player._cam_yaw = atan2(-to.x, -to.z)
	if to.length() > 1.6:
		Input.action_press(&"ileri")
	elif e.state == Fighter.State.ATTACKING and frame % 3 != 0:
		_player._block_held = true  # düşman saldırırken çoğunlukla blok
	else:
		_player.attack()


func _report(frame: int) -> void:
	var enemies := []
	for n in get_tree().get_nodes_in_group(&"fighters"):
		var f := n as Fighter
		if f.team != 0:
			enemies.append("%d/%s" % [int(f.health), Fighter.State.keys()[f.state]])
	print("kare %4d | oyuncu can=%d durum=%s | haydutlar=%s" % [frame, int(_player.health),
		Fighter.State.keys()[_player.state], enemies])
