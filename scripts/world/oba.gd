extends Node3D
## Ana oyun sahnesi: Kayı obası ve çevresi.
##
## Akış: Ertuğrul Bey ile konuş -> kuzeydeki haydut kampını temizle -> Bey'e dön, ödülünü al.
## Arada haydutlar obaya baskın yapar; obanın alpleri de savaşa katılır.

const ITEM_DIR := "res://assets/equipment/items/"
const PROP_DIR := "res://assets/props/"
const AI_SCENE: PackedScene = preload("res://scenes/game/ai_fighter.tscn")

const BANDIT_CAMP := Vector3(6, 0, -58)
const RAID_DELAY := 75.0

enum Quest { NOT_STARTED, CLEAR_CAMP, RETURN, DONE }

var quest: Quest = Quest.NOT_STARTED
var _camp_bandits: Array[AIFighter] = []
var _raid_done := false
var _time := 0.0

@onready var player: Player = $Player
@onready var hud: HUD = $HUD


func _ready() -> void:
	randomize()
	_build_world()
	_spawn_npcs()
	_spawn_allies()
	_spawn_bandit_camp()
	hud.setup(player)
	player.interacted.connect(_on_interacted)
	player.inventory_requested.connect(hud.toggle_inventory)
	player.order_given.connect(func(follow: bool) -> void:
		hud.log_message("Alpler: \"Emredersin, peşindeyiz!\"" if follow else "Alpler: \"Burada bekliyoruz.\"", Color(0.7, 1, 0.7)))
	player.died.connect(func(_f: Fighter) -> void:
		hud.show_center("Şehit düştün...\nR ile yeniden başla"))
	player.hit_received.connect(func(dmg: float, _from: Fighter, blocked: bool) -> void:
		if blocked:
			hud.log_message("Darbeyi blokladın (-%d)" % dmg, Color(1, 0.85, 0.4)))
	_update_objective()
	hud.log_message("Kayı obasına hoş geldin. Ertuğrul Bey seni bekliyor.")
	hud.log_message("İpucu: F ile obanın alplerine \"peşimden gelin\" emri verebilirsin.", Color(0.8, 0.9, 1))


func _process(delta: float) -> void:
	_time += delta
	if not _raid_done and _time > RAID_DELAY:
		_raid_done = true
		_start_raid()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_R:
				Engine.time_scale = 1.0
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().reload_current_scene()
			KEY_M:
				Engine.time_scale = 1.0
				get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
			KEY_ESCAPE:
				if hud.is_inventory_open():
					hud.toggle_inventory()
				else:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not hud.is_inventory_open():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Dünya -------------------------------------------------------------------

func _build_world() -> void:
	# Ocak ve çevresi
	_prop("ocak", Vector3.ZERO, 0.0, 0.6)
	var fire := Campfire.new()
	add_child(fire)
	_prop("kazan", Vector3(2.2, 0, 1.4), 0.6, 0.0)
	_prop("odun", Vector3(-3.0, 0, 2.6), 1.2, 0.6)
	# Otağlar: ocağın çevresinde, kapıları ortaya dönük
	var tents := [[Vector3(0, 0, 12), PI], [Vector3(11, 0, 4), -PI * 0.6], [Vector3(-11, 0, 5), PI * 0.6],
		[Vector3(-8, 0, -9), PI * 0.2], [Vector3(9, 0, -9), -PI * 0.2]]
	for t in tents:
		_prop("otag", t[0], t[1], 2.8)
	# Atlar
	_prop("at", Vector3(15, 0, -2), PI * 0.5, 0.0)
	_prop("at", Vector3(15.5, 0, 0.5), PI * 0.45, 0.0)
	# Koyun sürüsü (batıda)
	var pen := Vector3(-20, 0, -4)
	for i in 9:
		var sheep := _prop("koyun", pen + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), randf() * TAU, 0.0)
		var w := Wanderer.new()
		w.area_center = pen
		w.area_radius = 6.0
		w.speed = randf_range(0.3, 0.6)
		sheep.get_parent().remove_child(sheep)
		w.add_child(sheep)
		sheep.position = Vector3.ZERO
		add_child(w)
		w.global_position = pen + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
	# Ağaçlar: obanın çevresine dağınık
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 22:
		var a := rng.randf() * TAU
		var r := rng.randf_range(24.0, 75.0)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		if pos.distance_to(BANDIT_CAMP) < 10.0:
			continue
		var tree := _prop("agac", pos, rng.randf() * TAU, 0.45)
		tree.scale = Vector3.ONE * rng.randf_range(0.75, 1.25)
	# Haydut kampı: söndürülmüş ocak ve birkaç odun
	_prop("ocak", BANDIT_CAMP, 0.0, 0.6)
	_prop("odun", BANDIT_CAMP + Vector3(3, 0, -2), 0.3, 0.6)
	var camp_fire := Campfire.new()
	camp_fire.position = BANDIT_CAMP
	add_child(camp_fire)


