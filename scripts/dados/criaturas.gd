class_name Criaturas
## Ficha de cada criatura. Ajuste o equilíbrio do jogo aqui.
##
## Ataques: tipo corpo (na frente), area (em volta), salto (cai no alvo) ou projetil.
## nada = atravessa água funda; quem não tem isso para na margem. fogo = a chuva machuca.
## prep = segundos de aviso antes do golpe; rec = pausa depois; dano = multiplicador.

const _VESTE := ["Ranger_Arms", "Ranger_Bracers", "Ranger_Body", "Ranger_Belt_1", "Ranger_Feet", "Ranger_Legs"]
const _VESTE_CAPUZ := _VESTE + ["Ranger_Hood", "Ranger_Belt_2"]
const _VESTE_NOBRE := _VESTE + ["Ranger_Pauldron", "Ranger_Belt_2"]

## Tudo que existe: Umbraval mais os reinos, as dungeons e o abismo.
static var DADOS: Dictionary = _UMBRAVAL.merged(Bestiario.criar())

const _UMBRAVAL := {
	"lobo": {
		"nada": true, "nome": "Lobo das Cinzas", "familia": "Fera do bosque", "nivel": 3, "vida": 42, "dano": 8, "velocidade": 4.2, "alcance": 2.0,
		"corpo": "fera", "fera": "lobo", "escala": 1.0, "habilidade": "investida",
		"cores": {"Main": Color("3c3633"), "Main_Light": Color("7d726a"), "Nose": Color("1a1616"), "Eyes_Black": Color("ffb03a")},
		"ataques": [{"tipo": "corpo", "prep": 0.55, "rec": 0.9, "dano": 1.0}],
	},
	"aranha": {
		"nome": "Fiandeira da Mata", "familia": "Fera do bosque", "nivel": 5, "vida": 95, "dano": 12, "velocidade": 3.4, "alcance": 2.2,
		"corpo": "fera", "fera": "aranha", "escala": 1.0, "habilidade": "viscoso",
		"cores": {"Material": Color("3a2c33"), "Material.001": Color("ff4a3a")},
		"ataques": [
			{"tipo": "corpo", "prep": 0.6, "rec": 0.8, "dano": 1.0},
			{"tipo": "salto", "prep": 0.9, "rec": 1.0, "dano": 1.3, "raio": 2.4},
		],
	},
	"cervo": {
		"nada": true, "nome": "Cernavo", "titulo": "O Cervo Afogado", "familia": "Guardião do lago", "nivel": 6, "vida": 850, "dano": 20,
		"velocidade": 4.6, "alcance": 3.6, "corpo": "fera", "fera": "cervo", "escala": 1.35, "habilidade": "viscoso", "chefe": true,
		"cores": {"Material": Color("33424f"), "Material.003": Color("6c8396"), "Material.001": Color("d8e6f0"), "Material.010": Color("26323c"), "Material.011": Color("141a20")},
		"reforco": "lobo",
		"ataques": [
			{"tipo": "corpo", "prep": 0.7, "rec": 0.9, "dano": 1.0},
			{"tipo": "salto", "prep": 1.1, "rec": 1.3, "dano": 1.4, "raio": 4.0},
			{"tipo": "area", "prep": 1.1, "rec": 1.1, "dano": 1.2, "raio": 5.0},
		],
	},
	"esquecido": {
		"nome": "Esquecido", "familia": "Morto sem nome", "nivel": 6, "vida": 150, "dano": 14, "velocidade": 3.0, "alcance": 2.0,
		"corpo": "humano", "base": "skeleton", "escala": 1.0, "habilidade": "investida", "mao_r": ["rusted_blade"],
		"parado": "Zombie_Idle", "andar": "Zombie_Walk", "correr": "Jog_Fwd", "morte": "Death_Collapse",
		"ataques": [
			{"tipo": "corpo", "prep": 0.55, "rec": 0.8, "dano": 1.0, "anim": "Sword_Combo_A"},
			{"tipo": "corpo", "prep": 0.8, "rec": 0.9, "dano": 1.4, "anim": "Sword_Slam"},
		],
	},
	"ladrao": {
		"nada": true, "nome": "Ladrão de Covas", "familia": "Morto sem descanso", "nivel": 7, "vida": 130, "dano": 16, "velocidade": 4.9, "alcance": 2.0,
		"corpo": "humano", "base": "wight_man", "tecido": "ladrao", "roupas": {"man_ranger": _VESTE_CAPUZ}, "escala": 1.0,
		"habilidade": "investida", "mao_r": ["silver_dagger"], "parado": "Sword_Idle", "morte": "Death01",
		"ataques": [
			{"tipo": "corpo", "prep": 0.4, "rec": 0.7, "dano": 0.8, "anim": "Sword_Combo_B"},
			{"tipo": "salto", "prep": 0.75, "rec": 0.9, "dano": 1.2, "raio": 2.2, "anim": "Leap"},
		],
	},
	"velador": {
		"solitario": true, "nome": "Velador dos Mortos", "familia": "Conjurador", "nivel": 8, "vida": 130, "dano": 18, "velocidade": 2.6, "alcance": 13.0,
		"corpo": "humano", "base": "wight_man", "tecido": "velador", "roupas": {"man_ranger": ["Ranger_Arms", "Ranger_Body", "Ranger_Feet", "Ranger_Legs", "Penitent_Cowl"]},
		"escala": 1.05, "habilidade": "orbes", "mao_r": ["skull_staff"], "morte": "Death_Collapse",
		"ataques": [{"tipo": "projetil", "prep": 0.8, "rec": 1.5, "dano": 1.0, "anim": "Spell_Simple_Shoot"}],
	},
	"ossario": {
		"nome": "Dom Ossário", "titulo": "O Último Vigia", "familia": "Guardião do cemitério", "nivel": 10, "vida": 2300, "dano": 28,
		"velocidade": 3.6, "alcance": 3.2, "corpo": "humano", "base": "wight_man", "tecido": "ossario",
		"roupas": {"man_ranger": _VESTE_NOBRE, "horned_helm": []}, "escala": 1.5, "habilidade": "terremoto",
		"mao_r": ["bearded_axe"], "mao_l": ["tower_shield"], "parado": "Sword_Idle", "morte": "Death_Collapse", "chefe": true, "reforco": "esquecido",
		"ataques": [
			{"tipo": "corpo", "prep": 0.6, "rec": 0.7, "dano": 1.0, "anim": "Sword_Combo_A"},
			{"tipo": "area", "prep": 1.0, "rec": 1.0, "dano": 1.3, "raio": 5.0, "anim": "Sword_Sweep"},
			{"tipo": "salto", "prep": 1.0, "rec": 1.2, "dano": 1.6, "raio": 4.0, "anim": "Leap"},
		],
	},
	"golem": {
		"fogo": true, "solitario": true, "nome": "Casco de Basalto", "familia": "Filho da caldeira", "nivel": 11, "vida": 380, "dano": 24, "velocidade": 2.4, "alcance": 2.8,
		"corpo": "golem", "escala": 1.0, "cor": Color("ff6a2b"), "habilidade": "terremoto",
		"ataques": [
			{"tipo": "corpo", "prep": 0.8, "rec": 1.0, "dano": 1.0},
			{"tipo": "area", "prep": 1.2, "rec": 1.2, "dano": 1.3, "raio": 4.0},
		],
	},
	"vorgath": {
		"fogo": true, "nome": "Vorgath", "titulo": "Coração da Caldeira", "familia": "Guardião do fogo", "nivel": 13, "vida": 3100, "dano": 37,
		"velocidade": 2.8, "alcance": 4.8, "corpo": "golem", "escala": 2.2, "cor": Color("ff4a1c"), "habilidade": "terremoto", "chefe": true,
		"reforco": "golem",
		"ataques": [
			{"tipo": "corpo", "prep": 0.8, "rec": 0.9, "dano": 1.0},
			{"tipo": "area", "prep": 1.2, "rec": 1.1, "dano": 1.4, "raio": 7.0},
			{"tipo": "salto", "prep": 1.3, "rec": 1.4, "dano": 1.6, "raio": 5.5},
			{"tipo": "projetil", "prep": 0.8, "rec": 0.8, "dano": 0.8},
		],
	},
	"aldric": {
		"nada": true, "nome": "Aldric", "titulo": "O Usurpador", "familia": "Traidor", "nivel": 18, "vida": 5600, "dano": 44, "velocidade": 5.0, "alcance": 3.2,
		"corpo": "humano", "base": "man", "tecido": "aldric", "cabelo": Color("8a6a3c"), "metal": Color("e0a93f"),
		"roupas": {"man_ranger": _VESTE_NOBRE, "man_hair": ["Hair_Man_Long", "Beard_Short"], "man_headgear": ["Crown_Tines"]},
		"mao_r": ["broad_greatsword"], "parado": "Sword_Idle", "escala": 1.22, "morte": "Death01", "habilidade": "terremoto",
		"chefe": true, "reforco": "",
		"ataques": [
			{"tipo": "corpo", "prep": 0.5, "rec": 0.5, "dano": 0.9, "anim": "Sword_Combo_A"},
			{"tipo": "corpo", "prep": 0.7, "rec": 0.6, "dano": 1.3, "anim": "Sword_Slam"},
			{"tipo": "area", "prep": 0.9, "rec": 0.8, "dano": 1.2, "raio": 5.5, "anim": "Sword_Sweep"},
			{"tipo": "salto", "prep": 0.85, "rec": 1.0, "dano": 1.5, "raio": 4.0, "anim": "Leap"},
			{"tipo": "projetil", "prep": 0.6, "rec": 0.6, "dano": 0.8, "anim": "Spell_Simple_Shoot"},
		],
	},
}

