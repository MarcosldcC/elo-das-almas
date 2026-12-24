extends Node
## Grava a lista de falas para dublagem. Uso: godot --headless res://ferramentas/listar_falas.tscn -- ARQUIVO.csv

func _ready() -> void:
	var destino := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	destino.store_csv_line(["Personagem", "Fala", "Arquivo"])
	var vistas := {}
	for fala: Array in Falas.todas():
		var codigo := Falas.codigo(fala[0], fala[1])
		if not vistas.has(codigo):
			vistas[codigo] = true
			destino.store_csv_line([fala[0], fala[1], codigo + ".ogg"])
	get_tree().quit()
