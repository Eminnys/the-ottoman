class_name Humanoid
extends Node3D
## KayKit tabanlı, ortak iskeletli insan karakter: beden + ekipman yuvaları + animasyonlar.
##
## Tüm KayKit karakterleri aynı iskeleti (Rig) ve aynı parça düzenini kullanır:
## Head, Body, ArmLeft, ArmRight, LegLeft, LegRight. Giysiler başka bir karakterin bu parçalarıdır
## (istenirse farklı renk dokusuyla); şapka/silah/kalkan/pelerin kemiklere takılır.

signal equipment_changed(slot: EquipmentItem.Slot)

## Sürekli dönen (döngülü) animasyonlar. Paket bunları döngüsüz işaretliyor; burada düzeltiyoruz.
const LOOPING: Array[StringName] = [
	&"Idle", &"Unarmed_Idle", &"2H_Melee_Idle", &"Walking_A", &"Walking_B", &"Walking_C",
	&"Walking_Backwards", &"Running_A", &"Running_B", &"Running_Strafe_Left", &"Running_Strafe_Right",
	&"Blocking", &"Sit_Floor_Idle", &"Sit_Chair_Idle", &"Lie_Idle", &"Spellcasting",
	&"1H_Ranged_Aiming", &"2H_Ranged_Aiming", &"Jump_Idle", &"Cheer",
]
const PARTS := ["Head", "Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]

## Yüz ve varsayılan beden bu KayKit karakterinden gelir.
@export var base_scene: PackedScene = preload("res://assets/kaykit/characters/Mage.glb")
## İsteğe bağlı: bedenin (yüz/kafa dahil) dokusunu değiştirir.
@export var base_texture: Texture2D
## KayKit karakterleri ~2,2 birim; 0,8 ile ~1,75 m olur.
@export var model_scale: float = 0.8
@export var starting_equipment: Array[EquipmentItem] = []
@export var idle_animation: StringName = &"Idle"

var skeleton: Skeleton3D
var animation_player: AnimationPlayer

var _base: Node3D
var _equipped: Dictionary[EquipmentItem.Slot, EquipmentItem] = {}
var _slot_nodes: Dictionary[EquipmentItem.Slot, Array] = {}
var _body_parts: Dictionary[String, MeshInstance3D] = {}
var _attachments: Dictionary[StringName, BoneAttachment3D] = {}

static var _loops_fixed: Dictionary = {}


func _ready() -> void:
	_base = base_scene.instantiate()
	_base.name = "Body"
	_base.scale = Vector3.ONE * model_scale
	add_child(_base)
	skeleton = _base.get_node("Rig/Skeleton3D")
	# Paketle gelen hazır silah/şapka/pelerinleri kaldır; bunlar artık eşya olarak takılır.
	for child in skeleton.get_children():
		if child is BoneAttachment3D:
			child.free()
	for child in skeleton.get_children():
		if child is MeshInstance3D:
			var part := _part_name(child.name)
			if part != "":
				_body_parts[part] = child
				if base_texture:
					_retexture(child, base_texture)
	animation_player = _base.get_node("AnimationPlayer")
	_fix_loops(animation_player)
	for item in starting_equipment:
		if item:
			equip(item)
	play(idle_animation)


static func _part_name(node_name: String) -> String:
	for p in PARTS:
		if node_name.ends_with("_" + p):
			return p
	return ""


static func _fix_loops(player: AnimationPlayer) -> void:
	var lib := player.get_animation_library(&"")
	if _loops_fixed.has(lib):
		return
	_loops_fixed[lib] = true
	for anim_name in LOOPING:
		if lib.has_animation(anim_name):
			lib.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR


## Eşyayı kendi yuvasına kuşanır; yuvadaki eski eşya çıkarılıp döndürülür (yoksa null).
func equip(item: EquipmentItem) -> EquipmentItem:
	if item == null or item.scene == null:
		push_warning("Geçersiz eşya: %s" % item)
		return null
	var previous := unequip(item.slot)
	var nodes: Array[Node] = []
	if item.is_rigid():
		var n := _attach_rigid(item)
		if n:
			nodes.append(n)
	else:
		nodes.append_array(_attach_parts(item))
	_equipped[item.slot] = item
	_slot_nodes[item.slot] = nodes
	_refresh_body_visibility()
	equipment_changed.emit(item.slot)
	return previous


## Yuvadaki eşyayı çıkarır ve döndürür (yuva boşsa null).
func unequip(slot: EquipmentItem.Slot) -> EquipmentItem:
	if not _equipped.has(slot):
		return null
	var item: EquipmentItem = _equipped[slot]
	for node: Node in _slot_nodes[slot]:
		if is_instance_valid(node):
			node.queue_free()
	_equipped.erase(slot)
	_slot_nodes.erase(slot)
	_refresh_body_visibility()
	equipment_changed.emit(slot)
	return item


func get_all_equipped() -> Array[EquipmentItem]:
	var out: Array[EquipmentItem] = []
	out.assign(_equipped.values())
	return out


func get_equipped(slot: EquipmentItem.Slot) -> EquipmentItem:
	return _equipped.get(slot)


func is_equipped(item: EquipmentItem) -> bool:
	return _equipped.get(item.slot) == item


func play(anim: StringName, blend: float = 0.15) -> void:
	if animation_player.has_animation(anim):
		animation_player.play(anim, blend)
	else:
		push_warning("Animasyon yok: %s" % anim)


## Giysi: kaynak karakterden istenen parçaları (Body, ArmLeft...) bizim iskeletimize taşır.
## Skin bağları kemik adlarıyla tutulduğu için doğrudan çalışır.
func _attach_parts(item: EquipmentItem) -> Array[Node]:
	var inst: Node = item.scene.instantiate()
	var result: Array[Node] = []
	for mesh: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or not item.parts.has(_part_name(mesh.name)):
			continue
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		mesh.name = "%s_%s" % [item.id, mesh.name]
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
		mesh.transform = Transform3D.IDENTITY
		if item.texture:
			_retexture(mesh, item.texture)
		result.append(mesh)
	inst.free()
	if result.is_empty():
		push_warning("'%s' içinde istenen parça yok: %s" % [item.id, item.parts])
	return result


## Sert eşya: ilgili kemiğe takılır. node_name doluysa kaynak sahnedeki o düğüm (ör. bir
## KayKit şapkası) kendi kemiğe göre konumuyla alınır.
func _attach_rigid(item: EquipmentItem) -> Node:
	var attachment := _attachment_for(item.attach_bone)
	var model: Node3D
	if item.node_name != &"":
		var inst: Node = item.scene.instantiate()
		var src := inst.find_child(String(item.node_name), true, false) as Node3D
		if src == null:
			inst.free()
			push_warning("'%s' içinde '%s' yok" % [item.id, item.node_name])
			return null
		var local := src.transform
		src.get_parent().remove_child(src)
		src.owner = null
		inst.free()
		model = src
		model.transform = local
	else:
		model = item.scene.instantiate()
		model.transform = item.attach_transform()
	model.name = String(item.id)
	attachment.add_child(model)
	if item.texture:
		var meshes: Array = model.find_children("*", "MeshInstance3D", true, false)
		if model is MeshInstance3D:
			meshes.append(model)
		for mi: MeshInstance3D in meshes:
			_retexture(mi, item.texture)
	return model


func _attachment_for(bone: StringName) -> BoneAttachment3D:
	if _attachments.has(bone) and is_instance_valid(_attachments[bone]):
		return _attachments[bone]
	var a := BoneAttachment3D.new()
	a.name = "attach_" + String(bone).replace(".", "_")
	skeleton.add_child(a)
	a.bone_name = bone
	_attachments[bone] = a
	return a


static func _retexture(mesh: MeshInstance3D, tex: Texture2D) -> void:
	for i in mesh.get_surface_override_material_count():
		var base_mat := mesh.get_active_material(i) as StandardMaterial3D
		var mat: StandardMaterial3D = base_mat.duplicate() if base_mat else StandardMaterial3D.new()
		mat.albedo_texture = tex
		mesh.set_surface_override_material(i, mat)


func _refresh_body_visibility() -> void:
	var hidden := {}
	for item: EquipmentItem in _equipped.values():
		for region in item.hidden_parts():
			hidden[region] = true
	for region: String in _body_parts:
		_body_parts[region].visible = not hidden.has(region)
