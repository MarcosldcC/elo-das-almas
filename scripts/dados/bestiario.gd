class_name Bestiario
## Criaturas dos sete reinos, das dungeons e do abismo.
##
## Além dos ataques de Criaturas: linha (atravessa em linha reta), chuva (vários círculos
## em volta do alvo) e sopro (cone à frente).

## Ajuste geral, medido com testes/equilibrio.tscn -- todos.
const VIDA_DE_CHEFE := 2.3
const DANO_DE_CHEFE := 1.5
const VIDA_COMUM := 1.3
const _V := ["Ranger_Arms", "Ranger_Bracers", "Ranger_Body", "Ranger_Belt_1", "Ranger_Feet", "Ranger_Legs"]
const _MANTO := ["Ranger_Arms", "Ranger_Body", "Ranger_Feet", "Ranger_Legs", "Penitent_Cowl"]
const _NOBRE := _V + ["Ranger_Pauldron", "Ranger_Belt_2"]


static func criar() -> Dictionary:
	var d := {}
	_comuns(d)
	for tipo: String in d:
		d[tipo].vida = int(d[tipo].vida * VIDA_COMUM)
	_guardioes(d)
	_masmorras(d)
	_abismo(d)
	return d


static func _golpe(dano := 1.0, prep := 0.5, rec := 0.8, anim := "") -> Dictionary:
	return {"tipo": "corpo", "prep": prep, "rec": rec, "dano": dano, "anim": anim}


static func _area(raio: float, dano := 1.3, prep := 1.0, anim := "") -> Dictionary:
	return {"tipo": "area", "prep": prep, "rec": 1.0, "dano": dano, "raio": raio, "anim": anim}


static func _salto(raio: float, dano := 1.4, prep := 0.95, anim := "Leap") -> Dictionary:
	return {"tipo": "salto", "prep": prep, "rec": 1.0, "dano": dano, "raio": raio, "anim": anim}


static func _tiro(dano := 0.9, prep := 0.7, quantos := 1) -> Dictionary:
	return {"tipo": "projetil", "prep": prep, "rec": 1.1, "dano": dano, "anim": "Spell_Simple_Shoot", "quantos": quantos}


static func _linha(dano := 1.4, longe := 11.0, prep := 0.8, anim := "Sword_Dash") -> Dictionary:
	return {"tipo": "linha", "prep": prep, "rec": 1.0, "dano": dano, "longe": longe, "raio": 1.5, "anim": anim}


static func _chuva(quantos := 6, dano := 1.0, prep := 1.1) -> Dictionary:
	return {"tipo": "chuva", "prep": prep, "rec": 1.2, "dano": dano, "quantos": quantos, "raio": 2.4, "anim": "Sword_Slam"}


static func _sopro(dano := 1.5, longe := 9.0, prep := 1.0) -> Dictionary:
	return {"tipo": "sopro", "prep": prep, "rec": 1.2, "dano": dano, "longe": longe, "anim": "Spell_Simple_Shoot"}


## Parte comum das fichas. "extra" completa ou troca o que for preciso.
static func _bicho(nome: String, familia: String, nivel: int, vida: int, dano: int, velocidade: float, alcance: float, habilidade: String, ataques: Array, extra: Dictionary) -> Dictionary:
	return {"nome": nome, "familia": familia, "nivel": nivel, "vida": vida, "dano": dano, "velocidade": velocidade, "alcance": alcance, "habilidade": habilidade,
		"ataques": ataques, "escala": 1.0}.merged(extra, true)


static func _lobo(cor: Color, clara: Color, olhos: Color, escala := 1.1) -> Dictionary:
	return {"corpo": "fera", "fera": "lobo", "escala": escala, "nada": true, "cores": {"Main": cor, "Main_Light": clara, "Nose": Color("1a1616"), "Eyes_Black": olhos}}


