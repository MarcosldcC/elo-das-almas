class_name Armas
## Os oito estilos de luta. Cada golpe: anim, prep (até o impacto), rec (pausa), dano e, se preciso,
## alcance e abertura próprios. "atributo" é o que aumenta o dano da arma.

const TIPOS := {
	"espada": {
		"nome": "Espada e escudo", "resumo": "Equilibrada. O escudo segura quase todo o dano.", "atributo": "forca",
		"mao_r": "broadsword", "mao_l": "tower_shield", "dano": 1.0, "alcance": 2.1, "abertura": 75.0, "folego": 7.0, "bloqueio": 0.85, "critico": 0.0,
		"combo": [
			{"anim": "Sword_Combo_A", "prep": 0.16, "rec": 0.24, "dano": 1.0}, {"anim": "Sword_Combo_B", "prep": 0.15, "rec": 0.24, "dano": 1.05},
			{"anim": "Sword_Combo_C", "prep": 0.24, "rec": 0.3, "dano": 1.5}, {"anim": "Shield_Bash", "prep": 0.2, "rec": 0.34, "dano": 1.2, "atordoa": 0.6}],
		"pesado": {"anim": "Sword_Slam", "prep": 0.42, "rec": 0.42, "dano": 2.4, "atordoa": 0.35},
		"corrida": {"anim": "Sword_Dash", "prep": 0.2, "rec": 0.3, "dano": 1.6, "avanco": 9.0},
		"tecnica": {"nome": "Investida do Baluarte", "texto": "Avança com o escudo e atordoa", "folego": 30.0, "espera": 9.0},
	},
	"pesada": {
		"nome": "Montante", "resumo": "Lenta e brutal. Cada golpe pega vários de uma vez.", "atributo": "forca",
		"mao_r": "broad_greatsword", "mao_l": "", "dano": 1.75, "alcance": 2.9, "abertura": 100.0, "folego": 13.0, "bloqueio": 0.55, "critico": 0.0,
		"combo": [
			{"anim": "Sword_Sweep", "prep": 0.42, "rec": 0.34, "dano": 1.0}, {"anim": "Sword_Combo_C", "prep": 0.38, "rec": 0.36, "dano": 1.15},
			{"anim": "Sword_Slam", "prep": 0.5, "rec": 0.5, "dano": 1.7, "atordoa": 0.4}],
		"pesado": {"anim": "Sword_Slam_Charged", "prep": 0.8, "rec": 0.55, "dano": 2.7, "alcance": 3.4, "atordoa": 0.8},
		"corrida": {"anim": "Leap", "prep": 0.42, "rec": 0.4, "dano": 1.6, "avanco": 10.0, "abertura": 120.0},
		"tecnica": {"nome": "Redemoinho", "texto": "Gira a lâmina três vezes em volta", "folego": 40.0, "espera": 11.0},
	},
	"machado": {
		"nome": "Machado de guerra", "resumo": "Quebra a guarda e faz os fortes cambalearem.", "atributo": "forca",
		"mao_r": "bearded_axe", "mao_l": "", "dano": 1.45, "alcance": 2.4, "abertura": 80.0, "folego": 11.0, "bloqueio": 0.5, "critico": 0.05,
		"combo": [
			{"anim": "Chop", "prep": 0.32, "rec": 0.3, "dano": 1.0, "atordoa": 0.15}, {"anim": "Sword_Combo_B", "prep": 0.28, "rec": 0.3, "dano": 1.1},
			{"anim": "Sword_Slam", "prep": 0.44, "rec": 0.45, "dano": 1.8, "atordoa": 0.5}],
		"pesado": {"anim": "Sword_Sweep", "prep": 0.62, "rec": 0.45, "dano": 2.5, "abertura": 170.0, "atordoa": 0.5},
		"corrida": {"anim": "Sword_Dash", "prep": 0.26, "rec": 0.34, "dano": 1.7, "avanco": 8.0},
		"tecnica": {"nome": "Fenda", "texto": "Racha o chão em linha reta", "folego": 36.0, "espera": 10.0},
	},
	"adagas": {
		"nome": "Adagas gêmeas", "resumo": "Rápidas, baratas de fôlego e boas de crítico.", "atributo": "agilidade",
		"mao_r": "silver_dagger", "mao_l": "silver_dagger", "dano": 0.58, "alcance": 1.7, "abertura": 70.0, "folego": 4.0, "bloqueio": 0.3, "critico": 0.12,
		"combo": [
			{"anim": "Punch_Jab", "prep": 0.1, "rec": 0.13, "dano": 1.0}, {"anim": "Punch_Cross", "prep": 0.1, "rec": 0.13, "dano": 1.0},
			{"anim": "Sword_Combo_A", "prep": 0.11, "rec": 0.14, "dano": 1.1}, {"anim": "Sword_Combo_B", "prep": 0.11, "rec": 0.14, "dano": 1.1},
			{"anim": "Claw_Lunge", "prep": 0.18, "rec": 0.24, "dano": 2.0}],
		"pesado": {"anim": "Spin_Low", "prep": 0.28, "rec": 0.26, "dano": 2.6, "abertura": 180.0},
		"corrida": {"anim": "Claw_Lunge", "prep": 0.16, "rec": 0.2, "dano": 2.2, "avanco": 12.0},
		"tecnica": {"nome": "Dança das Lâminas", "texto": "Atravessa os inimigos cortando cinco vezes", "folego": 26.0, "espera": 8.0},
	},
	"lanca": {
		"nome": "Lança", "resumo": "Mantém o inimigo longe com estocadas.", "atributo": "agilidade",
		"mao_r": "*lanca", "mao_l": "", "dano": 1.05, "alcance": 3.7, "abertura": 28.0, "folego": 7.0, "bloqueio": 0.45, "critico": 0.04,
		"combo": [
			{"anim": "Sword_Lunge", "prep": 0.2, "rec": 0.2, "dano": 1.0}, {"anim": "Sword_Lunge", "prep": 0.18, "rec": 0.2, "dano": 1.05},
			{"anim": "Sword_Sweep", "prep": 0.36, "rec": 0.3, "dano": 1.3, "abertura": 110.0}],
		"pesado": {"anim": "Sword_Dash", "prep": 0.4, "rec": 0.38, "dano": 2.5, "avanco": 7.0, "alcance": 4.3},
		"corrida": {"anim": "Sword_Lunge", "prep": 0.18, "rec": 0.28, "dano": 1.7, "avanco": 11.0},
		"tecnica": {"nome": "Lança do Trovão", "texto": "Arremessa um raio que atravessa tudo", "folego": 32.0, "espera": 9.0},
	},
	"karambit": {
		"nome": "Karambit", "resumo": "Garras curvas: cada corte deixa o alvo sangrando.", "atributo": "agilidade",
		"mao_r": "*karambit", "mao_l": "*karambit", "dano": 0.64, "alcance": 1.6, "abertura": 80.0, "folego": 4.5, "bloqueio": 0.25, "critico": 0.08, "sangra": 0.35,
		"combo": [
			{"anim": "Zombie_Scratch", "prep": 0.14, "rec": 0.16, "dano": 1.0}, {"anim": "Punch_Cross", "prep": 0.1, "rec": 0.14, "dano": 1.0},
			{"anim": "Claw_Lunge", "prep": 0.17, "rec": 0.2, "dano": 1.5}, {"anim": "Spin_Low", "prep": 0.22, "rec": 0.24, "dano": 1.8, "abertura": 180.0}],
		"pesado": {"anim": "Claw_Lunge", "prep": 0.3, "rec": 0.28, "dano": 2.9, "avanco": 8.0},
		"corrida": {"anim": "Claw_Lunge", "prep": 0.14, "rec": 0.2, "dano": 2.0, "avanco": 13.0},
		"tecnica": {"nome": "Passo Sombrio", "texto": "Surge nas costas do alvo com crítico certo", "folego": 28.0, "espera": 7.0},
	},
	"corrente": {
		"nome": "Corrente de lâminas", "resumo": "Lâminas nas duas pontas: alcança longe, em toda a volta.", "atributo": "agilidade",
		"mao_r": "*corrente", "mao_l": "", "dano": 0.92, "alcance": 4.6, "abertura": 120.0, "folego": 9.0, "bloqueio": 0.2, "critico": 0.04,
		"combo": [
			{"anim": "Sword_Combo_A", "prep": 0.26, "rec": 0.26, "dano": 1.0}, {"anim": "Sword_Combo_B", "prep": 0.26, "rec": 0.26, "dano": 1.0},
			{"anim": "Spin_Whirlwind", "prep": 0.36, "rec": 0.34, "dano": 1.5, "abertura": 180.0}],
		"pesado": {"anim": "Spin_Twohand", "prep": 0.5, "rec": 0.36, "dano": 2.1, "abertura": 180.0, "alcance": 5.4},
		"corrida": {"anim": "Throw", "prep": 0.24, "rec": 0.3, "dano": 1.5, "alcance": 6.0, "abertura": 30.0},
		"tecnica": {"nome": "Ciclone de Aço", "texto": "Puxa os inimigos para perto e corta todos", "folego": 38.0, "espera": 11.0},
	},
	"cajado": {
		"nome": "Cajado", "resumo": "Orbes à distância. Fica mais forte com Espírito.", "atributo": "espirito", "distancia": true,
		"mao_r": "crystal_staff", "mao_l": "", "dano": 0.85, "alcance": 18.0, "abertura": 40.0, "folego": 5.0, "bloqueio": 0.3, "critico": 0.0, "cor": Color("8fd0ff"),
		"combo": [
			{"anim": "Spell_Simple_Shoot", "prep": 0.2, "rec": 0.2, "dano": 1.0, "tiros": 1}, {"anim": "Spell_Simple_Shoot", "prep": 0.18, "rec": 0.2, "dano": 1.0, "tiros": 1},
			{"anim": "Throw", "prep": 0.3, "rec": 0.3, "dano": 0.7, "tiros": 3}],
		"pesado": {"anim": "Sword_Slam", "prep": 0.55, "rec": 0.4, "dano": 2.0, "explode": 4.2},
		"corrida": {"anim": "Spell_Simple_Shoot", "prep": 0.14, "rec": 0.2, "dano": 0.8, "tiros": 2},
		"tecnica": {"nome": "Chuva de Estrelas", "texto": "Oito impactos caem em volta do alvo", "folego": 24.0, "espera": 12.0},
	},
	"arco": {
		"nome": "Arco", "resumo": "Flechas velozes. O tiro pesado atravessa a fila.", "atributo": "agilidade", "distancia": true,
		"mao_r": "", "mao_l": "*arco", "dano": 0.95, "alcance": 26.0, "abertura": 40.0, "folego": 6.0, "bloqueio": 0.2, "critico": 0.1, "cor": Color("ffe0a0"), "flecha": true,
		"combo": [
			{"anim": "Atirar", "prep": 0.3, "rec": 0.2, "dano": 1.0, "tiros": 1}, {"anim": "Atirar", "prep": 0.26, "rec": 0.2, "dano": 1.0, "tiros": 1},
			{"anim": "Atirar", "prep": 0.34, "rec": 0.28, "dano": 0.75, "tiros": 3}],
		"pesado": {"anim": "Atirar", "prep": 0.7, "rec": 0.3, "dano": 2.7, "tiros": 1, "atravessa": true},
		"corrida": {"anim": "Atirar", "prep": 0.16, "rec": 0.2, "dano": 1.1, "tiros": 1},
		"tecnica": {"nome": "Chuva de Flechas", "texto": "Cobre uma área com flechas", "folego": 30.0, "espera": 11.0},
	},
}
