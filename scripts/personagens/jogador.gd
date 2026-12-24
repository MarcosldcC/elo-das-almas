class_name Jogador
extends Combatente
## Kaion: movimento, combate, almas e câmera em terceira pessoa.

signal recursos_mudaram
signal alvo_mudou(alvo: Combatente)

enum Estado { LIVRE, ATACANDO, ESQUIVANDO, BEBENDO, PRENDENDO, BLOQUEANDO, TECNICA }

const DADOS_CORPO := {
	"corpo": "humano", "base": "man", "tecido": "kaion", "parado": "Idle", "correr": "Jog_Fwd", "cabelo": Color("2a2024"),
	"roupas": {
		"man_ranger": ["Ranger_Pauldron", "Ranger_Arms", "Ranger_Bracers", "Ranger_Body", "Ranger_Belt_1", "Ranger_Belt_2",
			"Ranger_Feet", "Ranger_Legs", "Ranger_Hood"],
		"man_hair": ["Beard_Stubble"],
	},
}
const FOLEGO_ESQUIVA := 22.0
const FOLEGO_PESADO := 26.0
const JANELA_APARAR := 0.22 ## bloquear neste instante apara o golpe
const JANELA_CORRIDA := 0.3 ## atacar logo depois da esquiva usa o golpe de corrida
const TEMPO_ESQUIVA := 0.42
const INVULNERAVEL := 0.3
const ALCANCE_TRAVA := 18.0
const RETORNO_ALMA := 18.0
const SENSIBILIDADE := 0.0026
const FOLEGO_NADO := 5.0 ## por segundo; nadar rápido gasta o dobro
const DANO_AFOGAR := 0.07 ## da vida, por segundo sem fôlego na água
const TROTE := 11.0
const GALOPE := 17.0
const MONTARIA := {"corpo": "fera", "fera": "cervo", "escala": 1.12, "cores": {"Material": Color("6b4630"), "Material.003": Color("a37a55"),
	"Material.001": Color("e2cfb0"), "Material.010": Color("40291c"), "Material.011": Color("1a1310")}}
const GRAVIDADE_NO_MAR := 6.5
const SUBIDA_MAXIMA := 2.2 ## segundos subindo na água antes de precisar tocar o chão
const ALTURA_SELA := 0.97

var folego := 100.0
var mana := 50.0
var alvo: Combatente
var aliados: Array[Criatura] = []

var _estado := Estado.LIVRE
var _tempo_estado := 0.0
var _golpe := {}
var _acertou := false
var _passo_combo := 0
var _eh_pesado := false
var _pos_esquiva := 0.0
var _bloqueio := 0.0 ## há quanto tempo a guarda está erguida
var espera_tecnica := 0.0
var _ultima_chance := true
var _tempo_no_ar := 0.0
var _arma := {}
var _proximo_golpe := false
var _janela_combo := 0.0
var _direcao_esquiva := Vector3.ZERO
var _invulneravel := 0.0
var _sem_folego := 0.0
var _guinada := PI
var _inclinacao := -0.28
var _tremor := 0.0
var _suporte: SpringArm3D
var _camera: Camera3D
var _cervo: Corpo
var _lampiao: OmniLight3D ## acende em dungeon e à noite
var _afogando := 0.0
var _ritmo := 0.0
var montado := false
var ritmo_do_folego := 1.0 ## o frio e o calor dos reinos reduzem
var _guardada := false ## mãos livres para nadar e montar


func _ready() -> void:
	nome = "Kaion"
	aliado = true
	nada = true
	preparar_colisao(1.0)
	if Regioes.reino > 0 and Reinos.FICHAS[Regioes.reino].mecanica == "ar":
		gravidade = GRAVIDADE_NO_MAR
	corpo = Corpo.criar(DADOS_CORPO)
	add_child(corpo)
	_lampiao = OmniLight3D.new()
	_lampiao.light_color = Color("ffd8a8")
	_lampiao.light_energy = 1.5
	_lampiao.omni_range = 11.0
	_lampiao.position = Vector3(0.4, 2.3, 0.3)
	add_child(_lampiao)
	_criar_camera()
	atualizar_arma()
	Jogo.status_mudou.connect(_ao_mudar_status)
	Jogo.subiu_de_nivel.connect(_ao_subir_de_nivel)
	Jogo.almas_mudaram.connect(invocar_almas)
	Jogo.equipamento_mudou.connect(atualizar_arma)
	Opcoes.mudou.connect(func() -> void: _camera.fov = Opcoes.campo_visao)
	restaurar()