static func _aranha(cor: Color, olhos: Color, escala := 1.1) -> Dictionary:
	return {"corpo": "fera", "fera": "aranha", "escala": escala, "cores": {"Material": cor, "Material.001": olhos}}


static func _cervo(cor: Color, clara: Color, galhada: Color, escala := 1.2) -> Dictionary:
	return {"corpo": "fera", "fera": "cervo", "escala": escala, "nada": true, "cores": {"Material": cor, "Material.003": clara, "Material.001": galhada, "Material.010": cor.darkened(0.3), "Material.011": Color("141a20")}}


static func _dragao(cor: Color, barriga: Color, asas: Color, escala := 1.0) -> Dictionary:
	return {"corpo": "fera", "fera": "dragao", "escala": escala, "nada": true, "voa": true, "cores": {"Main": cor, "Belly": barriga, "Claws": Color("2a2420"), "Wings": asas, "Eyes": Color("ffd23a")}}


static func _golem(brasa: Color, pedra: Color, escala := 1.0) -> Dictionary:
	return {"corpo": "golem", "escala": escala, "cor": brasa, "pedra": pedra, "solitario": true}


static func _gente(base: String, tecido: String, tinta: Color, armas: Array, extra := {}) -> Dictionary:
	var mulher := base == "woman"
	return {"corpo": "humano", "base": base, "tecido": tecido, "tinta": tinta, "roupas": {("woman_ranger" if mulher else "man_ranger"): _V}, "mao_r": armas, "parado": "Sword_Idle", "morte": "Death01"}.merged(extra, true)


static func _conjurador(tecido: String, tinta: Color, cajado := "skull_staff") -> Dictionary:
	return _gente("wight_man", tecido, tinta, [cajado], {"roupas": {"man_ranger": _MANTO}, "parado": "Idle", "morte": "Death_Collapse", "solitario": true})


