class_name Tutorial
extends PanelContainer
## Ensina uma coisa por vez, na hora em que ela serve, e segue quando a pessoa faz.

## ação, o que dizer, quando aparece (nome de uma condição ou vazio).
const PASSOS := [
	["", "Mexa o mouse para olhar em volta", ""], ["andar", "Ande", ""], ["correr", "Segure para correr. O fôlego é a barra amarela", ""], ["interagir", "Chegue perto de Tomé e converse", "perto_de_tome"],
	["trilha", "Perdido? Chame a trilha de almas até o objetivo", "com_missao"], ["montar", "Chame o cervo para viajar mais rápido", "com_missao"], ["travar", "Trave a mira no inimigo", "com_inimigo"],
	["atacar", "Golpeie. Repita no ritmo para encadear a sequência", "com_inimigo"], ["esquivar", "Esquive quando o inimigo brilhar em vermelho", "com_inimigo"], ["ataque_pesado", "Golpe pesado: lento, forte e empurra", "com_inimigo"],
	["bloquear", "Segure para bloquear. No instante do golpe, você apara", "com_inimigo"], ["tecnica", "Use a técnica da sua arma", "com_inimigo"], ["pocao", "Beba uma poção quando estiver ferido", "ferido"],
	["painel", "Gaste seus pontos de nível e veja sua bolsa", "com_pontos"], ["mapa", "Abra o mapa: fogueiras, lugares e o objetivo", "com_missao"], ["trocar_arma", "Troque de arma no meio da luta", "com_reserva"],
]

var _letra: PanelContainer
var _texto: Label
var _mostrado := -1
var _olhou := 0.0
var _guinada := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Estilo.painel_simples(26, 18))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	add_child(linha)
	_letra = Estilo.tecla("")
	linha.add_child(_letra)
	_texto = Estilo.texto("", 23)
	linha.add_child(_texto)
	visible = false


func _process(_delta: float) -> void:
	var j := Jogo.jogador
	if not Opcoes.tutorial_ligado or not is_instance_valid(j) or Jogo.bloqueado or Jogo.tutorial >= PASSOS.size():
		visible = false
		return
	var passo: Array = PASSOS[Jogo.tutorial]
	visible = passo[2] == "" or _cabe(passo[2], j)
	if not visible:
		# Um passo que ainda não cabe não segura os seguintes.
		for i in range(Jogo.tutorial + 1, PASSOS.size()):
			if not Jogo.tutorial_feitos.has(i) and PASSOS[i][2] != "" and _cabe(PASSOS[i][2], j):
				passo = PASSOS[i]
				visible = true
				_mostrar(i, passo)
				if _fez(passo[0], j):
					Jogo.tutorial_feitos[i] = true
				return
		return
	_mostrar(Jogo.tutorial, passo)
	if _fez(passo[0], j) or Jogo.tutorial_feitos.has(Jogo.tutorial):
		Audio.tocar("clique", -4.0)
		Jogo.tutorial += 1
		while Jogo.tutorial_feitos.has(Jogo.tutorial):
			Jogo.tutorial += 1


func _mostrar(qual: int, passo: Array) -> void:
	if qual == _mostrado:
		return
	_mostrado = qual
	_olhou = 0.0
	var nome := ""
	if passo[0] == "":
		nome = "Mouse"
	elif passo[0] == "andar":
		nome = "".join(["frente", "esquerda", "tras", "direita"].map(Opcoes.nome_da_tecla))
	else:
		nome = Opcoes.nome_da_tecla(passo[0])
	(_letra.get_node("Letra") as Label).text = nome
	_texto.text = passo[1]
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 290)


func _fez(acao: String, j: Jogador) -> bool:
	if acao == "":
		_olhou += absf(angle_difference(_guinada, j._guinada))
		_guinada = j._guinada
		return _olhou > 1.6 and _olhou < 1000.0
	if acao == "andar":
		return Input.get_vector("esquerda", "direita", "frente", "tras").length() > 0.5
	if acao == "interagir":
		return Jogo.missao > 0
	return Input.is_action_just_pressed(acao)


func _cabe(quando: String, j: Jogador) -> bool:
	match quando:
		"perto_de_tome": return Jogo.missao == 0
		"com_missao": return Jogo.missao > 0
		"com_inimigo": return j.rivais().any(func(r: Combatente) -> bool: return r is Criatura and (r as Criatura).em_luta and j.distancia_ate(r) < 14.0)
		"ferido": return j.vida < j.vida_maxima * 0.6 and Jogo.pocoes > 0
		"com_pontos": return Jogo.pontos > 0
		"com_reserva": return not Jogo.item_em("reserva").is_empty()
	return true
