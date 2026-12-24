extends Node
## Toca efeitos por nome (arquivos em res://sons) e alterna a música.

const VOZES := 14
const NOMES := ["corte", "golpe", "pesado", "dor", "esquiva", "gosma", "nivel", "alma", "beber",
	"clique", "missao", "terremoto", "magia", "morte"]
const VOLUME_MUSICA := -14.0
const PASTA_VOZES := "res://vozes/%s.ogg"
## Voz do próprio computador enquanto não há gravação: tom e ritmo de cada um.
const TONS := {"Kaion": [0.85, 1.0], "Aldric": [0.7, 0.92], "O Elo": [0.55, 0.8], "Tomé": [0.75, 0.88], "Brasa": [0.65, 1.08], "Runa": [1.25, 1.0], "Lia": [1.35, 1.15], "Marta": [1.1, 0.95],
	"Rainha sem Nome": [1.15, 0.78], "Sigrun": [1.05, 0.95], "Zahir": [0.8, 0.9], "Nena": [1.3, 0.9], "Doran": [0.6, 0.95], "Iara": [1.2, 1.0], "Bento": [0.7, 0.8], "Aurélio": [0.9, 1.05],
	"Morador": [0.95, 1.1], "Moradora": [1.2, 1.1], "Vigia": [0.75, 1.05]}
const MULHERES := ["Runa", "Lia", "Marta", "Rainha sem Nome", "Sigrun", "Nena", "Iara", "Moradora", "O Elo"]

var _sons := {}
var _vozes: Array[AudioStreamPlayer] = []
var _proxima := 0
var _calma: AudioStreamPlayer
var _tensa: AudioStreamPlayer
var _em_batalha := false
var _fala: AudioStreamPlayer
var _voz_homem := ""
var _voz_mulher := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome: String in NOMES:
		_sons[nome] = load("res://sons/%s.wav" % nome)
	for i in VOZES:
		var voz := AudioStreamPlayer.new()
		voz.bus = "Efeitos"
		add_child(voz)
		_vozes.append(voz)
	_calma = _criar_musica("musica")
	_tensa = _criar_musica("batalha")
	_calma.play()
	_fala = AudioStreamPlayer.new()
	_fala.bus = "Vozes"
	add_child(_fala)
	_procurar_vozes()


func tocar(nome: String, volume := 0.0) -> void:
	var voz := _vozes[_proxima]
	_proxima = (_proxima + 1) % VOZES
	voz.stream = _sons[nome]
	voz.volume_db = volume - 4.0
	voz.pitch_scale = randf_range(0.93, 1.07)
	voz.play()


func batalha(ativa: bool) -> void:
	if ativa == _em_batalha:
		return
	_em_batalha = ativa
	var entra := _tensa if ativa else _calma
	var sai := _calma if ativa else _tensa
	if not entra.playing:
		entra.play()
	var transicao := create_tween().set_parallel()
	transicao.tween_property(entra, "volume_db", VOLUME_MUSICA, 1.2)
	transicao.tween_property(sai, "volume_db", -60.0, 1.8)


func _criar_musica(nome: String) -> AudioStreamPlayer:
	var faixa: AudioStreamWAV = load("res://sons/%s.wav" % nome)
	faixa.loop_mode = AudioStreamWAV.LOOP_FORWARD
	faixa.loop_end = int(faixa.get_length() * faixa.mix_rate)
	var tocador := AudioStreamPlayer.new()
	tocador.stream = faixa
	tocador.bus = "Musica"
	tocador.volume_db = VOLUME_MUSICA if nome == "musica" else -60.0
	add_child(tocador)
	return tocador


# --- Vozes -------------------------------------------------------------------------

## Toca a gravação da fala ou, na falta dela, a voz do computador. Devolve se há som.
func falar(quem: String, texto: String) -> bool:
	calar()
	var caminho := PASTA_VOZES % Falas.codigo(quem, texto)
	if ResourceLoader.exists(caminho):
		_fala.stream = load(caminho)
		_fala.play()
		return true
	var voz := _voz_mulher if quem in MULHERES else _voz_homem
	if not Opcoes.voz_do_computador or voz == "":
		return false
	var tom: Array = TONS.get(quem, [1.0, 1.0])
	DisplayServer.tts_speak(texto, voz, int(Opcoes.volume_vozes * Opcoes.volume_geral * 100), tom[0], tom[1])
	return true


func falando() -> bool:
	return _fala.playing or (_voz_homem != "" and DisplayServer.tts_is_speaking())


func calar() -> void:
	_fala.stop()
	if _voz_homem != "":
		DisplayServer.tts_stop()


## Escolhe uma voz de homem e uma de mulher entre as que o computador tem em português.
func _procurar_vozes() -> void:
	if DisplayServer.get_name() == "headless" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	var achadas := DisplayServer.tts_get_voices().filter(func(v: Dictionary) -> bool: return String(v.language).begins_with("pt"))
	if achadas.is_empty():
		return
	_voz_homem = achadas[0].id
	_voz_mulher = achadas[0].id
	for v: Dictionary in achadas:
		var nome := String(v.name).to_lower()
		if ["daniel", "antonio", "helio", "male", "ricardo"].any(func(n: String) -> bool: return n in nome) and not "female" in nome:
			_voz_homem = v.id
		elif ["maria", "francisca", "heloisa", "female", "luciana"].any(func(n: String) -> bool: return n in nome):
			_voz_mulher = v.id