static func _comuns(d: Dictionary) -> void:
	d.lobo_neve = _bicho("Lobo da Geada", "Matilha branca", 20, 300, 34, 5.4, 2.1, "nevasca", [_golpe(1.0, 0.45, 0.7), _salto(2.4)], _lobo(Color("dfe6ee"), Color("ffffff"), Color("6fc4ff")))
	d.gelado = _bicho("Gelado", "Viajante que parou", 21, 380, 38, 2.8, 2.2, "nevasca", [_golpe(1.0, 0.6, 0.8, "Sword_Combo_A"), _area(3.2, 1.2, 1.0, "Sword_Sweep")],
		_gente("wight_man", "guarda", Color("a8c8e8"), ["rusted_blade"], {"parado": "Zombie_Idle", "andar": "Zombie_Walk", "morte": "Death_Collapse"}))
	d.golem_gelo = _bicho("Coração de Geleira", "Gelo vivo", 23, 900, 52, 2.4, 2.9, "nevasca", [_golpe(1.0, 0.8, 0.9), _area(4.4, 1.3, 1.2)], _golem(Color("6fd0ff"), Color("a8c4dc")))
	d.escorpiao = _bicho("Ferrão de Areia", "Praga do deserto", 26, 460, 46, 4.2, 2.3, "veneno", [_golpe(1.0, 0.45, 0.7), _salto(2.6)], _aranha(Color("a87a44"), Color("ffcf4a"), 1.0))
	d.saqueador = _bicho("Saqueador", "Bando do vento", 27, 420, 50, 4.8, 3.4, "investida", [_golpe(1.0, 0.45, 0.7, "Sword_Lunge"), _linha(1.4, 9.0)],
		_gente("man", "ladrao", Color("e8c890"), ["*lanca"], {"nada": true, "roupas": {"man_ranger": _V + ["Ranger_Hood", "Ranger_Belt_2"]}}))
	d.mumia = _bicho("Escriba Ressecado", "Corte do sol morto", 28, 560, 54, 2.7, 13.0, "orbes", [_tiro(0.9, 0.8, 3), _golpe(1.2, 0.6, 0.8, "Zombie_Scratch")], _conjurador("velador", Color("e8d0a0")))
	d.afogado = _bicho("Afogado", "Filho do lodo", 32, 640, 60, 3.0, 2.1, "mare", [_golpe(1.0, 0.55, 0.7, "Zombie_Scratch"), _salto(2.4)],
		_gente("wight_man", "ladrao", Color("8a7a70"), [], {"parado": "Zombie_Idle", "andar": "Zombie_Walk", "morte": "Death_Collapse", "nada": true}))
	d.aranha_lodo = _bicho("Tecelã do Brejo", "Olhos na água", 33, 720, 62, 4.0, 2.4, "veneno", [_golpe(1.0, 0.5, 0.7), _salto(2.8), _tiro(0.7, 0.8)], _aranha(Color("4a3a44"), Color("e06aff"), 1.3))
	d.bruxa = _bicho("Benzedeira Torta", "Irmandade da vela", 34, 560, 64, 3.0, 13.0, "cura", [_tiro(0.9, 0.7, 2), _chuva(4, 0.9)],
		_gente("woman", "runa", Color("8a5a78"), ["crystal_staff"], {"roupas": {"woman_ranger": _V, "woman_hair": ["Hair_Woman_Long"]}, "cabelo": Color("c8c0c0"), "parado": "Idle", "solitario": true}))
	d.golem_magma = _bicho("Fornalha Andante", "Pedra acesa", 38, 1500, 84, 2.6, 3.0, "terremoto", [_golpe(1.0, 0.8, 0.9), _area(4.8, 1.3, 1.2), _tiro(0.8, 0.8)], _golem(Color("ff5a1c"), Color("3c2c2a"), 1.15).merged({"fogo": true}))
	d.lobo_brasa = _bicho("Cão de Brasa", "Caça da cratera", 39, 820, 76, 5.8, 2.2, "sopro", [_golpe(1.0, 0.42, 0.6), _sopro(1.2, 6.0, 0.8)], _lobo(Color("2a1a18"), Color("a8401c"), Color("ff7a1a"), 1.2).merged({"fogo": true}, true).merged({"nada": false}, true))
	d.cultista = _bicho("Fogueiro", "Culto de Ignar", 40, 760, 80, 3.6, 12.0, "sopro", [_tiro(1.0, 0.6), _chuva(5, 0.9), _sopro(1.3, 7.0)], _conjurador("velador", Color("b04a30")))
	d.tritao = _bicho("Lanceiro Abissal", "Guarda da cega", 44, 1050, 92, 4.6, 3.6, "mare", [_golpe(1.0, 0.42, 0.7, "Sword_Lunge"), _linha(1.4, 11.0)],
		_gente("wight_man", "guarda", Color("6fa8d8"), ["*lanca"], {"nada": true, "roupas": {"man_ranger": _NOBRE}}))
	d.caranguejo = _bicho("Carapaça Funda", "Andarilho do leito", 45, 1500, 98, 3.0, 2.6, "terremoto", [_golpe(1.0, 0.6, 0.8), _area(4.0, 1.3)], _aranha(Color("a8405a"), Color("8fe8ff"), 1.7).merged({"solitario": true, "nada": true}))
	d.cervo_abissal = _bicho("Galhada de Coral", "Rebanho afogado", 46, 1300, 96, 5.0, 3.0, "mare", [_golpe(1.1, 0.6, 0.8), _salto(3.0)], _cervo(Color("24486a"), Color("5a90b8"), Color("ff8a6a"), 1.05).merged({"solitario": true}))
	d.sentinela = _bicho("Sentinela Muda", "Fileira de pedra", 50, 2300, 118, 2.5, 3.0, "terremoto", [_golpe(1.0, 0.8, 0.9), _area(4.6, 1.3, 1.1), _salto(4.0, 1.5, 1.2)], _golem(Color("ffc45a"), Color("b0a490"), 1.1))
	d.druida = _bicho("Lapidário", "Voz do círculo", 51, 1150, 112, 3.4, 13.0, "raio", [_tiro(1.0, 0.7, 2), _chuva(6, 1.0)], _conjurador("tome", Color("d8c8a8"), "crystal_staff"))
	d.lobo_pedra = _bicho("Lobo de Xisto", "Matilha do planalto", 52, 1250, 116, 5.6, 2.2, "investida", [_golpe(1.0, 0.42, 0.6), _salto(2.6)], _lobo(Color("8a7a68"), Color("c8b8a0"), Color("ffd24a"), 1.25))
	d.arauto = _bicho("Arauto", "Coro da tormenta", 56, 1600, 134, 5.0, 2.8, "raio", [_golpe(1.0, 0.4, 0.6, "Sword_Combo_A"), _golpe(1.3, 0.55, 0.7, "Sword_Sweep"), _linha(1.4, 12.0)],
		_gente("man", "aldric", Color("fff0c8"), ["broadsword"], {"mao_l": ["tower_shield"], "roupas": {"man_ranger": _NOBRE, "visored_barbute": []}, "nada": true}))
	d.lobo_trovao = _bicho("Lobo do Trovão", "Matilha da nuvem", 57, 1500, 130, 6.2, 2.3, "raio", [_golpe(1.0, 0.4, 0.6), _linha(1.3, 10.0, 0.7), _salto(2.8)], _lobo(Color("4a4a78"), Color("c8c8ff"), Color("fff27a"), 1.3))
	d.draco = _bicho("Draco", "Cria da tormenta", 58, 1900, 138, 5.4, 3.0, "sopro", [_golpe(1.0, 0.5, 0.7), _sopro(1.3, 8.0), _tiro(0.9, 0.6)], _dragao(Color("5a6aa8"), Color("e0d8f0"), Color("8a9ae0"), 0.8).merged({"solitario": true}))