func restaurar() -> void:
	desmontar()
	morto = false
	_ultima_chance = true
	_veneno = 0.0
	vida_maxima = Jogo.vida_maxima()
	vida = vida_maxima
	folego = Jogo.folego_maximo()
	mana = Jogo.mana_maxima()
	_estado = Estado.LIVRE
	(corpo as CorpoHumano).reviver()
	vida_mudou.emit()
	recursos_mudaram.emit()


func atualizar_arma() -> void:
	var humano := corpo as CorpoHumano
	_arma = Armas.TIPOS[Jogo.tipo_de_arma()]
	humano.empunhar(_arma.mao_r, _arma.mao_l)
	humano.mostrar_armas(not _guardada)
	var armadura := Jogo.item_em("armadura")
	humano.trocar_tecido(Itens.ARMADURAS[armadura.tipo].tecido if not armadura.is_empty() else "kaion")


func camera() -> Camera3D:
	return _camera


func girar_camera(guinada: float) -> void:
	_guinada = guinada


func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca)


# --- Entrada -----------------------------------------------------------------

func _unhandled_input(evento: InputEvent) -> void:
	if Jogo.bloqueado or morto:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mover_camera((evento as InputEventMouseMotion).relative * SENSIBILIDADE * Opcoes.sensibilidade)
	elif evento.is_action_pressed("travar"):
		_alternar_trava()
	elif evento.is_action_pressed("montar"):
		_alternar_montaria()
	elif evento.is_action_pressed("trocar_alma"):
		Jogo.trocar_alma()
	elif nadando:
		return
	elif montado:
		# Atacar ou esquivar desce da montaria; o próximo toque já é o golpe.
		if evento.is_action_pressed("atacar") or evento.is_action_pressed("ataque_pesado") or evento.is_action_pressed("esquivar"):
			desmontar()
	elif evento.is_action_pressed("atacar"):
		_pedir_golpe()
	elif evento.is_action_pressed("ataque_pesado"):
		_iniciar_pesado()
	elif evento.is_action_pressed("bloquear"):
		_erguer_guarda()
	elif evento.is_action_pressed("tecnica"):
		_usar_tecnica()
	elif evento.is_action_pressed("trocar_arma"):
		_trocar_arma()
	elif evento.is_action_pressed("esquivar"):
		_esquivar()
	elif evento.is_action_pressed("habilidade"):
		_usar_habilidade()
	elif evento.is_action_pressed("pocao"):
		_beber()


func _physics_process(delta: float) -> void:
	_atualizar_camera(delta)
	if morto:
		deslocar(Vector3.ZERO, delta)
		return
	_recuperar(delta)
	_tempo_estado += delta
	_lampiao.visible = Jogo.mundo.masmorra != null or Jogo.mundo.clima.noite() > 0.6
	if _guardada != (nadando or montado):
		_guardada = not _guardada
		(corpo as CorpoHumano).mostrar_armas(not _guardada)
	var direcao := Vector3.ZERO if Jogo.bloqueado else _direcao_pedida()
	if nadando:
		_estado = Estado.LIVRE
		_nadar(direcao, delta)
		return
	_afogando = 0.0
	corpo.rotation.x = lerp_angle(corpo.rotation.x, 0.0, 12.0 * delta)
	if montado:
		_cavalgar(direcao, delta)
		return
	if gravidade < GRAVIDADE and Input.is_action_pressed("esquivar") and not Jogo.bloqueado and _estado == Estado.LIVRE and _tempo_no_ar < SUBIDA_MAXIMA:
		_tempo_no_ar += delta
		velocity.y = 5.5
		floor_snap_length = 0.0
	elif is_on_floor():
		_tempo_no_ar = 0.0
		floor_snap_length = 0.5
	match _estado:
		Estado.LIVRE: _andar(direcao, delta)
		Estado.ATACANDO: _processar_golpe(direcao, delta)
		Estado.ESQUIVANDO: _processar_esquiva(delta)
		Estado.BEBENDO:
			deslocar(direcao * 1.8, delta)
			if _tempo_estado > 0.7:
				_estado = Estado.LIVRE
		Estado.PRENDENDO, Estado.TECNICA: deslocar(Vector3.ZERO, delta)
		Estado.BLOQUEANDO: _guardar_se(direcao, delta)


func _direcao_pedida() -> Vector3:
	var entrada := Input.get_vector("esquerda", "direita", "frente", "tras")
	return Vector3(entrada.x, 0, entrada.y).rotated(Vector3.UP, _guinada)


