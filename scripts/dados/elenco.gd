class_name Elenco
## Aparência de quem aparece na história e não é inimigo comum.

const MORADORES := {
	"tome": {"nome": "Tomé", "titulo": "Guardião de histórias", "lugar": Regioes.D_REFUGIO + Vector2(-5, 69), "corpo": {
		"corpo": "humano", "base": "man", "tecido": "tome", "cabelo": Color("d8d2ca"), "mao_r": ["crystal_staff"], "roupas": {
			"man_ranger": ["Ranger_Arms", "Ranger_Body", "Ranger_Belt_1", "Ranger_Feet", "Ranger_Legs"], "man_hair": ["Hair_Man_LowTie", "Hair_Beard"]}}},
	"brasa": {"nome": "Brasa", "titulo": "Mestre da forja", "lugar": Regioes.D_REFUGIO + Vector2(11, 80), "corpo": {
		"corpo": "humano", "base": "man", "cabelo": Color("8a4020"), "mao_r": ["hand_axe"], "escala": 1.08, "roupas": {
			"man_peasant": [], "man_hair": ["Hair_Man_TiedUp", "Hair_Beard"]}}},
	"runa": {"nome": "Runa", "titulo": "Curandeira", "lugar": Regioes.D_REFUGIO + Vector2(-7, 79), "corpo": {
		"corpo": "humano", "base": "woman", "tecido": "runa", "cabelo": Color("b5653a"), "roupas": {
			"woman_ranger": ["Ranger_Arms", "Ranger_Body", "Ranger_Belt_1", "Ranger_Belt_2", "Ranger_Feet", "Ranger_Legs", "Ranger_Bracers"],
			"woman_hair": ["Hair_Woman_Long"]}}},
}
const GUARDA := {"corpo": "humano", "base": "man", "tecido": "guarda", "parado": "Sword_Idle", "mao_r": ["broadsword"], "mao_l": ["tower_shield"],
	"roupas": {"man_ranger": Criaturas._VESTE_NOBRE, "visored_barbute": []}}
## Quem fala -> arquivo do retrato.
const RETRATOS := {"Kaion": "kaion", "Aldric": "aldric", "Tomé": "tome", "Brasa": "brasa", "Runa": "runa"}


static func retrato(nome: String) -> Texture2D:
	var caminho := "res://texturas/ui/retratos/%s.png" % nome
	return load(caminho) if ResourceLoader.exists(caminho) else null
