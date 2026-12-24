class_name Itens
## Equipamentos: o que existe, como nasce, quanto vale. Um item é um dicionário gravável:
## {id, lugar, tipo, nome, nivel, raridade, melhoria, bonus: {chave: valor}}

const RARIDADES := [
	{"nome": "comum", "cor": Color("cfc4b4"), "forca": 1.0, "peso": 100.0}, {"nome": "incomum", "cor": Color("e0a060"), "forca": 1.25, "peso": 42.0},
	{"nome": "raro", "cor": Color("7db8ff"), "forca": 1.55, "peso": 15.0}, {"nome": "épico", "cor": Color("c79bff"), "forca": 1.9, "peso": 4.0},
	{"nome": "lendário", "cor": Color("ffc53d"), "forca": 2.4, "peso": 0.8},
]
const LUGARES := {"arma": "Arma", "armadura": "Armadura", "amuleto": "Amuleto"}
## chave: [nome na tela, valor base, quanto cresce por nível, é porcentagem]
const BONUS := {
	"vida": ["Vida", 8.0, 1.4, false], "mana": ["Mana", 4.0, 0.5, false], "folego": ["Fôlego", 5.0, 0.4, false], "critico": ["Crítico", 2.0, 0.06, true],
	"dano": ["Dano", 3.0, 0.12, true], "alma": ["Força das almas", 6.0, 0.25, true], "ouro": ["Ouro achado", 8.0, 0.3, true], "roubo": ["Vida roubada", 1.0, 0.03, true],
	"xp": ["Experiência", 4.0, 0.12, true],
}
const ARMADURAS := {
	"couro": {"nome": "Traje de couro", "defesa": 0.8, "tecido": "kaion", "passo": 1.03}, "malha": {"nome": "Cota de malha", "defesa": 1.0, "tecido": "guarda", "passo": 1.0},
	"placas": {"nome": "Armadura de placas", "defesa": 1.35, "tecido": "ossario", "passo": 0.94}, "manto": {"nome": "Manto ritual", "defesa": 0.65, "tecido": "velador", "passo": 1.0},
}
const AMULETOS := {"presa": "Presa polida", "anel": "Anel de osso", "medalha": "Medalha gasta", "olho": "Olho de vidro", "chave": "Chave sem porta"}
const ADJETIVOS := ["", "Firme", "Afiado", "Ancestral", "do Fim"]
const LIMITE_BOLSA := 40
const MELHORIA_MAXIMA := 10


## Sorteia um item. "sorte" acima de 1 favorece os raros.
static func sortear(nivel: int, sorte := 1.0, lugar := "", raridade := -1) -> Dictionary:
	if lugar == "":
		var r := randf()
		lugar = "arma" if r < 0.45 else ("armadura" if r < 0.75 else "amuleto")
	var tipos: Array = {"arma": Armas.TIPOS.keys(), "armadura": ARMADURAS.keys(), "amuleto": AMULETOS.keys()}[lugar]
	return criar(lugar, tipos.pick_random(), maxi(nivel + randi_range(-1, 1), 1), raridade if raridade >= 0 else _sortear_raridade(sorte))


static func criar(lugar: String, tipo: String, nivel: int, raridade: int, nome := "") -> Dictionary:
	var item := {"id": randi(), "lugar": lugar, "tipo": tipo, "nivel": nivel, "raridade": raridade, "melhoria": 0, "bonus": {}, "nome": nome}
	var chaves := BONUS.keys()
	chaves.shuffle()
	for i in raridade + (1 if lugar == "amuleto" else 0):
		var ficha: Array = BONUS[chaves[i]]
		item.bonus[chaves[i]] = snappedf((float(ficha[1]) + float(ficha[2]) * nivel) * randf_range(0.85, 1.15) * (1.0 + raridade * 0.12), 0.1)
	if nome == "":
		var base: String = {"arma": func() -> String: return Armas.TIPOS[tipo].nome, "armadura": func() -> String: return ARMADURAS[tipo].nome, "amuleto": func() -> String: return AMULETOS[tipo]}[lugar].call()
		item.nome = "%s %s" % [base, ADJETIVOS[raridade]] if raridade > 0 else base
	return item


static func _sortear_raridade(sorte: float) -> int:
	var pesos: Array[float] = []
	var soma := 0.0
	for i in RARIDADES.size():
		pesos.append(float(RARIDADES[i].peso) * pow(sorte, i))
		soma += pesos[i]
	var r := randf() * soma
	for i in pesos.size():
		r -= pesos[i]
		if r <= 0.0:
			return i
	return 0


## Dano somado por uma arma ou defesa somada por uma armadura.
static func poder(item: Dictionary) -> float:
	if item.is_empty() or item.lugar == "amuleto":
		return 0.0
	var forca := float(RARIDADES[item.raridade].forca) * (1.0 + 0.1 * int(item.melhoria))
	if item.lugar == "arma":
		return (1.0 + int(item.nivel)) * forca
	return (4.0 + int(item.nivel) * 1.6) * forca * float(ARMADURAS[item.tipo].defesa)


static func preco(item: Dictionary) -> int:
	return int((14 + int(item.nivel) * 9) * pow(float(RARIDADES[item.raridade].forca), 3.0) * (1.0 + 0.25 * int(item.melhoria)))


static func venda(item: Dictionary) -> int:
	return maxi(int(preco(item) * 0.3), 1)


## Ouro e minério para subir uma melhoria.
static func custo_de_melhorar(item: Dictionary) -> Array[int]:
	var m := int(item.melhoria)
	return [int(preco(item) * 0.35) + 20 * (m + 1), 1 + m]


static func descrever(item: Dictionary) -> String:
	var linhas: Array[String] = []
	if item.lugar == "arma":
		linhas.append("+%d de dano  ·  %s" % [roundi(poder(item)), Jogo.NOMES_ATRIBUTOS[Armas.TIPOS[item.tipo].atributo]])
	elif item.lugar == "armadura":
		linhas.append("+%d de defesa" % roundi(poder(item)))
	for chave: String in item.bonus:
		if BONUS.has(chave):
			linhas.append("+%s%s %s" % [str(snappedf(item.bonus[chave], 0.1)), "%" if BONUS[chave][3] else "", String(BONUS[chave][0]).to_lower()])
	return "  ·  ".join(linhas)


## Confere um item vindo da gravação. Devolve vazio se não servir.
static func validar(bruto: Variant) -> Dictionary:
	if not bruto is Dictionary:
		return {}
	var d: Dictionary = bruto
	var lugar := str(d.get("lugar", ""))
	var tipo := str(d.get("tipo", ""))
	var existe: bool = {"arma": Armas.TIPOS, "armadura": ARMADURAS, "amuleto": AMULETOS}.get(lugar, {}).has(tipo)
	if not existe:
		return {}
	var bonus := {}
	var lidos: Variant = d.get("bonus", {})
	if lidos is Dictionary:
		for chave: Variant in lidos:
			if BONUS.has(chave):
				bonus[str(chave)] = float(lidos[chave])
	return {"id": int(d.get("id", randi())), "lugar": lugar, "tipo": tipo, "nivel": clampi(int(d.get("nivel", 1)), 1, 999), "raridade": clampi(int(d.get("raridade", 0)), 0, RARIDADES.size() - 1),
		"melhoria": clampi(int(d.get("melhoria", 0)), 0, MELHORIA_MAXIMA), "bonus": bonus, "nome": str(d.get("nome", tipo)).left(60)}
