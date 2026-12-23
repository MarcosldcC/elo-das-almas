extends Node
## Toca efeitos por nome (arquivos em res://sons) e alterna a música.

const VOZES := 14
const NOMES := ["corte", "golpe", "pesado", "dor", "esquiva", "gosma", "nivel", "alma", "beber",
	"clique", "missao", "terremoto", "magia", "morte"]
const VOLUME_MUSICA := -14.0

var _sons := {}
var _vozes: Array[AudioStreamPlayer] = []
var _proxima := 0
var _calma: AudioStreamPlayer
var _tensa: AudioStreamPlayer
var _em_batalha := false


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
