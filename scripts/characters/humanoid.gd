class_name Humanoid
extends Node3D
## Ortak iskeletli insan karakter: temel vücut + ekipman yuvaları + animasyonlar.
##
## Tüm karakterler aynı temel vücudu ve aynı iskeleti paylaşır. Giysiler iskelete kemik
## adlarıyla bağlanır; silahlar el kemiklerine takılır. Animasyonlar ortak kütüphaneden gelir.

signal equipment_changed(slot: EquipmentItem.Slot)

const BASE_SCENE: PackedScene = preload("res://assets/characters/base/erkek_temel.glb")
const ANIM_LIBRARY: AnimationLibrary = preload("res://assets/animations/ual1_standard.glb")
const BODY_PREFIX := "Body_"

@export var starting_equipment: Array[EquipmentItem] = []
@export var idle_animation: StringName = &"Idle"

var skeleton: Skeleton3D
var animation_player: AnimationPlayer

var _base: Node3D
var _equipped: Dictionary[EquipmentItem.Slot, EquipmentItem] = {}
var _slot_nodes: Dictionary[EquipmentItem.Slot, Array] = {}
var _body_parts: Dictionary[String, MeshInstance3D] = {}


func _ready() -> void:
	_base = BASE_SCENE.instantiate()
	_base.name = "Body"
	add_child(_base)
	skeleton = _base.get_node("Armature/Skeleton3D")
	for child in skeleton.get_children():
		if child is MeshInstance3D and child.name.begins_with(BODY_PREFIX):
			_body_parts[child.name.trim_prefix(BODY_PREFIX)] = child

	animation_player = AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	_base.add_child(animation_player)
	animation_player.root_node = NodePath("..")
	animation_player.add_animation_library(&"", ANIM_LIBRARY)

	for item in starting_equipment:
		equip(item)
	play(idle_animation)


## Eşyayı kendi yuvasına kuşanır; yuvadaki eski eşya çıkarılıp döndürülür (yoksa null).
func equip(item: EquipmentItem) -> EquipmentItem:
	if item == null or item.scene == null:
		push_warning("Geçersiz eşya: %s" % item)
		return null
	var previous := unequip(item.slot)
	var nodes: Array[Node] = []
	if item.is_rigid():
		nodes.append(_attach_rigid(item))
	else:
		nodes.append_array(_attach_skinned(item))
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


func play(anim: StringName, blend: float = 0.2) -> void:
	if animation_player.has_animation(anim):
		animation_player.play(anim, blend)
	else:
		push_warning("Animasyon yok: %s" % anim)


## Giyilen eşya: sahnedeki iskelete bağlı mesh'leri bizim iskeletimize taşır.
## Skin bağları kemik adlarıyla tutulduğu için doğrudan çalışır.
func _attach_skinned(item: EquipmentItem) -> Array[Node]:
	var inst: Node = item.scene.instantiate()
	var result: Array[Node] = []
	for mesh: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null:
			continue
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		mesh.name = "%s_%s" % [item.id, mesh.name]
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
		mesh.transform = Transform3D.IDENTITY
		result.append(mesh)
	inst.free()
	if result.is_empty():
		push_warning("'%s' içinde iskelete bağlı mesh yok" % item.id)
	return result


## Sert eşya: ilgili kemiğe BoneAttachment3D ile takılır.
func _attach_rigid(item: EquipmentItem) -> Node:
	var attachment := BoneAttachment3D.new()
	attachment.name = "%s_attach" % item.id
	skeleton.add_child(attachment)
	attachment.bone_name = item.attach_bone
	var model: Node3D = item.scene.instantiate()
	model.transform = item.attach_transform()
	attachment.add_child(model)
	return attachment


func _refresh_body_visibility() -> void:
	var hidden := {}
	for item: EquipmentItem in _equipped.values():
		for region in item.hides_regions:
			hidden[region] = true
	for region: String in _body_parts:
		_body_parts[region].visible = not hidden.has(region)