func _andar(direcao: Vector3, delta: float) -> void:
	var correndo := Input.is_action_pressed("correr") and direcao.length() > 0.5 and folego > 1.0
	var velocidade := Jogo.velocidade() * (1.5 if correndo else 1.0)
	if correndo:
		_gastar_folego(9.0 * delta)
	virar_para(direcao, 14.0 * delta)
	deslocar(direcao * velocidade, delta)
	corpo.mover(direcao.length() * velocidade)


# --- Água e montaria ------------------------------------------------------------

func _nadar(direcao: Vector3, delta: float) -> void:
	var rapido := Input.is_action_pressed("correr") and direcao.length() > 0.5 and folego > 1.0
	var velocidade := Jogo.velocidade() * (1.45 if rapido else 1.0)
	if montado:
		velocidade = TROTE * 0.8
	else:
		_gastar_folego(FOLEGO_NADO * (2.0 if rapido else 1.0) * (1.0 if direcao.length() > 0.3 else 0.4) * delta)
	virar_para(direcao, 6.0 * delta)
	deslocar(direcao * velocidade, delta)
	var andando := direcao.length() * velocidade
	if montado:
		_cervo.mover(andando * 0.7)
		(corpo as CorpoHumano).cavalgar(andando * 0.5)
		return
	(corpo as CorpoHumano).nadar(andando * RITMO_NADO)
	corpo.rotation.x = lerp_angle(corpo.rotation.x, 1.25 if andando > 0.4 else 0.12, 6.0 * delta)
	if folego > 0.0:
		_afogando = 0.0
		return
	# Sem fôlego, a água começa a vencer.
	_afogando += delta
	if _afogando > 1.0:
		_afogando = 0.0
		vida = maxf(vida - vida_maxima * DANO_AFOGAR, 0.0)
		Efeitos.numero(centro() + Vector3.UP, "Sem fôlego", Color("9fd0ff"), 1.0)
		vida_mudou.emit()
		if vida <= 0.0:
			morto = true
			_ao_morrer()
			morreu.emit(self)


func _alternar_montaria() -> void:
	if montado:
		desmontar()
		return
	if Jogo.mundo.masmorra:
		Jogo.aviso.emit("Aqui não", "O cervo não desce escadas")
		return
	if not Jogo.tem_montaria():
		Jogo.aviso.emit("Sem montaria", "Fale com Tomé no Refúgio")
		return
	if _estado != Estado.LIVRE or nadando:
		return
	if rivais().any(func(r: Combatente) -> bool: return r is Criatura and (r as Criatura).em_luta and distancia_ate(r) < 12.0):
		Jogo.aviso.emit("Agora não", "O cervo não se aproxima com inimigos por perto")
		return
	montado = true
	_ritmo = 0.0
	alvo = null
	alvo_mudou.emit(null)
	_cervo = Corpo.criar(MONTARIA)
	add_child(_cervo)
	_cervo.rotation.y = corpo.rotation.y
	corpo.position.y = ALTURA_SELA
	Efeitos.faisca(centro(), Color("ffe3b0"), 24)
	Audio.tocar("esquiva")


func desmontar() -> void:
	if not montado:
		return
	montado = false
	if is_instance_valid(_cervo):
		_cervo.queue_free()
	corpo.position = Vector3.ZERO
	corpo.rotation.x = 0.0


## O cervo ganha velocidade aos poucos e faz curvas largas.
func _cavalgar(direcao: Vector3, delta: float) -> void:
	var galope := Input.is_action_pressed("correr") and folego > 1.0
	var meta := direcao.length() * (GALOPE if galope else TROTE) * (1.08 if Jogo.tem("pes_leves") else 1.0)
	if galope and direcao.length() > 0.5:
		_gastar_folego(6.0 * delta)
	_ritmo = move_toward(_ritmo, meta, (14.0 if meta > _ritmo else 26.0) * delta)
	virar_para(direcao, 5.0 * delta)
	var antes := global_position
	deslocar(frente() * _ritmo, delta)
	# Bateu em árvore ou muro: perde o embalo em vez de patinar.
	var andou := Vector2(global_position.x - antes.x, global_position.z - antes.z).length() / maxf(delta, 0.001)
	if andou < _ritmo * 0.4:
		_ritmo = maxf(andou, 2.0) if meta > 0.0 else andou
	_cervo.mover(_ritmo)
	(corpo as CorpoHumano).cavalgar(_ritmo)


