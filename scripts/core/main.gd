extends Node3D
## Başlangıç sahnesi: şimdilik projenin doğru açıldığını gösteren basit bir test alanı.

@onready var _version_label: Label = $UI/VersionLabel


func _ready() -> void:
	_version_label.text = "The Ottoman  v%s  (Godot %s)" % [
		GameState.VERSION, Engine.get_version_info().string
	]
	print("The Ottoman başlatıldı - sürüm ", GameState.VERSION)
