extends Node
## Primeiro autoload: junta o pacote de arte antes de qualquer outro script usá-la.
## Rodando pelo editor não existe pacote separado, e nada acontece.


func _init() -> void:
	if OS.has_feature("editor"):
		return
	var arte := OS.get_executable_path().get_base_dir().path_join("arte.pck")
	# false: em caso de repetição, vale o arquivo do pacote de código, que é o mais novo.
	if not ProjectSettings.load_resource_pack(arte, false):
		OS.alert("O arquivo arte.pck não foi encontrado. Abra o jogo pelo inicializador.", "Elo das Almas")
