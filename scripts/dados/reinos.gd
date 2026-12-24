class_name Reinos
## Os sete reinos além de Umbraval. Cada ficha define relevo, cores, clima, bichos e missão.
## O número do reino está na gravação dos jogadores: não reordenar.

const QUANTOS := 7
const RAIO := 1250.0
## Desenho comum, girado e entortado em cada reino: vila, dois territórios, dungeon e arena.
const MOLDE := {"vila": Vector2(0, 980), "a": Vector2(-660, 260), "b": Vector2(640, 140), "masmorra": Vector2(20, -140), "arena": Vector2(0, -930)}
const LIGACOES := [["vila", "masmorra"], ["vila", "a"], ["vila", "b"], ["a", "arena"], ["b", "arena"], ["a", "masmorra"], ["masmorra", "b"]]

const FICHAS := {
	1: {
		"nome": "Geada Eterna", "nivel": 20, "giro": 0.35, "frase": "O frio cobra caro de quem se afasta do fogo.",
		"nomes": ["Vila do Último Fogo", "Campo dos Uivos", "Mata de Vidro", "Boca da Geleira", "Trono de Gelo"],
		"relevo": {"tipo": "comum", "base": 34.0, "amplitude": 95.0, "miudo": 7.0}, "mecanica": "frio",
		"chao": {"tom_a": Color(1.55, 1.68, 1.95), "tom_b": Color(1.35, 1.5, 1.85), "folhas": 0.0, "neve": -30.0, "rocha": Color(0.85, 0.95, 1.12), "claro": 0.55},
		"arvores": [["pinheiro", 0.8, [Color("dfe8f2"), Color("c3d2e4"), Color("b4c4d8")]], ["seca", 0.2, [Color("dce4ee")]]], "mata": 0.42, "capim": [Color("d5dfea"), Color("b9c8da")], "fartura": 0.25,
		"ceu": {"alto": Color(0.24, 0.38, 0.62), "horizonte": Color(0.82, 0.88, 0.95)}, "sol": Color("e6eeff"), "luz": 1.9,
		"agua": {"modo": "gelo", "raso": Color(0.62, 0.76, 0.88), "fundo": Color(0.2, 0.38, 0.55)}, "lagos": 5,
		"clima": ["nevasca", "nevasca", "neve", "neve", "limpo"], "fauna": ["lobo_neve", "lobo_neve", "gelado", "golem_gelo"], "pecas": ["crystal_cluster", "spire_grey", "stalagmite_cluster_a"], "tinta": Color("cfe2f5"),
		"guia": ["Sigrun", "Guardiã do fogo", "woman"], "chefe": "hjorna", "chefe_masmorra": "rei_oco", "tema": "gelo",
		"falas": ["Você veio de Umbraval? Então a barreira caiu mesmo.", "Três braseiros mantinham a matilha longe. Todos apagaram. Acenda os três e Hjorna vai sair do trono para caçar você.",
			"Fique perto do fogo sempre que puder. O frio daqui come o fôlego."],
		"objeto": "braseiro",
	},
	2: {
		"nome": "Mar de Areia", "nivel": 26, "giro": -0.5, "frase": "Quando a areia subir, procure paredes.",
		"nomes": ["Poço de Safira", "Ossos do Titã", "Cidade Engolida", "Câmara do Escaravelho", "Pátio do Sol Morto"],
		"relevo": {"tipo": "dunas", "base": 20.0, "amplitude": 38.0, "miudo": 2.0}, "mecanica": "areia",
		"chao": {"tom_a": Color(2.1, 1.5, 0.88), "tom_b": Color(1.9, 1.3, 0.78), "folhas": 0.0, "neve": 900.0, "rocha": Color(1.35, 1.02, 0.72), "claro": 0.8},
		"arvores": [["seca", 1.0, [Color("d8b890"), Color("b89468")]]], "mata": 0.05, "capim": [Color("d9b56e"), Color("c79b56")], "fartura": 0.12,
		"ceu": {"alto": Color(0.24, 0.42, 0.7), "horizonte": Color(0.96, 0.82, 0.6)}, "sol": Color("ffe0ae"), "luz": 2.9,
		"agua": {"modo": "agua", "raso": Color(0.3, 0.5, 0.62), "fundo": Color(0.04, 0.16, 0.3)}, "lagos": 2,
		"clima": ["areia", "areia", "limpo", "limpo", "limpo"], "fauna": ["escorpiao", "escorpiao", "saqueador", "mumia"], "pecas": ["giant_ribs", "column_round", "urn_round", "ribcage"], "tinta": Color("e0c090"),
		"guia": ["Zahir", "Vigia do poço", "man"], "chefe": "khazur", "chefe_masmorra": "rainha_tocas", "tema": "areia",
		"falas": ["Sente. Beba. Aqui a sede chega antes do inimigo.", "Khazur foi rei quando isto era jardim. Três obeliscos guardam o nome dele. Toque os três e ele terá de responder.",
			"Na tempestade você não enxerga a própria mão. As ruínas dão abrigo."],
		"objeto": "obelisco",
	},
	3: {
		"nome": "Brejo Sombrio", "nivel": 32, "giro": 1.1, "frase": "A lama segura os pés e a água guarda dentes.",
		"nomes": ["Palafitas", "Mata Afogada", "Charco das Velas", "Raiz Oca", "Ninho da Mãe"],
		"relevo": {"tipo": "comum", "base": 7.0, "amplitude": 16.0, "miudo": 4.0}, "mecanica": "lodo",
		"chao": {"tom_a": Color(0.72, 0.6, 0.6), "tom_b": Color(0.6, 0.48, 0.52), "folhas": 0.25, "neve": 900.0, "rocha": Color(0.62, 0.56, 0.6), "claro": 0.0},
		"arvores": [["antiga", 0.55, [Color("5c3a4c"), Color("6e4238"), Color("4a3440")]], ["seca", 0.45, [Color("8a7a78")]]], "mata": 0.6, "capim": [Color("7a5a4c"), Color("6a4a50")], "fartura": 0.8,
		"ceu": {"alto": Color(0.2, 0.2, 0.28), "horizonte": Color(0.46, 0.42, 0.46)}, "sol": Color("cdb8c0"), "luz": 1.2,
		"agua": {"modo": "lodo", "raso": Color(0.24, 0.18, 0.2), "fundo": Color(0.07, 0.05, 0.08)}, "lagos": 12,
		"clima": ["chuva", "chuva", "neblina", "tempestade", "nublado"], "fauna": ["afogado", "afogado", "aranha_lodo", "bruxa"], "pecas": ["mushrooms_grey", "mushroom_red", "bone_pile"], "tinta": Color("8a7078"),
		"guia": ["Nena", "Barqueira", "woman"], "chefe": "mae_lodo", "chefe_masmorra": "colosso_lodo", "tema": "lodo",
		"falas": ["Não pise onde a água não se mexe.", "A Mãe do Lodo afogou a vila antiga e chama os mortos de filhos. Acenda as três velas de sebo e ela perde a neblina que a esconde.",
			"A água daqui envenena. Atravesse rápido ou dê a volta."],
		"objeto": "vela",
	},
	4: {
		"nome": "Terras de Cinza", "nivel": 38, "giro": -1.2, "frase": "O chão respira. Não fique parado.",
		"nomes": ["Forja dos Exilados", "Campo de Basalto", "Rio de Brasa", "Garganta do Ferreiro", "Cratera de Ignar"],
		"relevo": {"tipo": "comum", "base": 24.0, "amplitude": 78.0, "miudo": 9.0}, "mecanica": "calor",
		"chao": {"tom_a": Color(0.42, 0.34, 0.33), "tom_b": Color(0.34, 0.28, 0.28), "folhas": 0.0, "neve": 900.0, "rocha": Color(0.5, 0.42, 0.4), "claro": 0.0, "basalto": 0.55},
		"arvores": [["seca", 1.0, [Color("5a4a46"), Color("3f3432")]]], "mata": 0.16, "capim": [Color("5c4238")], "fartura": 0.06,
		"ceu": {"alto": Color(0.22, 0.15, 0.17), "horizonte": Color(0.72, 0.36, 0.22)}, "sol": Color("ffb48a"), "luz": 1.7,
		"agua": {"modo": "lava"}, "lagos": 7,
		"clima": ["cinzas", "cinzas", "cinzas", "nublado"], "fauna": ["golem_magma", "lobo_brasa", "lobo_brasa", "cultista"], "pecas": ["spire_grey", "stalagmite_cluster_b", "stalagmite_tall"], "tinta": Color("6a5450"),
		"guia": ["Doran", "Ferreiro exilado", "man"], "chefe": "ignar", "chefe_masmorra": "ferreiro_infernal", "tema": "fogo",
		"falas": ["Pisar em brasa dói. Correr em cima dela dói menos.", "Ignar dorme na cratera. Os cultistas alimentam o sono dele com três fornalhas. Quebre as três e ele acorda com fome.",
			"Se for lutar com ele, fique dos lados. A frente é do fogo."],
		"objeto": "fornalha",
	},
	5: {
		"nome": "Abissais", "nivel": 44, "giro": 0.8, "frase": "Aqui embaixo, o ar é a única moeda.",
		"nomes": ["Cúpula dos Afogados", "Jardim de Coral", "Fossa Fumegante", "Naufrágio", "Leito da Cega"],
		"relevo": {"tipo": "comum", "base": 24.0, "amplitude": 88.0, "miudo": 8.0}, "mecanica": "ar",
		"chao": {"tom_a": Color(0.85, 1.0, 1.25), "tom_b": Color(0.7, 0.86, 1.15), "folhas": 0.0, "neve": 900.0, "rocha": Color(0.6, 0.72, 0.95), "claro": 0.45, "basalto": 0.2},
		"arvores": [["antiga", 0.5, [Color("d8476a"), Color("e0703c"), Color("b04a9a")]], ["betula", 0.5, [Color("c04a8a"), Color("e88a4a")]]], "mata": 0.4, "capim": [Color("b0487a"), Color("c8643c"), Color("7a4aa8")], "fartura": 0.7,
		"ceu": {"alto": Color(0.02, 0.1, 0.24), "horizonte": Color(0.06, 0.24, 0.42)}, "sol": Color("8fc4f0"), "luz": 1.25,
		"agua": {"modo": ""}, "lagos": 0,
		"clima": ["fundo"], "fauna": ["tritao", "tritao", "caranguejo", "cervo_abissal"], "pecas": ["crystal_purple", "mineral_pink", "giant_ribs"], "tinta": Color("a8a0ec"),
		"guia": ["Iara", "Última mergulhadora", "woman"], "chefe": "leviana", "chefe_masmorra": "rei_afogado", "tema": "mar",
		"falas": ["Respire fundo. Eu disse fundo.", "As bolhas que sobem do chão são ar bom: fique em cima delas. Leviana canta no leito e o canto fecha três conchas. Abra as três e ela perde a voz.",
			"Segure o pulo para subir. As fumarolas empurram, mas queimam."],
		"objeto": "concha",
	},
	6: {
		"nome": "Ossatura do Mundo", "nivel": 50, "giro": -0.9, "frase": "As pedras lembram o nome de todos.",
		"nomes": ["Casa dos Lapidários", "Fileiras Mudas", "Planalto do Vento", "Porão do Primeiro", "Grande Círculo"],
		"relevo": {"tipo": "platos", "base": 34.0, "amplitude": 110.0, "miudo": 4.0}, "mecanica": "vento",
		"chao": {"tom_a": Color(1.3, 1.16, 0.95), "tom_b": Color(1.1, 0.98, 0.84), "folhas": 0.1, "neve": 130.0, "rocha": Color(1.2, 1.1, 0.98), "claro": 0.3},
		"arvores": [["pinheiro", 0.4, [Color("8a6a4c"), Color("a88458")]], ["seca", 0.6, [Color("b8a890")]]], "mata": 0.1, "capim": [Color("d0ac68"), Color("b8935a")], "fartura": 1.0,
		"ceu": {"alto": Color(0.28, 0.4, 0.6), "horizonte": Color(0.88, 0.84, 0.76)}, "sol": Color("fff0d8"), "luz": 2.3,
		"agua": {"modo": "agua", "raso": Color(0.36, 0.44, 0.52), "fundo": Color(0.06, 0.1, 0.18)}, "lagos": 3,
		"clima": ["ventania", "ventania", "limpo", "nublado", "tempestade"], "fauna": ["sentinela", "sentinela", "druida", "lobo_pedra"], "pecas": ["spire_grey", "column_round", "stalagmite_tall"], "tinta": Color("c8bca8"),
		"guia": ["Bento", "Lapidário cego", "man"], "chefe": "menir", "chefe_masmorra": "primeiro_druida", "tema": "pedra",
		"falas": ["Ouço seus passos. Leves demais para quem carrega tanta gente.", "O Grande Círculo gira a cada mil anos e o guardião gira com ele. Três pedras-mestras o prendem. Vire as três.",
			"O vento daqui empurra. Não lute na beira."],
		"objeto": "pedra-mestra",
	},
	7: {
		"nome": "Reino dos Céus", "nivel": 56, "giro": 0.0, "frase": "Não olhe para baixo. Não há embaixo.",
		"nomes": ["Degrau dos Peregrinos", "Ilha dos Sinos", "Jardim Partido", "Coração da Nuvem", "Ninho da Tormenta"],
		"relevo": {"tipo": "ilhas", "base": 90.0, "amplitude": 60.0, "miudo": 5.0}, "mecanica": "queda",
		"chao": {"tom_a": Color(1.75, 1.5, 1.2), "tom_b": Color(1.5, 1.35, 1.25), "folhas": 0.35, "neve": 900.0, "rocha": Color(1.5, 1.42, 1.35), "claro": 0.4},
		"arvores": [["betula", 0.7, [Color("f2d890"), Color("f0c4a0"), Color("fff0d0")]], ["antiga", 0.3, [Color("f0b0a0"), Color("e8c8d8")]]], "mata": 0.4, "capim": [Color("f0dca0"), Color("e4c48c")], "fartura": 1.0,
		"ceu": {"alto": Color(0.16, 0.36, 0.78), "horizonte": Color(1.0, 0.88, 0.76)}, "sol": Color("fff2d6"), "luz": 2.7,
		"agua": {"modo": "nuvem"}, "lagos": 0,
		"clima": ["ventania", "limpo", "limpo", "tempestade"], "fauna": ["arauto", "arauto", "lobo_trovao", "draco"], "pecas": ["column_round", "crystal_cluster", "urn_square"], "tinta": Color("f4ead8"),
		"guia": ["Aurélio", "Sineiro", "man"], "chefe": "tormenta", "chefe_masmorra": "arcanjo", "tema": "ceu",
		"falas": ["Mais um que subiu achando que era o fim.", "A Tormenta só pousa quando os três sinos tocam. Toque os sinos e vá ao ninho, no norte.",
			"Se cair, a nuvem devolve você. Devolve com raiva."],
		"objeto": "sino",
	},
}


