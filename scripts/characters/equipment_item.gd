class_name EquipmentItem
extends Resource
## Kuşanılabilir tek bir eşya: giysi, zırh, silah, başlık...
##
## İki tür eşya vardır:
## * Giyilen (skinned): sahnesinde iskelete bağlı bir mesh vardır; karakterin iskeletine
##   kemik adlarıyla bağlanır ve vücutla birlikte bükülür (kaftan, şalvar, zırh).
## * Takılan (sert): bir kemiğe [member attach_bone] üzerinden sabitlenir (kılıç, yay, börk).

enum Slot {
	HEAD,       ## Başlık, börk, miğfer
	BODY,       ## Kaftan, gömlek (üst giysi)
	ARMOR,      ## Zincir zırh vb. (üst giysinin üstüne)
	LEGS,       ## Şalvar
	FEET,       ## Çizme
	MAIN_HAND,  ## Sağ el silahı
	OFF_HAND,   ## Sol el: yay, kalkan
}

@export var id: StringName
@export var display_name: String
@export_multiline var description: String = ""
@export var slot: Slot = Slot.BODY
@export var scene: PackedScene
## Zırh değeri: gelen hasar 100 / (100 + toplam zırh) ile çarpılır.
@export var armor: float = 0.0
## Silah hasarı (sadece silahlar için).
@export var damage: float = 0.0
## Değer (akçe) - ileride ticaret için.
@export var value: int = 10

## Giyildiğinde gizlenecek vücut bölgeleri (Head, Torso, Hips, UpperArms, Forearms,
## Hands, Thighs, Calves, Feet). Giysinin altında kalıp dışarı taşabilecek bölgeleri gizler.
@export var hides_regions: PackedStringArray = []

@export_group("Sert eşya")
## Boşsa eşya "giyilen" kabul edilir. Doluysa bu kemiğe takılır.
@export var attach_bone: StringName = &""
## Kemiğe göre konum/dönüş (eşyanın orijini tutma noktasıdır).
@export var attach_position: Vector3 = Vector3.ZERO
@export var attach_rotation_degrees: Vector3 = Vector3.ZERO


const SLOT_NAMES := {
	Slot.HEAD: "Başlık", Slot.BODY: "Üst giysi", Slot.ARMOR: "Zırh", Slot.LEGS: "Alt giysi",
	Slot.FEET: "Ayakkabı", Slot.MAIN_HAND: "Silah", Slot.OFF_HAND: "Sol el",
}


static func slot_name(s: Slot) -> String:
	return SLOT_NAMES.get(s, "?")


## Envanterde gösterilecek kısa bilgi satırı.
func stats_text() -> String:
	var parts: PackedStringArray = [slot_name(slot)]
	if damage > 0:
		parts.append("Hasar %d" % damage)
	if armor > 0:
		parts.append("Zırh %d" % armor)
	parts.append("%d akçe" % value)
	return " · ".join(parts)


func is_rigid() -> bool:
	return attach_bone != &""


func attach_transform() -> Transform3D:
	var basis := Basis.from_euler(attach_rotation_degrees * (PI / 180.0))
	return Transform3D(basis, attach_position)
