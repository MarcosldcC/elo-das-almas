class_name Talentos
## Árvore de habilidades: três ramos, um ponto por nível. Cada talento pede o anterior do ramo.

const RAMOS := {
	"Guerreiro": ["pele_dura", "folego_longo", "golpe_final", "contra_ataque", "sede", "inabalavel", "colosso"],
	"Caçador": ["pes_leves", "olho_clinico", "esquiva_dupla", "veneno", "tesoureiro", "execucao", "tempestade_de_golpes"],
	"Elo": ["voz_mansa", "laco_forte", "mana_viva", "quarta_tentativa", "eco", "quinta_vaga", "comunhao"],
}
const DADOS := {
	"pele_dura": ["Pele dura", "10% menos dano recebido"], "folego_longo": ["Fôlego longo", "+30 de fôlego"], "golpe_final": ["Golpe final", "O último golpe da sequência dá 35% a mais"],
	"contra_ataque": ["Contra-ataque", "Aparar no tempo certo devolve o dano em dobro"], "sede": ["Sede de batalha", "Matar cura 8% da vida"],
	"inabalavel": ["Inabalável", "Uma vez por descanso, sobrevive a um golpe fatal"], "colosso": ["Colosso", "+15% de vida e de dano"],
	"pes_leves": ["Pés leves", "8% mais rápido a pé e montado"], "olho_clinico": ["Olho clínico", "+8% de chance de crítico"], "esquiva_dupla": ["Esquiva dupla", "Esquivar gasta 40% menos fôlego"],
	"veneno": ["Lâmina suja", "Golpes têm 20% de chance de envenenar"], "tesoureiro": ["Tesoureiro", "+30% de ouro e itens melhores em baús"],
	"execucao": ["Execução", "Dano em dobro em quem está com menos de 25% da vida"], "tempestade_de_golpes": ["Tempestade de golpes", "Técnicas voltam na metade do tempo"],
	"voz_mansa": ["Voz mansa", "+10% de chance de captura"], "laco_forte": ["Laço forte", "Almas têm 25% mais vida"], "mana_viva": ["Mana viva", "Mana volta duas vezes mais rápido"],
	"quarta_tentativa": ["Insistência", "Uma tentativa a mais por alma"], "eco": ["Eco", "Poderes das almas dão 30% a mais"], "quinta_vaga": ["Elo aberto", "Uma vaga de alma a mais"],
	"comunhao": ["Comunhão", "Almas ganham o dobro de experiência e 25% de dano"],
}


static func pode(chave: String, tidos: Array[String]) -> bool:
	if chave in tidos:
		return false
	for ramo: Array in RAMOS.values():
		var i := ramo.find(chave)
		if i >= 0:
			return i == 0 or ramo[i - 1] in tidos
	return false