static func ponto(reino: int, nome: String) -> Vector2:
	return (MOLDE[nome] as Vector2).rotated(float(FICHAS[reino].giro))


## Três objetos a acionar: um em cada território e um perto da dungeon.
static func marcos(reino: int) -> Array[Vector2]:
	var giro := float(FICHAS[reino].giro)
	return [ponto(reino, "a") + Vector2(0, -9).rotated(giro), ponto(reino, "b") + Vector2(0, -9).rotated(giro), ponto(reino, "masmorra") + Vector2(-16, 6).rotated(giro)]


static func missao(reino: int, etapa: int) -> Dictionary:
	var f: Dictionary = FICHAS[reino]
	var chefe: String = Criaturas.DADOS[f.chefe].nome
	match etapa:
		0: return {"titulo": f.nome, "texto": "Fale com %s na vila" % f.guia[0], "evento": "guia", "total": 1, "alvo": ponto(reino, "vila") + Vector2(-5, 3)}
		1:
			var alvo := marcos(reino)[0]
			for i in 3:
				if not Jogo.marcos_feitos.has(reino * 10 + i):
					alvo = marcos(reino)[i]
					break
			return {"titulo": "Os três sinais", "texto": "Acione cada %s do reino" % f.objeto, "evento": "marco", "total": 3, "alvo": alvo}
		2: return {"titulo": "O guardião", "texto": "Derrote %s em %s" % [chefe, f.nomes[4]], "evento": f.chefe, "total": 1, "alvo": ponto(reino, "arena")}
	return {"titulo": "Selo conquistado", "texto": "Explore ou volte pelo portal da vila", "evento": "", "total": 1, "alvo": ponto(reino, "vila")}