func deitar(giro: float) -> void:
	(corpo as CorpoHumano).mostrar_armas(false)
	(corpo as CorpoHumano).manter("Dormir")
	set_physics_process(false)
	corpo.rotation = Vector3(-PI * 0.5, giro, 0)
	corpo.position = Basis(Vector3.UP, giro) * Vector3(0, 0.12, 0.85)


func levantar() -> void:
	corpo.rotation = Vector3(0, corpo.rotation.y, 0)
	corpo.position = Vector3.ZERO
	(corpo as CorpoHumano).mostrar_armas(true)
	(corpo as CorpoHumano).reviver()
	set_physics_process(true)
	centralizar_camera()


## Mantém o cervo embaixo de quem monta.
func virar_para(direcao: Vector3, peso: float) -> void:
	super(direcao, peso)
	if montado and is_instance_valid(_cervo):
		_cervo.rotation.y = corpo.rotation.y


## Segura Kaion no lugar enquanto ele puxa uma alma.
func prender(ligado: bool) -> void:
	_estado = Estado.PRENDENDO if ligado else Estado.LIVRE
	_tempo_estado = 0.0
	if ligado:
		(corpo as CorpoHumano).gesto("Spell_Simple_Shoot", 0.7, 0.9)


# --- Golpes ------------------------------------------------------------------

func _pedir_golpe() -> void:
	if _estado == Estado.ATACANDO:
		_proximo_golpe = true
	elif _estado == Estado.LIVRE and folego >= 1.0:
		if _pos_esquiva > 0.0:
			_pos_esquiva = 0.0
			_passo_combo = 0
			_iniciar_golpe(_arma.corrida, float(_arma.folego) * 1.4)
			return
		var combo: Array = _arma.combo
		_passo_combo = (_passo_combo + 1) % combo.size() if _janela_combo > 0.0 else 0
		_iniciar_golpe(combo[_passo_combo], _arma.folego)


func _iniciar_pesado() -> void:
	if _estado == Estado.LIVRE and folego >= FOLEGO_PESADO * 0.5:
		_passo_combo = 0
		_iniciar_golpe(_arma.pesado, FOLEGO_PESADO)
		_eh_pesado = true


func _iniciar_golpe(golpe: Dictionary, custo: float) -> void:
	_estado = Estado.ATACANDO
	_eh_pesado = false
	_tempo_estado = 0.0
	_golpe = golpe
	_acertou = false
	_proximo_golpe = false
	_gastar_folego(custo)
	var mira := _alvo_do_golpe()
	if mira:
		virar_para(mira.global_position - global_position, 1.0)
	elif _arma.get("distancia", false):
		virar_para(-_camera.global_basis.z, 1.0)
	else:
		virar_para(_direcao_pedida(), 1.0)
	corpo.atacar(golpe.anim, golpe.prep, golpe.rec)
	var corrente := corpo.find_children("*", "Corrente", true, false)
	if not corrente.is_empty():
		(corrente[0] as Corrente).varrer(corpo.rotation.y, minf(deg_to_rad(golpe.get("abertura", _arma.abertura)), PI * 0.95), golpe.get("alcance", _arma.alcance), float(golpe.prep) + 0.12)
	Audio.tocar("corte")


func _processar_golpe(direcao: Vector3, delta: float) -> void:
	var avanco := Vector3.ZERO
	if _tempo_estado < float(_golpe.prep) and not _arma.get("distancia", false):
		avanco = frente() * float(_golpe.get("avanco", 3.2))
	var mira := _alvo_do_golpe()
	if mira and distancia_ate(mira) < minf(0.6, float(_arma.alcance) * 0.4):
		avanco = Vector3.ZERO
	deslocar(avanco + direcao * 0.6, delta)
	if not _acertou and _tempo_estado >= float(_golpe.prep):
		_acertou = true
		_aplicar_golpe()
	if _tempo_estado >= float(_golpe.prep) + float(_golpe.rec):
		_estado = Estado.LIVRE
		_janela_combo = 0.5
		if _proximo_golpe:
			_pedir_golpe()