## Bir sahne parçası yerleştirir. collide_radius > 0 ise silindir çarpışma ekler.
func _prop(name: String, pos: Vector3, yaw: float, collide_radius: float) -> Node3D:
	var scene: PackedScene = load(PROP_DIR + name + ".glb")
	var model: Node3D = scene.instantiate()
	if collide_radius > 0.0:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = collide_radius
		cyl.height = 3.0
		shape.shape = cyl
		shape.position.y = 1.5
		body.add_child(shape)
		body.add_child(model)
		body.position = pos
		body.rotation.y = yaw
		add_child(body)
	else:
		model.position = pos
		model.rotation.y = yaw
		add_child(model)
	return model


# --- Karakterler -------------------------------------------------------------

func _item(id: String) -> EquipmentItem:
	return load(ITEM_DIR + id + ".tres")


func _items(ids: Array) -> Array[EquipmentItem]:
	var out: Array[EquipmentItem] = []
	for id: String in ids:
		out.append(_item(id))
	return out


const FACES := {
	"sakalli": preload("res://assets/kaykit/characters/Barbarian.glb"),
	"sarisin": preload("res://assets/kaykit/characters/Knight.glb"),
	"esmer": preload("res://assets/kaykit/characters/Mage.glb"),
	"kadin": preload("res://assets/kaykit/characters/Rogue.glb"),
	"kapusonlu": preload("res://assets/kaykit/characters/Rogue_Hooded.glb"),
}


func _npc(npc_name: String, face: String, pos: Vector3, yaw: float, anim: StringName, gear: Array,
		lines: PackedStringArray) -> ObaNPC:
	var npc := ObaNPC.new()
	npc.npc_name = npc_name
	npc.base_scene = FACES[face]
	npc.animation = anim
	npc.equipment = _items(gear)
	npc.lines = lines
	npc.position = pos
	npc.rotation.y = yaw
	add_child(npc)
	return npc


var _bey: ObaNPC


func _spawn_npcs() -> void:
	_bey = _npc("Ertuğrul Bey", "sakalli", Vector3(1.5, 0, 8.5), PI, &"Idle",
		["kaftan_mavi", "salvar", "sarik", "kilic", "pelerin_kizil"], ["..."])
	_npc("Demirci Usta", "sakalli", Vector3(-3.6, 0, 1.0), PI * 0.4, &"Idle",
		["kurk_yelek", "kurklu_cizme", "kara_balta"],
		["Kılıcını bilemek istersen bana gel, yiğit.", "Demirsiz alp, kanatsız kartal gibidir.",
		"Haydutların zırhları sağlamdır; aldığın ganimeti iyi kullan."])
	_npc("Çoban Kaya", "esmer", Vector3(-15, 0, -1), PI * 0.5, &"Idle",
		["gomlek", "deri_cizme", "bork"],
		["Kuzeyden gelen haydutlar dün iki koyunumu kaptı!", "Sürüyü yaylaya çıkarmadan önce yolu temizlemek gerek.",
		"Kurt da haydut da aynı: zayıfı kollar."])
	_npc("Yaşlı Alp Turgut", "sakalli", Vector3(-1.8, 0, -2.4), PI * -0.2, &"Sit_Floor_Idle",
		["kaftan_yesil", "salvar", "bork"],
		["Gençken Söğüt'e kadar at sürerdik. Şimdi kemiklerim sızlıyor.",
		"Sağ tıkla kalkanını kaldır; kalkanın varsa darbelerin neredeyse hepsini keser.",
		"Q ile rakibine kilitlen, Boşluk ile yana sıçra. Dayanıklılığın biterse kalkanın da düşer!",
		"Bir kılıç bin söze bedeldir ama bir söz bin kılıcı durdurur."])
	_npc("Ayşe Hatun", "kadin", Vector3(2.6, 0, 2.6), PI * 1.25, &"Idle",
		["kaftan_kirmizi_kadin", "deri_cizme"],
		["Kazanda tarhana var, savaştan dönünce karnını doyurursun.",
		"Obanın kadınları da ok atmasını bilir, unutma!", "Ertuğrul Bey seni çok övüyor, yiğit."])
	_npc("Halime Ana", "kadin", Vector3(-1.0, 0, 2.6), PI * 0.8, &"Sit_Floor_Idle",
		["kaftan_yesil", "deri_cizme"],
		["Ateşin başı obanın kalbidir, evladım.", "Dua ettim, sağ salim dönesin diye."])


func _spawn_ai(team_id: int, pos: Vector3, gear: Array, hp: float, label: String, face: String = "esmer") -> AIFighter:
	var f: AIFighter = AI_SCENE.instantiate()
	f.team = team_id
	f.max_health = hp
	f.display_name = label
	f.position = pos
	var h: Humanoid = f.get_node("Humanoid")
	h.base_scene = FACES[face]
	h.starting_equipment = _items(gear)
	add_child(f)
	return f


func _spawn_allies() -> void:
	var gear := [["akinci_tunigi", "deri_cizme", "migfer", "kilic", "kalkan", "pelerin_kizil"],
		["kaftan_yesil", "salvar", "bork", "teber"]]
	var faces := ["sakalli", "sarisin"]
	for i in 2:
		var ally := _spawn_ai(0, Vector3(-4 + i * 8, 0.1, -14), gear[i], 120.0, "Obanın alpi", faces[i])
		ally.damage_multiplier = 0.6
		ally.sight_range = 22.0
		ally.leash_range = 60.0
		ally.wander_radius = 3.0


