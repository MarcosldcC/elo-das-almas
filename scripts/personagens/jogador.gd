class_name Jogador
extends Combatente
## Kaion: movimento, combate, almas e câmera em terceira pessoa.

signal recursos_mudaram
signal alvo_mudou(alvo: Combatente)

enum Estado { LIVRE, ATACANDO, ESQUIVANDO, BEBENDO, PRENDENDO }

const DADOS_CORPO := {
	"corpo": "humano", "base": "man", "tecido": "kaion", "parado": "Idle", "correr": "Jog_Fwd", "cabelo": Color("2a2024"),
	"roupas": {
		"man_ranger": ["Ranger_Pauldron", "Ranger_Arms", "Ranger_Bracers", "Ranger_Body", "Ranger_Belt_1", "Ranger_Belt_2",
			"Ranger_Feet", "Ranger_Legs", "Ranger_Hood"],
		"man_hair": ["Beard_Stubble"],
	},
	"mao_r": ["silver_dagger", "black_longsword"],
}
const COMBO := [
	{"anim": "Sword_Combo_A", "prep": 0.16, "rec": 0.24, "dano": 1.0},
	{"anim": "Sword_Combo_B", "prep": 0.15, "rec": 0.24, "dano": 1.05},
	{"anim": "Sword_Combo_C", "prep": 0.24, "rec": 0.34, "dano": 1.6},
]
const PESADO := {"anim": "Sword_Slam", "prep": 0.42, "rec": 0.42, "dano": 2.4}
const FOLEGO_ESQUIVA := 22.0
const FOLEGO_PESADO := 26.0
const FOLEGO_LEVE := 7.0
const TEMPO_ESQUIVA := 0.42
const INVULNERAVEL := 0.3
const ALCANCE := 2.1
const ALCANCE_TRAVA := 18.0
const RETORNO_ALMA := 18.0
const SENSIBILIDADE := 0.0026
const FOLEGO_NADO := 5.0 ## por segundo; nadar rápido gasta o dobro
const DANO_AFOGAR := 0.07 ## da vida, por segundo sem fôlego na água
const TROTE := 11.0
const GALOPE := 17.0
const MONTARIA := {"corpo": "fera", "fera": "cervo", "escala": 1.12, "cores": {"Material": Color("6b4630"), "Material.003": Color("a37a55"),
	"Material.001": Color("e2cfb0"), "Material.010": Color("40291c"), "Material.011": Color("1a1310")}}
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
var _afogando := 0.0
var _ritmo := 0.0
var montado := false
var _guardada := false ## mãos livres para nadar e montar


func _ready() -> void:
	nome = "Kaion"
	aliado = true
	nada = true
	preparar_colisao(1.0)
	corpo = Corpo.criar(DADOS_CORPO)
	add_child(corpo)
	_criar_camera()
	atualizar_arma()
	Jogo.status_mudou.connect(_ao_mudar_status)
	Jogo.subiu_de_nivel.connect(_ao_subir_de_nivel)
	Jogo.almas_mudaram.connect(invocar_almas)
	Opcoes.mudou.connect(func() -> void: _camera.fov = Opcoes.campo_visao)
	restaurar()


func restaurar() -> void:
	desmontar()
	morto = false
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
	humano.definir_item("silver_dagger", not Jogo.tem_lamina and not _guardada)
	humano.definir_item("black_longsword", Jogo.tem_lamina and not _guardada)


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
	if _guardada != (nadando or montado):
		_guardada = not _guardada
		atualizar_arma()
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
	match _estado:
		Estado.LIVRE: _andar(direcao, delta)
		Estado.ATACANDO: _processar_golpe(direcao, delta)
		Estado.ESQUIVANDO: _processar_esquiva(delta)
		Estado.BEBENDO:
			deslocar(direcao * 1.8, delta)
			if _tempo_estado > 0.7:
				_estado = Estado.LIVRE
		Estado.PRENDENDO: deslocar(Vector3.ZERO, delta)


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
	var meta := direcao.length() * (GALOPE if galope else TROTE)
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
		_passo_combo = (_passo_combo + 1) % COMBO.size() if _janela_combo > 0.0 else 0
		_iniciar_golpe(COMBO[_passo_combo], FOLEGO_LEVE)


func _iniciar_pesado() -> void:
	if _estado == Estado.LIVRE and folego >= FOLEGO_PESADO * 0.5:
		_passo_combo = 0
		_iniciar_golpe(PESADO, FOLEGO_PESADO)


func _iniciar_golpe(golpe: Dictionary, custo: float) -> void:
	_estado = Estado.ATACANDO
	_tempo_estado = 0.0
	_golpe = golpe
	_acertou = false
	_proximo_golpe = false
	_gastar_folego(custo)
	var mira := _alvo_do_golpe()
	if mira:
		virar_para(mira.global_position - global_position, 1.0)
	else:
		virar_para(_direcao_pedida(), 1.0)
	corpo.atacar(golpe.anim, golpe.prep, golpe.rec)
	Audio.tocar("corte")


