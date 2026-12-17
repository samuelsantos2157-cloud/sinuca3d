extends SceneTree
## Salva imagens do jogo para conferir o visual: godot --path . -s testes/captura.gd -- <pasta>


func _init() -> void:
	_rodar()


func _foto(caminho: String) -> void:
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(caminho)


func _rodar() -> void:
	var pasta := OS.get_cmdline_user_args()[0]
	var jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(jogo)
	await _foto(pasta + "/menu.png")
	jogo.comecar()
	await _foto(pasta + "/mesa.png")
	jogo._vista_de_cima = true
	await _foto(pasta + "/cima.png")
	quit()