const HABILIDADES := {
	"viscoso": {"nome": "Teia Viva", "mana": 25.0, "texto": "Prende e corrói quem estiver em volta"},
	"investida": {"nome": "Bote Sombrio", "mana": 20.0, "texto": "Atravessa os inimigos à frente"},
	"orbes": {"nome": "Lamentos Famintos", "mana": 28.0, "texto": "Três orbes que perseguem o alvo"},
	"terremoto": {"nome": "Peso do Colosso", "mana": 40.0, "texto": "Impacto que fere e atordoa em área"},
	"nevasca": {"nome": "Hálito Branco", "mana": 30.0, "texto": "Congela e fere quem estiver em volta"},
	"veneno": {"nome": "Ferrão", "mana": 24.0, "texto": "Envenena todos por perto durante seis segundos"},
	"sopro": {"nome": "Sopro de Brasa", "mana": 34.0, "texto": "Cone de fogo à frente"},
	"mare": {"nome": "Maré Alta", "mana": 32.0, "texto": "Empurra os inimigos e cura você"},
	"raio": {"nome": "Mão do Trovão", "mana": 38.0, "texto": "Raios caem nos cinco inimigos mais próximos"},
	"cura": {"nome": "Benção Torta", "mana": 36.0, "texto": "Cura você e suas almas"},
}