func _processar_golpe(direcao: Vector3, delta: float) -> void:
	var avanco := frente() * 3.2 if _tempo_estado < float(_golpe.prep) else Vector3.ZERO
	var mira := _alvo_do_golpe()
	if mira and distancia_ate(mira) < 0.6:
		avanco = Vector3.ZERO
	deslocar(avanco + direcao * 0.6, delta)
	if not _acertou and _tempo_estado >= float(_golpe.prep):
		_acertou = true
		_aplicar_golpe()
	if _tempo_estado >= float(_golpe.prep) + float(_golpe.rec):
		_estado = Estado.LIVRE
		_janela_combo = 0.45
		if _proximo_golpe:
			_pedir_golpe()


func _aplicar_golpe() -> void:
	var pesado := _golpe == PESADO
	Efeitos.arco(centro(), corpo.rotation.y, ALCANCE + 0.5, Color("8fe0ff") if Jogo.tem_lamina else Color("ffd9d0"), pesado)
	var feriu := false
	for rival in rivais():
		var d := rival.global_position - global_position
		d.y = 0.0
		if distancia_ate(rival) > ALCANCE or frente().angle_to(d) > deg_to_rad(75):
			continue
		var critico := randf() < Jogo.chance_critico()
		var dano := Jogo.dano_base() * float(_golpe.dano) * randf_range(0.92, 1.08) * (1.8 if critico else 1.0)
		rival.receber_dano(dano, global_position, critico, 9.0 if pesado else 4.0)
		if pesado:
			rival.atordoar(0.35)
		Efeitos.faisca(rival.centro(), Color("ffe3b0"))
		feriu = true
	if feriu:
		Audio.tocar("pesado" if pesado else "golpe")
		tremer(0.22 if pesado else 0.1)
		mana = minf(mana + 5.0, Jogo.mana_maxima())
		Efeitos.congelar(0.07 if pesado else 0.035)


func _alvo_do_golpe() -> Combatente:
	if alvo and not alvo.morto:
		return alvo
	var melhor: Combatente
	var menor := 3.6
	var direcao := _direcao_pedida()
	for rival in rivais():
		var distancia := distancia_ate(rival)
		if direcao.length() > 0.3 and direcao.angle_to(rival.global_position - global_position) > 1.4:
			continue
		if distancia < menor:
			menor = distancia
			melhor = rival
	return melhor


# --- Esquiva, poção e habilidade ----------------------------------------------

func _esquivar() -> void:
	var cancelavel := _estado == Estado.ATACANDO and _acertou
	if (_estado != Estado.LIVRE and not cancelavel) or folego < FOLEGO_ESQUIVA * 0.5:
		return
	_estado = Estado.ESQUIVANDO
	_tempo_estado = 0.0
	_invulneravel = INVULNERAVEL
	_direcao_esquiva = _direcao_pedida()
	if _direcao_esquiva.length() < 0.3:
		_direcao_esquiva = frente()
	_direcao_esquiva = _direcao_esquiva.normalized()
	virar_para(_direcao_esquiva, 1.0)
	_gastar_folego(FOLEGO_ESQUIVA)
	(corpo as CorpoHumano).gesto("Roll", 2.4, TEMPO_ESQUIVA)
	Audio.tocar("esquiva")


func _processar_esquiva(delta: float) -> void:
	var ritmo := 1.0 - _tempo_estado / TEMPO_ESQUIVA
	deslocar(_direcao_esquiva * (4.0 + 11.0 * ritmo), delta)
	if _tempo_estado >= TEMPO_ESQUIVA:
		_estado = Estado.LIVRE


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
	var tipo: String = Criaturas.DADOS[Jogo.almas[Jogo.alma_ativa]].habilidade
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
	if not super(valor, origem, critico, forca_empurrao):
		return false
	desmontar()
	_invulneravel = 0.35
	tremer(0.3)
	Audio.tocar("dor")
	if _estado != Estado.ATACANDO and not morto:
		(corpo as CorpoHumano).gesto("Hit_Chest", 1.5, 0.25)
	return true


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
	for tipo in Jogo.almas:
		_invocar(tipo)


func _invocar(tipo: String) -> void:
	var alma := Criatura.nova(tipo, true)
	Jogo.mundo.add_child(alma)
	alma.global_position = global_position - frente() * 1.8 + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-1.5, 1.5))
	alma.morreu.connect(_ao_perder_alma.bind(tipo))
	aliados.append(alma)
	Efeitos.faisca(alma.centro(), Corpo.COR_ESPECTRAL, 26)


## Almas caídas voltam sozinhas depois de um tempo, se ainda estiverem presas.
func _ao_perder_alma(alma: Combatente, tipo: String) -> void:
	await get_tree().create_timer(RETORNO_ALMA).timeout
	if is_instance_valid(alma) and alma in aliados:
		aliados.erase(alma)
		alma.queue_free()
		_invocar(tipo)


# --- Recursos ------------------------------------------------------------------

func _recuperar(delta: float) -> void:
	_invulneravel = maxf(_invulneravel - delta, 0.0)
	_janela_combo = maxf(_janela_combo - delta, 0.0)
	_sem_folego = maxf(_sem_folego - delta, 0.0)
	if _sem_folego <= 0.0 and not nadando:
		folego = minf(folego + 38.0 * delta, Jogo.folego_maximo())
	mana = minf(mana + 1.6 * delta, Jogo.mana_maxima())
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