static func _chefe(d: Dictionary, chave: String, titulo: String, reforco: String, ficha: Dictionary) -> void:
	d[chave] = ficha.merged({"titulo": titulo, "chefe": true, "reforco": reforco, "vida": int(ficha.vida * VIDA_DE_CHEFE), "dano": int(ficha.dano * DANO_DE_CHEFE)}, true)


static func _guardioes(d: Dictionary) -> void:
	_chefe(d, "hjorna", "Mãe da Matilha Branca", "lobo_neve", _bicho("Hjorna", "Guardiã da geada", 25, 6200, 62, 6.0, 3.8, "nevasca",
		[_golpe(1.0, 0.5, 0.6), _linha(1.5, 14.0, 0.85), _area(6.0, 1.3, 1.1), _chuva(6, 1.0)], _lobo(Color("f0f5fa"), Color("ffffff"), Color("4fb8ff"), 2.5)))
	_chefe(d, "khazur", "O Rei que o Sol Esqueceu", "mumia", _bicho("Khazur", "Guardião da areia", 31, 8800, 76, 4.2, 4.0, "orbes",
		[_golpe(1.0, 0.5, 0.6, "Sword_Combo_A"), _golpe(1.3, 0.7, 0.6, "Sword_Slam"), _chuva(8, 1.0), _linha(1.5, 13.0), _tiro(0.8, 0.6, 5)],
		_gente("wight_man", "aldric", Color("f0c878"), ["bearded_axe"], {"escala": 1.55, "metal": Color("ffcf4a"), "roupas": {"man_ranger": _NOBRE, "man_headgear": ["Crown_Tines"]}})))
	_chefe(d, "mae_lodo", "A que Chama os Afogados", "afogado", _bicho("Mãe do Lodo", "Guardiã do brejo", 37, 11500, 90, 3.6, 12.0, "cura",
		[_tiro(0.8, 0.6, 5), _chuva(9, 1.0), _area(6.0, 1.4, 1.1, "Sword_Sweep"), _golpe(1.2, 0.5, 0.6, "Zombie_Scratch")],
		_gente("woman", "runa", Color("6a4a58"), ["skull_staff"], {"escala": 1.7, "cabelo": Color("3a2a30"), "roupas": {"woman_ranger": _V, "woman_hair": ["Hair_Woman_Long"]}, "parado": "Idle", "nada": true})))
	_chefe(d, "ignar", "O Sono da Cratera", "lobo_brasa", _bicho("Ignar", "Guardião da cinza", 43, 15000, 108, 5.0, 5.0, "sopro",
		[_golpe(1.0, 0.55, 0.6), _sopro(1.6, 13.0, 1.1), _chuva(9, 1.1), _salto(5.5, 1.6, 1.2)], _dragao(Color("7a2018"), Color("e08a3a"), Color("b83a1c"), 2.1).merged({"fogo": true})))
	_chefe(d, "leviana", "A Cega do Leito", "tritao", _bicho("Leviana", "Guardiã do abismo d'água", 49, 19000, 124, 4.8, 4.4, "mare",
		[_golpe(1.0, 0.45, 0.6, "Sword_Lunge"), _linha(1.5, 15.0, 0.8), _tiro(0.8, 0.6, 6), _area(7.0, 1.4, 1.2, "Sword_Sweep")],
		_gente("woman", "guarda", Color("78c0f0"), ["*lanca"], {"escala": 1.7, "cabelo": Color("e8f4ff"), "roupas": {"woman_ranger": _NOBRE, "woman_hair": ["Hair_Woman_Long"], "woman_headgear": ["Circlet"]}, "nada": true})))
	_chefe(d, "menir", "O que Segura o Céu", "sentinela", _bicho("Menir", "Guardião da pedra", 55, 25000, 148, 3.0, 5.4, "terremoto",
		[_golpe(1.0, 0.8, 0.7), _area(8.0, 1.4, 1.2), _salto(6.0, 1.7, 1.3), _chuva(10, 1.0), _linha(1.4, 13.0, 1.0)], _golem(Color("ffc45a"), Color("c8bca4"), 2.7)))
	_chefe(d, "tormenta", "Dona do Primeiro Trovão", "draco", _bicho("Tormenta", "Guardiã dos céus", 61, 32000, 168, 6.0, 5.2, "raio",
		[_golpe(1.0, 0.5, 0.5), _sopro(1.6, 14.0, 1.0), _chuva(12, 1.0, 1.0), _linha(1.6, 18.0, 0.9), _salto(6.0, 1.6, 1.1)], _dragao(Color("3a3f7a"), Color("d8d0ff"), Color("6a78e8"), 2.4)))