func _aplicar_golpe() -> void:
	if _golpe.has("explode"):
		_explodir(_golpe)
		return
	if _golpe.has("tiros"):
		_disparar(_golpe)
		return
	var alcance: float = _golpe.get("alcance", _arma.alcance)
	var abertura := deg_to_rad(_golpe.get("abertura", _arma.abertura))
	Efeitos.arco(centro(), corpo.rotation.y, alcance + 0.5, _cor_do_golpe(), abertura > 1.8)
	if abertura > 2.9:
		Efeitos.arco(centro(), corpo.rotation.y + PI, alcance + 0.5, _cor_do_golpe(), true)
	var feriu := false
	for rival in rivais():
		var d := rival.global_position - global_position
		var alto := absf(d.y)
		d.y = 0.0
		if distancia_ate(rival) > alcance or frente().angle_to(d) > abertura or alto > 3.5 + rival.raio:
			continue
		ferir(rival, float(_golpe.dano), 9.0 if _eh_pesado else 4.0, float(_golpe.get("atordoa", 0.0)))
		feriu = true
	if feriu:
		Audio.tocar("pesado" if _eh_pesado else "golpe")
		tremer(0.22 if _eh_pesado else 0.1)
		Efeitos.congelar(0.07 if _eh_pesado else 0.035)


## Um acerto da arma em alguém: crítico, talentos, sangramento e o que ele devolve.
func ferir(rival: Combatente, multiplicador: float, empurrao := 4.0, atordoa := 0.0, critico_certo := false) -> void:
	var critico := critico_certo or randf() < Jogo.chance_critico()
	var ultimo: bool = _estado == Estado.ATACANDO and not _eh_pesado and _golpe == _arma.combo[-1]
	var dano := Jogo.dano_base() * float(_arma.dano) * multiplicador * randf_range(0.92, 1.08) * (1.8 if critico else 1.0)
	if ultimo and Jogo.tem("golpe_final"):
		dano *= 1.35
	if Jogo.tem("execucao") and rival.vida < rival.vida_maxima * 0.25:
		dano *= 2.0
	rival.receber_dano(dano, global_position, critico, empurrao)
	_depois_de_ferir(rival, dano)
	if atordoa > 0.0:
		rival.atordoar(atordoa)
	Efeitos.faisca(rival.centro(), Color("ffe3b0"))


func _depois_de_ferir(rival: Combatente, dano: float) -> void:
	mana = minf(mana + 5.0, Jogo.mana_maxima())
	var roubo := Jogo.bonus("roubo")
	if roubo > 0.0:
		curar(dano * roubo * 0.01)
	if _arma.has("sangra") and randf() < float(_arma.sangra):
		rival.envenenar(Jogo.dano_base() * 0.22, 5.0, Color("ff5a5f"))
	if Jogo.tem("veneno") and randf() < 0.2:
		rival.envenenar(Jogo.dano_base() * 0.18, 5.0)


func _cor_do_golpe() -> Color:
	var raridade := int(Jogo.item_em("arma").get("raridade", 0))
	return Color("ffd9d0") if raridade < 2 else (Itens.RARIDADES[raridade].cor as Color)


# --- Armas de longe ---------------------------------------------------------------

func _disparar(golpe: Dictionary) -> void:
	var mira := _alvo_do_golpe()
	var direcao := -_camera.global_basis.z
	if mira:
		direcao = mira.centro() - (global_position + Vector3.UP * 1.35)
	else:
		# Compensa a câmera ficar acima do ombro: mira onde ela está olhando.
		direcao = (_camera.global_position + direcao * 30.0) - (global_position + Vector3.UP * 1.35)
	var tiros := int(golpe.tiros)
	for i in tiros:
		var dano := Jogo.dano_base() * float(_arma.dano) * float(golpe.dano)
		var tiro := Projetil.atirar(self, direcao.rotated(Vector3.UP, (i - (tiros - 1) * 0.5) * 0.12), dano, _arma.cor, _arma.get("flecha", false), golpe.get("atravessa", false), mira)
		tiro._critico = Jogo.chance_critico()
		tiro.ao_ferir = _depois_de_ferir


func _explodir(golpe: Dictionary) -> void:
	var mira := _alvo_do_golpe()
	var onde := mira.global_position if mira else global_position + frente() * 7.0
	onde.y = Jogo.mundo.altura(Vector2(onde.x, onde.z))
	_estourar_em(onde, golpe.explode, float(golpe.dano), _arma.cor)
	tremer(0.25)


func _estourar_em(onde: Vector3, alcance: float, multiplicador: float, cor: Color) -> void:
	Efeitos.impacto(onde, alcance, cor)
	Audio.tocar("terremoto", -6.0)
	for rival in rivais():
		if rival.global_position.distance_to(onde) < alcance + rival.raio:
			ferir(rival, multiplicador, 6.0)


# --- Guarda, técnica e troca ---------------------------------------------------------

func _erguer_guarda() -> void:
	if _estado == Estado.LIVRE or (_estado == Estado.ATACANDO and _acertou):
		_estado = Estado.BLOQUEANDO
		_tempo_estado = 0.0
		_bloqueio = 0.0


