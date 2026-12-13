class_name Interactable
extends Node3D
## Oyuncunun E ile etkileşebildiği her şey (ganimet, obadaşlar...). Alt sınıflar
## [member prompt] metnini ve [method interact] davranışını belirler.

@export var prompt: String = "Etkileş"
@export var radius: float = 2.2


func _ready() -> void:
	add_to_group(&"interactables")


func can_interact(_player: Node) -> bool:
	return true


## Etkileşim sonucu HUD'da gösterilecek metni döndürür (boşsa bir şey gösterilmez).
func interact(_player: Node) -> String:
	return ""