static func _masmorras(d: Dictionary) -> void:
	_chefe(d, "bispo", "Confessor das Catacumbas", "esquecido", _bicho("Bispo sem Rosto", "Dono das catacumbas", 12, 3000, 34, 3.4, 13.0, "cura",
		[_tiro(0.9, 0.7, 3), _chuva(6, 1.0), _area(5.0, 1.3, 1.0, "Sword_Sweep")], _conjurador("ossario", Color("d8c0c8")).merged({"escala": 1.45}, true)))
	_chefe(d, "rei_oco", "Coroa sem Cabeça", "gelado", _bicho("Rei Oco", "Senhor da geleira", 26, 6800, 66, 3.8, 3.8, "nevasca",
		[_golpe(1.0, 0.55, 0.6, "Sword_Combo_A"), _golpe(1.5, 0.8, 0.7, "Sword_Slam"), _area(6.0, 1.3, 1.0, "Sword_Sweep"), _salto(4.5, 1.6, 1.0)],
		_gente("wight_man", "ossario", Color("b0d4f4"), ["broad_greatsword"], {"escala": 1.6, "roupas": {"man_ranger": _NOBRE, "horned_helm": []}})))
	_chefe(d, "rainha_tocas", "Ventre do Deserto", "escorpiao", _bicho("Rainha das Tocas", "Mãe dos ferrões", 32, 9400, 80, 4.4, 4.2, "veneno",
		[_golpe(1.0, 0.5, 0.6), _salto(5.0, 1.6, 1.1), _chuva(7, 1.0), _tiro(0.8, 0.6, 4)], _aranha(Color("6a4424"), Color("ffdc5a"), 2.7)))
	_chefe(d, "colosso_lodo", "O que o Brejo Engoliu", "aranha_lodo", _bicho("Colosso de Lodo", "Entulho vivo", 38, 13000, 94, 2.8, 4.8, "terremoto",
		[_golpe(1.0, 0.8, 0.7), _area(7.0, 1.4, 1.2), _chuva(8, 1.0)], _golem(Color("c86aff"), Color("4c3c40"), 2.3)))
	_chefe(d, "ferreiro_infernal", "Martelo de Ignar", "cultista", _bicho("Gorm", "Ferreiro da garganta", 44, 16500, 114, 4.2, 3.8, "sopro",
		[_golpe(1.0, 0.5, 0.5, "Chop"), _golpe(1.5, 0.75, 0.6, "Sword_Slam"), _linha(1.5, 13.0), _chuva(8, 1.0), _area(6.0, 1.3, 1.0, "Sword_Sweep")],
		_gente("man", "ossario", Color("c05a38"), ["bearded_axe"], {"escala": 1.65, "roupas": {"man_ranger": _NOBRE, "horned_helm": []}})))
	_chefe(d, "rei_afogado", "Capitão sem Porto", "caranguejo", _bicho("Rei Afogado", "Senhor do naufrágio", 50, 21000, 130, 4.4, 3.8, "mare",
		[_golpe(1.0, 0.45, 0.5, "Sword_Combo_B"), _golpe(1.3, 0.6, 0.6, "Sword_Sweep"), _linha(1.5, 14.0), _tiro(0.8, 0.6, 6)],
		_gente("wight_man", "guarda", Color("6a9ad8"), ["black_longsword"], {"escala": 1.6, "nada": true, "roupas": {"man_ranger": _NOBRE, "man_headgear": ["Crown_Tines"]}, "metal": Color("8ac8e0")})))
	_chefe(d, "primeiro_druida", "O que Empilhou o Mundo", "druida", _bicho("O Primeiro", "Fundador do círculo", 56, 27000, 152, 3.8, 14.0, "raio",
		[_tiro(0.8, 0.5, 6), _chuva(12, 1.0), _area(7.0, 1.4, 1.1, "Sword_Sweep"), _salto(5.0, 1.5, 1.0)], _conjurador("tome", Color("fff0d0"), "crystal_staff").merged({"escala": 1.7}, true)))
	_chefe(d, "arcanjo", "Asas Vendidas", "arauto", _bicho("Seraph Partido", "O que caiu para cima", 62, 34000, 172, 5.6, 4.0, "raio",
		[_golpe(1.0, 0.4, 0.45, "Sword_Combo_A"), _golpe(1.2, 0.5, 0.5, "Sword_Combo_C"), _linha(1.6, 17.0, 0.7), _chuva(10, 1.0, 1.0), _salto(5.0, 1.6, 0.9)],
		_gente("man", "aldric", Color("ffffff"), ["broad_greatsword"], {"escala": 1.6, "cabelo": Color("fff0c0"), "roupas": {"man_ranger": _NOBRE, "man_hair": ["Hair_Man_Long"], "man_headgear": ["Crown_Tines"]}})))