func _guardar_se(direcao: Vector3, delta: float) -> void:
	_bloqueio += delta
	(corpo as CorpoHumano).manter("Shield_Block" if _arma.mao_l == "tower_shield" else "Sword_Block")
	if alvo:
		virar_para(alvo.global_position - global_position, 10.0 * delta)
	else:
		virar_para(-_camera.global_basis.z, 8.0 * delta)
	deslocar(direcao * 2.2, delta)
	if not Input.is_action_pressed("bloquear") or folego <= 0.0:
		_estado = Estado.LIVRE


func _trocar_arma() -> void:
	if _estado == Estado.LIVRE or (_estado == Estado.ATACANDO and _acertou):
		if Jogo.trocar_de_arma():
			_estado = Estado.LIVRE
			_janela_combo = 0.0
			Audio.tocar("esquiva", -4.0)
			Efeitos.faisca(centro(), Color("ffe3b0"), 10)
		else:
			Jogo.aviso.emit("Sem segunda arma", "Equipe uma reserva em %s" % Opcoes.nome_da_tecla("painel"))


func _usar_tecnica() -> void:
	if _estado != Estado.LIVRE:
		return
	var ficha: Dictionary = _arma.tecnica
	if espera_tecnica > 0.0:
		Jogo.aviso.emit(ficha.nome, "Pronta em %d s" % ceili(espera_tecnica))
		return
	if folego < float(ficha.folego) * 0.6:
		Jogo.aviso.emit("Sem fôlego", ficha.nome)
		return
	_gastar_folego(ficha.folego)
	espera_tecnica = float(ficha.espera) * (0.5 if Jogo.tem("tempestade_de_golpes") else 1.0)
	_estado = Estado.TECNICA
	_tempo_estado = 0.0
	_invulneravel = maxf(_invulneravel, 0.5)
	await Tecnicas.usar(Jogo.tipo_de_arma(), self)
	if is_instance_valid(self) and _estado == Estado.TECNICA:
		_estado = Estado.LIVRE


func _alvo_do_golpe() -> Combatente:
	if alvo and not alvo.morto:
		return alvo
	var melhor: Combatente
	var de_longe: bool = _arma.get("distancia", false)
	var menor: float = float(_arma.alcance) + 1.5
	var direcao := -_camera.global_basis.z if de_longe else _direcao_pedida()
	direcao.y = 0.0
	for rival in rivais():
		var distancia := distancia_ate(rival)
		if direcao.length() > 0.3 and direcao.angle_to(rival.global_position - global_position) > (0.35 if de_longe else 1.4):
			continue
		if distancia < menor:
			menor = distancia
			melhor = rival
	return melhor


# --- Esquiva, poção e habilidade ----------------------------------------------

func _esquivar() -> void:
	var cancelavel := _estado == Estado.ATACANDO and _acertou
	if (_estado != Estado.LIVRE and _estado != Estado.BLOQUEANDO and not cancelavel) or folego < FOLEGO_ESQUIVA * 0.4:
		return
	_estado = Estado.ESQUIVANDO
	_tempo_estado = 0.0
	_invulneravel = INVULNERAVEL
	_direcao_esquiva = _direcao_pedida()
	if _direcao_esquiva.length() < 0.3:
		_direcao_esquiva = frente()
	_direcao_esquiva = _direcao_esquiva.normalized()
	virar_para(_direcao_esquiva, 1.0)
	_gastar_folego(FOLEGO_ESQUIVA * (0.6 if Jogo.tem("esquiva_dupla") else 1.0))
	(corpo as CorpoHumano).gesto("Roll", 2.4, TEMPO_ESQUIVA)
	Audio.tocar("esquiva")


func _processar_esquiva(delta: float) -> void:
	var ritmo := 1.0 - _tempo_estado / TEMPO_ESQUIVA
	deslocar(_direcao_esquiva * (4.0 + 11.0 * ritmo), delta)
	if _tempo_estado >= TEMPO_ESQUIVA:
		_estado = Estado.LIVRE
		_pos_esquiva = JANELA_CORRIDA


func _beber() -> void:
	if _estado != Estado.LIVRE or Jogo.pocoes <= 0 or vida >= vida_maxima:
		return
	Jogo.pocoes -= 1
	_estado = Estado.BEBENDO
	_tempo_estado = 0.0
	(corpo as CorpoHumano).gesto("Consume", 1.6, 0.7)
	curar(vida_maxima * 0.45)
	Efeitos.subida(self, Color("ff8a9b"))
	Audio.tocar("beber")
	recursos_mudaram.emit()


