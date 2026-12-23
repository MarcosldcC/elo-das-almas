class_name Missoes
## Fio da história. "evento" é o nome passado a Jogo.avancar_se().

const LISTA := [
	{"titulo": "Acorde", "texto": "Fale com Tomé no Refúgio", "evento": "falar_tome", "total": 1, "alvo": Regioes.D_REFUGIO + Vector2(-5, 69)},
	{"titulo": "Do zero", "texto": "Derrote Lobos das Cinzas na mata", "evento": "lobo", "total": 3, "alvo": Regioes.BOSQUE},
	{"titulo": "O primeiro elo", "texto": "Derrote um inimigo e prenda a alma dele", "evento": "alma", "total": 1, "alvo": Regioes.BOSQUE},
	{"titulo": "Fragmento da água", "texto": "Derrote Cernavo, o Cervo Afogado", "evento": "cervo", "total": 1, "alvo": Regioes.D_LAGO + Vector2(-62, 2)},
	{"titulo": "Fragmento do osso", "texto": "Derrote Dom Ossário no cemitério", "evento": "ossario", "total": 1, "alvo": Regioes.D_CEMITERIO + Vector2(70, -8)},
	{"titulo": "Fragmento do fogo", "texto": "Derrote Vorgath na Caldeira", "evento": "vorgath", "total": 1, "alvo": Regioes.D_CALDEIRA + Vector2(-60, -72)},
	{"titulo": "A lâmina partida", "texto": "Leve os 3 fragmentos para Brasa", "evento": "falar_brasa", "total": 1, "alvo": Regioes.D_REFUGIO + Vector2(11, 80)},
	{"titulo": "O traidor", "texto": "Enfrente Aldric no Trono Partido", "evento": "aldric", "total": 1, "alvo": Regioes.D_TRONO + Vector2(28, -88)},
	{"titulo": "Fim do capítulo 1", "texto": "Explore Umbraval livremente", "evento": "", "total": 1, "alvo": Regioes.REFUGIO},
]
const MISSAO_FORJA := 6
const MISSAO_TRONO := 7