## Monta a geografia do reino no formato que Regioes usa.
static func geografia(reino: int) -> Dictionary:
	var f: Dictionary = FICHAS[reino]
	var giro := float(f.giro)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 700 + reino
	var chaves := ["vila", "a", "b", "masmorra", "arena"]
	var formas := [Vector2(34, 28), Vector2(30, 26), Vector2(30, 26), Vector2(20, 20), Vector2(30, 30)]
	var regioes := []
	for i in 5:
		var cota: float = f.relevo.base + sorte.randf_range(-6.0, 8.0) if f.relevo.tipo != "ilhas" else float(f.relevo.base) + sorte.randf_range(-14, 14)
		if f.agua.get("modo", "") in ["lodo"]:
			cota = 3.4
		regioes.append({"nome": f.nomes[i], "centro": ponto(reino, chaves[i]), "raio": 24.0, "forma": formas[i], "giro": sorte.randf_range(-0.5, 0.5), "cota": cota,
			"nivel": int(f.nivel) + [0, 2, 3, 4, 5][i], "papel": chaves[i]})
	var caminhos := []
	for par: Array in LIGACOES:
		var a := ponto(reino, par[0])
		var b := ponto(reino, par[1])
		var linha := [a]
		var trechos := maxi(int(a.distance_to(b) / 170.0), 2)
		var lado := (b - a).normalized().orthogonal()
		for k in range(1, trechos):
			linha.append(a.lerp(b, float(k) / trechos) + lado * sorte.randf_range(-62.0, 62.0))
		linha.append(b)
		caminhos.append(linha)
	var fogueiras := []
	for i in 5:
		fogueiras.append(ponto(reino, chaves[i]) + (Vector2(4.5, 1.0) if i == 0 else Vector2(11, 13).rotated(giro + i)))
	for linha: Array in caminhos:
		if linha.size() > 4:
			@warning_ignore("integer_division")
			var k := linha.size() / 2
			fogueiras.append((linha[k] as Vector2) + ((linha[k + 1] as Vector2) - (linha[k - 1] as Vector2)).normalized().orthogonal() * 5.0)
	var lagos := []
	for tentativa in 400:
		if lagos.size() >= int(f.lagos):
			break
		var p := Vector2.from_angle(sorte.randf() * TAU) * sqrt(sorte.randf()) * RAIO * 0.9
		var forma := Vector2(sorte.randf_range(45, 95), sorte.randf_range(45, 95))
		var folga := maxf(forma.x, forma.y) + 26.0
		var livre := caminhos.all(func(l: Array) -> bool:
			for i in l.size() - 1:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])) < folga:
					return false
			return true)
		if livre and not lagos.any(func(o: Dictionary) -> bool: return p.distance_to(o.centro) < folga * 2.2):
			lagos.append({"centro": p, "forma": forma})
	var inimigos := [[f.chefe, ponto(reino, "arena")]]
	for i in [1, 2, 3]:
		for k in 5:
			inimigos.append([f.fauna[(k + i) % (f.fauna as Array).size()], regioes[i].centro + Vector2.from_angle(k * TAU / 5.0 + i) * (13.0 + k % 2 * 6.0), int(regioes[i].nivel)])
	return {"regioes": regioes, "caminhos": caminhos, "lagos": lagos, "fogueiras": fogueiras, "inimigos": inimigos, "fauna": [f.fauna, f.fauna, f.fauna, f.fauna, f.fauna]}