func _usar_habilidade() -> void:
	if _estado != Estado.LIVRE or Jogo.almas.is_empty():
		return
	var tipo: String = Criaturas.DADOS[Jogo.almas[Jogo.alma_ativa].t].habilidade
	var custo: float = Criaturas.HABILIDADES[tipo].mana
	if mana < custo:
		Jogo.aviso.emit("Mana insuficiente", "Golpes que acertam recuperam mana")
		return
	mana -= custo
	(corpo as CorpoHumano).gesto("Spell_Simple_Shoot", 1.4, 0.5)
	Habilidades.usar(tipo, self)
	recursos_mudaram.emit()


# --- Dano recebido -------------------------------------------------------------

func receber_dano(valor: float, origem: Vector3, critico := false, forca_empurrao := 4.0) -> bool:
	if Jogo.bloqueado:
		return false
	if _invulneravel > 0.0:
		_esquiva_perfeita()
		return false
	if _estado == Estado.BLOQUEANDO and frente().angle_to((origem - global_position) * Vector3(1, 0, 1)) < 1.3:
		valor = _segurar_golpe(valor, origem)
		if valor <= 0.0:
			return false
	valor *= Jogo.dano_que_passa()
	if valor >= vida and _ultima_chance and Jogo.tem("inabalavel"):
		_ultima_chance = false
		valor = vida - 1.0
		_invulneravel = 1.5
		Efeitos.numero(centro() + Vector3.UP, "Inabalável", Color("ffd45e"), 1.3)
	if not super(valor, origem, critico, forca_empurrao):
		return false
	desmontar()
	_invulneravel = 0.35
	tremer(0.3)
	Audio.tocar("dor")
	if _estado != Estado.ATACANDO and not morto:
		(corpo as CorpoHumano).gesto("Hit_Chest", 1.5, 0.25)
	return true


## Devolve o dano que passa da guarda. No tempo certo, apara e abre o inimigo.
func _segurar_golpe(valor: float, origem: Vector3) -> float:
	Efeitos.faisca(centro() + frente() * 0.6, Color("fff0c0"), 16)
	Audio.tocar("golpe", -2.0)
	if _bloqueio < JANELA_APARAR:
		Efeitos.numero(centro() + Vector3.UP, "Aparou", Color("ffd45e"), 1.2)
		Efeitos.camera_lenta(0.4, 0.3)
		for rival in rivais():
			if rival.global_position.distance_to(origem) < 1.5 and distancia_ate(rival) < 5.0:
				rival.atordoar(1.6)
				if Jogo.tem("contra_ataque"):
					rival.receber_dano(valor * 2.0, global_position, true)
		return 0.0
	var segura: float = _arma.bloqueio
	_gastar_folego(clampf(valor / vida_maxima * 120.0 * (1.2 - segura), 6.0, 60.0))
	tremer(0.12)
	return valor * (1.0 - segura)


## Esquivar no instante do golpe desacelera o tempo e devolve fôlego e mana.
func _esquiva_perfeita() -> void:
	if _estado != Estado.ESQUIVANDO:
		return
	_invulneravel = 0.5
	folego = minf(folego + FOLEGO_ESQUIVA, Jogo.folego_maximo())
	mana = minf(mana + 12.0, Jogo.mana_maxima())
	Efeitos.numero(centro() + Vector3.UP, "Esquiva perfeita", Color("8fe0ff"), 1.1)
	Efeitos.camera_lenta(0.35, 0.45)


func _ao_morrer() -> void:
	alvo = null
	alvo_mudou.emit(null)
	(corpo as CorpoHumano).gesto("Death01", 1.0, 2.0)
	Audio.tocar("morte")


# --- Almas aliadas ---------------------------------------------------------------

func invocar_almas() -> void:
	for antigo in aliados:
		if is_instance_valid(antigo):
			antigo.queue_free()
	aliados.clear()
	for presa in Jogo.almas:
		_invocar(presa)


func _invocar(presa: Dictionary) -> void:
	var alma := Criatura.nova(presa.t, true, int(presa.n), Jogo.forma_da_alma(presa))
	Jogo.mundo.add_child(alma)
	alma.global_position = global_position - frente() * 1.8 + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-1.5, 1.5))
	alma.morreu.connect(_ao_perder_alma.bind(presa))
	aliados.append(alma)
	Efeitos.faisca(alma.centro(), Corpo.COR_ESPECTRAL, 26)


