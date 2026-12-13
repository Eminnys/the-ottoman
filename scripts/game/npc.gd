class_name ObaNPC
extends Interactable
## Obada yaşayan, konuşulabilen karakter. Kendi animasyonunu oynar; E ile konuşunca
## oyuncuya döner ve sözlerinden birini söyler.

@export var npc_name: String = "Obadaş"
@export var lines: PackedStringArray = ["Hoş geldin, yiğit."]
@export var animation: StringName = &"Idle"
@export var equipment: Array[EquipmentItem] = []
@export var base_scene: PackedScene

var humanoid: Humanoid
var _line := 0
var _face_target := NAN


func _ready() -> void:
	super._ready()
	prompt = "%s ile konuş" % npc_name
	humanoid = Humanoid.new()
	humanoid.starting_equipment = equipment
	if base_scene:
		humanoid.base_scene = base_scene
	humanoid.idle_animation = animation
	humanoid.rotation.y = PI  # model +Z'ye bakar; düğümün -Z önü olsun
	add_child(humanoid)
	# İçinden geçilmesin diye basit bir gövde
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	if not is_nan(_face_target):
		rotation.y = lerp_angle(rotation.y, _face_target, clampf(delta * 5.0, 0, 1))


func interact(player: Node) -> String:
	var to := (player as Node3D).global_position - global_position
	_face_target = atan2(-to.x, -to.z)
	var text := "%s: \"%s\"" % [npc_name, lines[_line % lines.size()]]
	_line += 1
	return text
