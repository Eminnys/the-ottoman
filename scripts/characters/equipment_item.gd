class_name EquipmentItem
extends Resource
## Kuşanılabilir tek bir eşya: giysi, zırh, silah, kalkan, başlık, pelerin...
##
## İki tür eşya vardır:
## * Giyilen: [member scene] bir KayKit karakteridir; [member parts] (Body, ArmLeft...) o
##   karakterden alınıp bizim iskeletimize bağlanır. [member texture] ile renk varyantı verilir.
## * Takılan (sert): [member attach_bone] kemiğine takılır (kılıç, kalkan, börk, pelerin).

enum Slot {
	HEAD,       ## Başlık, börk, miğfer
	BODY,       ## Kaftan, gömlek, zırh (gövde + kollar)
	ARMOR,      ## (eski) ayrı zırh yuvası - artık pelerin için kullanılıyor
	LEGS,       ## Alt beden
	FEET,       ## (kullanılmıyor - KayKit'te bacak ve ayak tek parça)
	MAIN_HAND,  ## Sağ el silahı
	OFF_HAND,   ## Sol el: kalkan
}

enum WeaponKind { NONE, ONE_HANDED, TWO_HANDED }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String = ""
@export var slot: Slot = Slot.BODY
@export var scene: PackedScene
## Zırh değeri: gelen hasar 100 / (100 + toplam zırh) ile çarpılır.
@export var armor: float = 0.0
## Silah hasarı (sadece silahlar için).
@export var damage: float = 0.0
@export var weapon_kind: WeaponKind = WeaponKind.NONE
## Değer (akçe) - ileride ticaret için.
@export var value: int = 10
## Doluysa eşyanın modelinde bu doku kullanılır (renk varyantı).
@export var texture: Texture2D

@export_group("Giyilen")
## Kaynak karakterden alınacak parçalar: Head, Body, ArmLeft, ArmRight, LegLeft, LegRight.
@export var parts: PackedStringArray = []
## Gizlenecek beden parçaları; boşsa [member parts] kullanılır.
@export var hides_regions: PackedStringArray = []

@export_group("Sert eşya")
## Boşsa eşya "giyilen" kabul edilir. Doluysa bu kemiğe takılır (handslot.r, head, chest...).
@export var attach_bone: StringName = &""
## Kaynak sahnede alınacak düğüm (ör. "Knight_Helmet"); boşsa sahnenin tamamı takılır.
@export var node_name: StringName = &""
@export var attach_position: Vector3 = Vector3.ZERO
@export var attach_rotation_degrees: Vector3 = Vector3.ZERO
@export var attach_scale: float = 1.0


const SLOT_NAMES := {
	Slot.HEAD: "Başlık", Slot.BODY: "Üst beden", Slot.ARMOR: "Pelerin", Slot.LEGS: "Alt beden",
	Slot.FEET: "Ayak", Slot.MAIN_HAND: "Silah", Slot.OFF_HAND: "Kalkan",
}


static func slot_name(s: Slot) -> String:
	return SLOT_NAMES.get(s, "?")


func hidden_parts() -> PackedStringArray:
	return hides_regions if not hides_regions.is_empty() else parts


## Envanterde gösterilecek kısa bilgi satırı.
func stats_text() -> String:
	var bits: PackedStringArray = [slot_name(slot)]
	if weapon_kind == WeaponKind.TWO_HANDED:
		bits.append("İki elli")
	if damage > 0:
		bits.append("Hasar %d" % damage)
	if armor > 0:
		bits.append("Zırh %d" % armor)
	bits.append("%d akçe" % value)
	return " · ".join(bits)


func is_rigid() -> bool:
	return attach_bone != &""


func attach_transform() -> Transform3D:
	var basis := Basis.from_euler(attach_rotation_degrees * (PI / 180.0)).scaled(Vector3.ONE * attach_scale)
	return Transform3D(basis, attach_position)
