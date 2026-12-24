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
const LIA := {"nome": "Lia", "titulo": "Mercadora", "corpo": {"corpo": "humano", "base": "woman", "cabelo": Color("3a2018"), "roupas": {"woman_peasant": [], "woman_hair": ["Hair_Buns"]}}}
const MARTA := {"nome": "Marta", "titulo": "Estalajadeira", "corpo": {"corpo": "humano", "base": "woman", "cabelo": Color("b8a898"), "roupas": {"woman_peasant": [], "woman_hair": ["Hair_Knot"]}}}
## Quem anda pelas vilas: nome, roupas.
const PASSANTES := [
	["Morador", {"corpo": "humano", "base": "man", "cabelo": Color("5a3a26"), "roupas": {"man_peasant": [], "man_hair": ["Hair_Man_LowTie", "Beard_Short"]}}],
	["Moradora", {"corpo": "humano", "base": "woman", "cabelo": Color("8a4a2a"), "roupas": {"woman_peasant": [], "woman_hair": ["Hair_Woman_Long"]}}],
	["Vigia", {"corpo": "humano", "base": "man", "tecido": "guarda", "mao_r": ["broadsword"], "roupas": {"man_ranger": Criaturas._VESTE_NOBRE, "visored_barbute": []}}],
]
const GUARDA := {"corpo": "humano", "base": "man", "tecido": "guarda", "parado": "Sword_Idle", "mao_r": ["broadsword"], "mao_l": ["tower_shield"],
	"roupas": {"man_ranger": Criaturas._VESTE_NOBRE, "visored_barbute": []}}
## Quem fala -> arquivo do retrato.
const RETRATOS := {"Kaion": "kaion", "Aldric": "aldric", "Tomé": "tome", "Brasa": "brasa", "Runa": "runa", "Lia": "lia", "Marta": "marta", "Morador": "morador", "Moradora": "moradora", "Vigia": "guarda", "Rainha sem Nome": "rainha",
	"Sigrun": "guia_1", "Zahir": "guia_2", "Nena": "guia_3", "Doran": "guia_4", "Iara": "guia_5", "Bento": "guia_6", "Aurélio": "guia_7"}


## Todos que moram no reino atual: chave -> {nome, titulo, lugar, corpo, papel, rota}.
static func moradores() -> Dictionary:
	var todos := {}
	var praca := Regioes.chegada()
	if Regioes.reino == 0:
		todos = MORADORES.duplicate(true)
		todos.lia = LIA.merged({"lugar": Regioes.D_REFUGIO + Vector2(9, 67.5), "papel": "loja"})
		todos.marta = MARTA.merged({"lugar": Regioes.D_REFUGIO + Vector2(-17.5, 70), "papel": "estalagem"})
	else:
		var f: Dictionary = Reinos.FICHAS[Regioes.reino]
		todos.guia = {"nome": f.guia[0], "titulo": f.guia[1], "lugar": praca + Vector2(-5, 3), "papel": "guia", "corpo": guia(Regioes.reino)}
		todos.loja = LIA.merged({"nome": "Mercadora", "titulo": "Compra e vende", "lugar": praca + Vector2.from_angle(2.1) * 6.8, "papel": "loja"}, true)
		todos.forja = MORADORES.brasa.merged({"nome": "Ferreiro", "titulo": "Melhora equipamento", "lugar": praca + Vector2.from_angle(3.4) * 8.0, "papel": "forja"}, true)
	for i in PASSANTES.size():
		var rota: Array[Vector2] = []
		for k in 5:
			rota.append(praca + Vector2.from_angle(k * TAU / 5.0 + i * 0.7) * (8.5 + i * 2.2))
		todos["passante_%d" % i] = {"nome": PASSANTES[i][0], "titulo": "", "lugar": rota[0], "papel": "passante", "rota": rota, "corpo": PASSANTES[i][1]}
	return todos


static func guia(reino: int) -> Dictionary:
	var f: Dictionary = Reinos.FICHAS[reino]
	var mulher: bool = f.guia[2] == "woman"
	var cabelos := [Color("e8e0d0"), Color("2a2024"), Color("6a4a5a"), Color("a84a20"), Color("2a5a8a"), Color("f0ece4"), Color("d8b060")]
	return {"corpo": "humano", "base": f.guia[2], "tecido": ["runa", "tome", "velador", "ladrao", "guarda", "tome", "aldric"][reino - 1], "tinta": (f.tinta as Color).lightened(0.3), "cabelo": cabelos[reino - 1],
		"roupas": {("woman_ranger" if mulher else "man_ranger"): Criaturas._VESTE, ("woman_hair" if mulher else "man_hair"): [["Hair_Long", "Hair_Knot", "Hair_SidePart"][reino % 3]] if mulher else ["Hair_Man_LowTie", "Hair_Beard"]}}


static func retrato(nome: String) -> Texture2D:
	for caminho: String in ["res://texturas/ui/retratos/%s.png" % nome, "res://extras/retratos/%s.png" % nome]:
		if ResourceLoader.exists(caminho):
			return load(caminho)
	return null
