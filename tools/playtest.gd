extends SceneTree
## Otomatik oyun testi: oyuncuyu en yakın düşmana yürütür ve saldırtır; durumu yazdırır,
## belirli anlarda ekran görüntüsü alır.
##   PLAYTEST_OUT=/klasor xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/playtest.gd

var _arena: Node
var _player: Player
var _out: String

func _initialize() -> void:
	_out = OS.get_environment("PLAYTEST_OUT")
	_arena = load("res://scenes/game/arena.tscn").instantiate()
	root.add_child(_arena)
	await process_frame
	_player = _arena.get_node("Player")
	var shots := {60: "baslangic", 240: "yaklasma", 420: "savas1", 600: "savas2", 900: "savas3", 1300: "son"}
	for frame in 1400:
		_drive()
		await physics_frame
		if frame % 100 == 0:
			_report(frame)
		if shots.has(frame) and _out != "":
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, shots[frame]])
	_report(1400)
	quit()

func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	for n in get_nodes_in_group(&"fighters"):
		if n is Enemy and n.is_alive():
			if best == null or _player.global_position.distance_to(n.global_position) < _player.global_position.distance_to(best.global_position):
				best = n
	return best

func _drive() -> void:
	for a in [&"ileri", &"sol", &"sag", &"geri"]:
		Input.action_release(a)
	var e := _nearest_enemy()
	if e == null or not _player.is_alive():
		return
	var to := e.global_position - _player.global_position
	to.y = 0
	# Kamerayı düşmana çevir, ileri bas
	_player._cam_yaw = atan2(-to.x, -to.z)
	if to.length() > 1.5:
		Input.action_press(&"ileri")
	else:
		_player.attack()

func _report(frame: int) -> void:
	var enemies := []
	for n in get_nodes_in_group(&"fighters"):
		if n is Enemy:
			enemies.append("%d/%s" % [int(n.health), Fighter.State.keys()[n.state]])
	print("kare %4d | oyuncu can=%d durum=%s | düşmanlar=%s | mesaj=%s" % [frame, int(_player.health),
		Fighter.State.keys()[_player.state], enemies, _arena.get_node("%Message").text.replace("\n", " ")])
