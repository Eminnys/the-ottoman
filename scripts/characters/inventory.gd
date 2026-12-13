class_name Inventory
extends Node
## Bir karakterin çantası ve akçesi. Kuşanılan eşyalar Humanoid'de, çantadakiler burada durur.

signal changed

@export var capacity: int = 24
@export var items: Array[EquipmentItem] = []
@export var akce: int = 0

var humanoid: Humanoid


func is_full() -> bool:
	return items.size() >= capacity


func add(item: EquipmentItem) -> bool:
	if item == null or is_full():
		return false
	items.append(item)
	changed.emit()
	return true


func remove(item: EquipmentItem) -> bool:
	var i := items.find(item)
	if i < 0:
		return false
	items.remove_at(i)
	changed.emit()
	return true


func add_akce(amount: int) -> void:
	akce += amount
	changed.emit()


## Çantadaki eşyayı kuşan; o yuvada eşya varsa çantaya geri koy.
func equip_from_bag(item: EquipmentItem) -> void:
	if humanoid == null or not remove(item):
		return
	var previous := humanoid.equip(item)
	if previous:
		items.append(previous)
	changed.emit()


## Kuşanılan eşyayı çıkarıp çantaya koy (çanta doluysa çıkarmaz).
func unequip_to_bag(slot: EquipmentItem.Slot) -> void:
	if humanoid == null or is_full():
		return
	var item := humanoid.unequip(slot)
	if item:
		items.append(item)
	changed.emit()
