extends Node
## Oyunun genel durumunu tutan global tekil (autoload).

const VERSION := "0.2.0"
const ITEM_DIR := "res://assets/equipment/items/"

## Seçilebilir karakter sınıfları. face: KayKit yüzü; gear: başlangıç ekipmanı; bag: çantadakiler.
const CLASSES: Array[Dictionary] = [
	{"name": "Alp", "face": "res://assets/kaykit/characters/Mage.glb",
	 "desc": "Kılıç ve kalkanla dengeli savaşçı.\nKalkanıyla darbelerin neredeyse hepsini keser.",
	 "gear": ["kaftan", "salvar", "bork", "kilic", "kalkan"],
	 "bag": ["gomlek", "sarik", "deri_cizme"], "hp": 150.0, "attack_speed": 1.25, "dodge_cost": 22.0},
	{"name": "Akıncı", "face": "res://assets/kaykit/characters/Barbarian.glb",
	 "desc": "Hızlı ve atak uç savaşçısı.\nBaltasıyla kombo yapar, hafif zırhla çevik kalır.",
	 "gear": ["akinci_tunigi", "deri_cizme", "migfer", "balta", "pelerin_kizil"],
	 "bag": ["yuvarlak_kalkan", "kaftan_yesil"], "hp": 140.0, "attack_speed": 1.45, "dodge_cost": 18.0},
	{"name": "Gazi", "face": "res://assets/kaykit/characters/Knight.glb",
	 "desc": "Ağır vuruşlu yaşlı kurt.\nİki elli teberle geniş ve güçlü vuruşlar yapar; kalkan taşımaz.",
	 "gear": ["deri_yelek", "kurklu_cizme", "ayi_postu", "teber", "kurk_pelerin"],
	 "bag": ["kilic", "gomlek"], "hp": 175.0, "attack_speed": 1.1, "dodge_cost": 26.0},
	{"name": "Bacı", "face": "res://assets/kaykit/characters/Rogue.glb",
	 "desc": "Anadolu Bacıları'ndan bir savaşçı.\nHançeriyle çok hızlı vurur, kolayca sıçrar.",
	 "gear": ["kaftan_kirmizi_kadin", "deri_cizme", "hancer", "yuvarlak_kalkan"],
	 "bag": ["sarik", "kilic"], "hp": 130.0, "attack_speed": 1.6, "dodge_cost": 14.0},
]

var selected_class: int = 0


func class_data() -> Dictionary:
	return CLASSES[clampi(selected_class, 0, CLASSES.size() - 1)]


static func load_items(ids: Array) -> Array[EquipmentItem]:
	var out: Array[EquipmentItem] = []
	for id: String in ids:
		out.append(load(ITEM_DIR + id + ".tres"))
	return out