## Almas caídas voltam sozinhas depois de um tempo, se ainda estiverem presas.
func _ao_perder_alma(alma: Combatente, presa: Dictionary) -> void:
	await get_tree().create_timer(RETORNO_ALMA).timeout
	if is_instance_valid(alma) and alma in aliados:
		aliados.erase(alma)
		alma.queue_free()
		_invocar(presa)


# --- Recursos ------------------------------------------------------------------

func _recuperar(delta: float) -> void:
	_invulneravel = maxf(_invulneravel - delta, 0.0)
	_janela_combo = maxf(_janela_combo - delta, 0.0)
	_pos_esquiva = maxf(_pos_esquiva - delta, 0.0)
	espera_tecnica = maxf(espera_tecnica - delta, 0.0)
	_sem_folego = maxf(_sem_folego - delta, 0.0)
	if _sem_folego <= 0.0 and not nadando and _estado != Estado.BLOQUEANDO:
		folego = minf(folego + 38.0 * ritmo_do_folego * delta, Jogo.folego_maximo())
	mana = minf(mana + (3.2 if Jogo.tem("mana_viva") else 1.6) * delta, Jogo.mana_maxima())
	recursos_mudaram.emit()


func _gastar_folego(valor: float) -> void:
	folego = maxf(folego - valor, 0.0)
	_sem_folego = 0.55


func _ao_mudar_status() -> void:
	var nova := float(Jogo.vida_maxima())
	vida = minf(vida + maxf(nova - vida_maxima, 0.0), nova)
	vida_maxima = nova
	vida_mudou.emit()


func _ao_subir_de_nivel(_nivel: int) -> void:
	vida_maxima = Jogo.vida_maxima()
	curar(vida_maxima)
	Efeitos.subida(self, Color("ffd45e"))
	Audio.tocar("nivel")


# --- Câmera --------------------------------------------------------------------

func _criar_camera() -> void:
	_suporte = SpringArm3D.new()
	_suporte.top_level = true
	_suporte.spring_length = 5.6
	_suporte.collision_mask = 1
	_suporte.margin = 0.25
	var esfera := SphereShape3D.new()
	esfera.radius = 0.2
	_suporte.shape = esfera
	add_child(_suporte)
	_camera = Camera3D.new()
	_camera.fov = Opcoes.campo_visao
	_camera.far = Mundo.VISTA_LONGE
	_suporte.add_child(_camera)


func _mover_camera(quanto: Vector2) -> void:
	_guinada -= quanto.x
	_inclinacao = clampf(_inclinacao - quanto.y * (-1.0 if Opcoes.inverter_y else 1.0), -1.25, 0.45)


func _atualizar_camera(delta: float) -> void:
	if not Jogo.bloqueado:
		var olhar := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
		_mover_camera(olhar * 3.0 * delta * Opcoes.sensibilidade)
	if alvo:
		if alvo.morto or distancia_ate(alvo) > ALCANCE_TRAVA * 1.3:
			alvo = null
			alvo_mudou.emit(null)
		else:
			var d := alvo.global_position - global_position
			_guinada = lerp_angle(_guinada, atan2(-d.x, -d.z), 6.0 * delta)
			_inclinacao = lerpf(_inclinacao, -0.32, 3.0 * delta)
	var foco := global_position + Vector3.UP * (2.35 if montado else 1.65)
	if nadando:
		foco.y = maxf(foco.y, Terreno.NIVEL_AGUA + 0.9)
	_suporte.spring_length = lerpf(_suporte.spring_length, 7.6 if montado else 5.6, 3.0 * delta)
	_suporte.global_position = _suporte.global_position.lerp(foco, minf(18.0 * delta, 1.0))
	_suporte.global_rotation = Vector3(_inclinacao, _guinada, 0)
	# Encurralado na parede, a câmera entraria na cabeça dele.
	corpo.visible = _suporte.get_hit_length() > 1.0
	_tremor = maxf(_tremor - 1.1 * delta, 0.0)
	_camera.h_offset = randf_range(-1, 1) * _tremor * 0.4
	_camera.v_offset = randf_range(-1, 1) * _tremor * 0.4


func _alternar_trava() -> void:
	if alvo:
		alvo = null
	else:
		var menor := ALCANCE_TRAVA
		for rival in rivais():
			var distancia := distancia_ate(rival)
			var angulo := (-_camera.global_basis.z).angle_to(rival.global_position - _camera.global_position)
			if angulo < 0.9 and distancia < menor:
				menor = distancia
				alvo = rival
	alvo_mudou.emit(alvo)


func centralizar_camera() -> void:
	_suporte.global_position = global_position + Vector3.UP * 1.65
	_camera.make_current()