const BANDIT_GEAR := [
	["deri_yelek", "deri_cizme", "kapuson", "kara_balta", "yuvarlak_kalkan"],
	["kurk_yelek_kizil", "kurklu_cizme", "ayi_postu", "hancer", "pelerin_kara"],
	["kaftan_kara", "salvar", "kapuson", "iki_elli_kilic"],
	["demir_zirh", "demir_dizlik", "bizans_migferi", "duz_kilic", "arma_kalkani"],
]
const BANDIT_FACES := ["sakalli", "sakalli", "esmer", "sarisin"]


func _spawn_bandit_camp() -> void:
	for i in 4:
		var pos := BANDIT_CAMP + Vector3(cos(i * 1.6) * 4.0, 0.1, sin(i * 1.6) * 4.0)
		var b := _spawn_ai(1, pos, BANDIT_GEAR[i], 85.0, "Haydut", BANDIT_FACES[i])
		b.leash_range = 26.0
		b.died.connect(_on_bandit_died)
		_camp_bandits.append(b)


func _start_raid() -> void:
	hud.log_message("Haydutlar obaya baskın yapıyor!", Color(1, 0.45, 0.35))
	hud.say("Ertuğrul Bey: \"Silah başına, yiğitler! Haydutlar geliyor!\"", 5.0)
	for i in 3:
		var pos := Vector3(-40 + i * 3, 0.1, 30 + i * 2)
		var b := _spawn_ai(1, pos, BANDIT_GEAR[i % 3], 70.0, "Akıncı haydut", BANDIT_FACES[i % 3])
		b.home = Vector3.ZERO  # hedefleri oba
		b.leash_range = 70.0
		b.sight_range = 80.0
		b.died.connect(_on_bandit_died)


func _on_bandit_died(f: Fighter) -> void:
	_drop_loot(f)
	if quest == Quest.CLEAR_CAMP:
		_update_objective()
		if _camp_bandits.all(func(b: AIFighter) -> bool: return not b.is_alive()):
			quest = Quest.RETURN
			hud.log_message("Haydut kampı temizlendi!", Color(0.6, 1, 0.6))
			_update_objective()


## Ölen düşmanın eşyalarından 1-2 tanesini ve biraz akçeyi ganimet torbası olarak bırakır.
func _drop_loot(f: Fighter) -> void:
	var bag := LootBag.new()
	var gear := f.humanoid.get_all_equipped()
	gear.shuffle()
	for item in gear.slice(0, randi_range(1, 2)):
		bag.items.append(item)
	bag.akce = randi_range(8, 30)
	bag.position = f.global_position + Vector3(0.6, 0, 0.3)
	add_child(bag)


# --- Görev ve konuşma ---------------------------------------------------------

func _on_interacted(text: String) -> void:
	if text.begins_with("Ertuğrul Bey"):
		text = _bey_dialog()
	if text.begins_with("Ganimet"):
		hud.log_message(text, Color(1, 0.85, 0.4))
	else:
		hud.say(text, 6.0)


func _bey_dialog() -> String:
	match quest:
		Quest.NOT_STARTED:
			quest = Quest.CLEAR_CAMP
			_update_objective()
			return "Ertuğrul Bey: \"Hoş geldin, alp. Kuzeydeki tepede haydutlar kamp kurmuş, sürülerimize göz dikmişler. Git, o kampı temizle. Alplerimiz obayı korur.\""
		Quest.CLEAR_CAMP:
			return "Ertuğrul Bey: \"Haydut kampı kuzeyde, ağaçların ardında. Ganimetlerini al, onlara lazım olmayacak.\""
		Quest.RETURN:
			quest = Quest.DONE
			_update_objective()
			var inv: Inventory = player.get_node("Inventory")
			inv.add_akce(150)
			inv.add(_item("demir_zirh"))
			hud.log_message("Ödül: 150 akçe, Demir Zırh", Color(1, 0.85, 0.4))
			return "Ertuğrul Bey: \"Aferin yiğidim! Obanın sana borcu büyük. Al bu zırhı, sana yakışır.\""
		_:
			return "Ertuğrul Bey: \"Kayı'nın kapısı sana her zaman açık, alp.\""


func _update_objective() -> void:
	var alive := _camp_bandits.filter(func(b: AIFighter) -> bool: return b.is_alive()).size()
	match quest:
		Quest.NOT_STARTED:
			hud.set_objective("Görev: Ertuğrul Bey ile konuş (otağının önünde)")
		Quest.CLEAR_CAMP:
			hud.set_objective("Görev: Kuzeydeki haydut kampını temizle (%d/4)\nİpucu: kuzeydeki tepede tüten ocağı izle" % (4 - alive))
		Quest.RETURN:
			hud.set_objective("Görev: Ertuğrul Bey'e dön")
		Quest.DONE:
			hud.set_objective("Görev tamamlandı. Obada dolaş, ganimetlerini kuşan.")