## Chefes do abismo. O nível real vem do andar.
static func _abismo(d: Dictionary) -> void:
	_chefe(d, "carcereiro", "Chave de Todas as Portas", "esquecido", _bicho("Carcereiro", "Primeiro portão", 22, 6000, 58, 3.6, 3.6, "terremoto",
		[_golpe(1.0, 0.55, 0.6, "Chop"), _area(5.5, 1.3, 1.0, "Sword_Sweep"), _salto(4.0, 1.5)], _gente("wight_man", "guarda", Color("b8a8a0"), ["bearded_axe"], {"escala": 1.6, "roupas": {"man_ranger": _NOBRE, "visored_barbute": []}})))
	_chefe(d, "gemea", "Metade de um Juramento", "", _bicho("Gêmea", "Segundo portão", 30, 5200, 66, 5.4, 2.8, "investida",
		[_golpe(0.8, 0.35, 0.4, "Sword_Combo_A"), _golpe(1.0, 0.4, 0.4, "Sword_Combo_C"), _linha(1.3, 11.0, 0.6)],
		_gente("woman", "ladrao", Color("d87a8a"), ["silver_dagger"], {"escala": 1.25, "mao_l": ["silver_dagger"], "cabelo": Color("f0e0e0"), "roupas": {"woman_ranger": _NOBRE, "woman_hair": ["Hair_Woman_Long"]}})))
	_chefe(d, "devorador", "Fome sem Dono", "aranha", _bicho("Devorador", "Terceiro portão", 38, 13500, 92, 4.6, 4.6, "veneno",
		[_golpe(1.0, 0.5, 0.5), _salto(6.0, 1.6, 1.1), _tiro(0.8, 0.6, 6), _chuva(8, 1.0)], _aranha(Color("1e1620"), Color("ff3a5a"), 3.0)))
	_chefe(d, "cavaleiro_vazio", "Armadura sem Homem", "ladrao", _bicho("Cavaleiro Vazio", "Quarto portão", 46, 18000, 114, 5.0, 4.0, "orbes",
		[_golpe(1.0, 0.45, 0.5, "Sword_Combo_A"), _golpe(1.5, 0.7, 0.6, "Sword_Slam"), _linha(1.6, 15.0, 0.7), _area(6.5, 1.3, 0.9, "Sword_Sweep")],
		_gente("wight_man", "ossario", Color("6a5a88"), ["broad_greatsword"], {"escala": 1.7, "roupas": {"man_ranger": _NOBRE, "horned_helm": []}})))
	_chefe(d, "dragao_osso", "O que Voou por Último", "draco", _bicho("Osso de Dragão", "Quinto portão", 54, 25000, 144, 5.2, 5.0, "sopro",
		[_golpe(1.0, 0.5, 0.5), _sopro(1.6, 14.0, 1.0), _chuva(10, 1.0), _salto(6.0, 1.6, 1.1)], _dragao(Color("d8ccb4"), Color("8a7a68"), Color("5a4a48"), 2.2)))
	_chefe(d, "rainha", "A Rainha sem Nome", "cavaleiro_sombra", _bicho("Rainha sem Nome", "Fundo do abismo", 64, 48000, 182, 5.6, 4.4, "orbes",
		[_golpe(1.0, 0.4, 0.4, "Sword_Combo_A"), _golpe(1.3, 0.5, 0.5, "Sword_Combo_C"), _linha(1.6, 18.0, 0.7), _tiro(0.8, 0.5, 8), _chuva(14, 1.0, 1.0), _area(8.0, 1.4, 1.0, "Sword_Sweep"), _sopro(1.5, 13.0, 0.9)],
		_gente("woman", "aldric", Color("c08ac8"), ["black_longsword"], {"escala": 1.75, "cabelo": Color("f4f0ff"), "metal": Color("ffd45a"), "roupas": {"woman_ranger": _NOBRE, "woman_hair": ["Hair_Woman_Long"], "woman_headgear": ["Crown_Tines"]}})))
	d.cavaleiro_sombra = _bicho("Sombra da Corte", "Guarda da rainha", 60, 2200, 140, 4.8, 2.8, "orbes", [_golpe(1.0, 0.45, 0.6, "Sword_Combo_A"), _linha(1.3, 11.0)],
		_gente("wight_man", "ossario", Color("7a5a90"), ["broadsword"], {"mao_l": ["tower_shield"], "roupas": {"man_ranger": _NOBRE, "visored_barbute": []}}))
