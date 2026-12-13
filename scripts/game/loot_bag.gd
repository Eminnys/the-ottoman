class_name LootBag
extends Interactable
## Ölen düşmandan düşen ganimet torbası. E ile alınır; eşyalar çantaya, akçe keseye gider.

var items: Array[EquipmentItem] = []
var akce: int = 0
var _t := 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	super._ready()
	prompt = "Ganimeti al"
	_mesh = MeshInstance3D.new()
	var sack := SphereMesh.new()
	sack.radius = 0.22
	sack.height = 0.36
	sack.radial_segments = 8
	sack.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.38, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.7, 0.25)
	mat.emission_energy_multiplier = 0.35
	sack.material = mat
	_mesh.mesh = sack
	_mesh.position.y = 0.2
	add_child(_mesh)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.4)
	light.omni_range = 2.0
	light.light_energy = 0.8
	light.position.y = 0.6
	add_child(light)


func _process(delta: float) -> void:
	_t += delta
	_mesh.rotation.y = _t * 0.8
	_mesh.position.y = 0.2 + sin(_t * 2.5) * 0.04


func interact(player: Node) -> String:
	var inv: Inventory = player.get_node_or_null("Inventory")
	if inv == null:
		return ""
	var got: PackedStringArray = []
	for item in items.duplicate():
		if inv.add(item):
			got.append(item.display_name)
			items.erase(item)
	if akce > 0:
		inv.add_akce(akce)
		got.append("%d akçe" % akce)
		akce = 0
	if items.is_empty():
		queue_free()
	if got.is_empty():
		return "Çantan dolu!"
	return "Ganimet: " + ", ".join(got)
