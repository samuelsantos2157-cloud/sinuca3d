extends SceneTree
## Fluxo de uma partida na cena de verdade: godot --headless --path . -s testes/teste_jogo.gd

var falhas := 0


func _init() -> void:
	_rodar()


func confere(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _esperar_parar(jogo) -> void:
	for i in 3000:
		if not jogo.rolando:
			return
		jogo.simular(1.0 / 60.0)


func _rodar() -> void:
	var cena: PackedScene = load("res://cenas/jogo.tscn")
	if cena == null:
		printerr("FALHOU: não há cena do jogo")
		quit(1)
		return
	var jogo = cena.instantiate()
	root.add_child(jogo)
	await process_frame

	confere(jogo.no_menu, "abre no menu")
	var Placar = load("res://scripts/placar.gd")
	for no_navegador in [true, false]:
		var placar = Placar.new()
		placar.no_navegador = no_navegador
		root.add_child(placar)
		confere(placar.botao_sair.visible != no_navegador, "o botão Sair só existe fora do navegador")
		placar.free()
	jogo.tacar(Vector2.RIGHT, 0.5)
	confere(not jogo.rolando, "no menu não taca")

	jogo.comecar()
	confere(not jogo.no_menu and jogo.regras.vez == 0, "começa com o jogador 1")
	jogo.tacar(Vector2.DOWN, 0.1)
	confere(jogo.rolando, "a bola anda")
	jogo.tacar(Vector2.UP, 1.0)
	_esperar_parar(jogo)
	confere(jogo.regras.vez == 1 and jogo.regras.pontos == [0, 7], "não tocou em nada: falta")

	var alvo: Vector2 = jogo.fisica.CACAPAS[2]
	jogo.fisica.arrumar()
	for n in [2, 3, 4, 5, 6, 7]:
		jogo.fisica.colocar(n, Vector2(-1.3 + n * 0.1, 0.62))
	jogo.fisica.colocar(1, alvo - Vector2(0.2, -0.2))
	jogo.fisica.colocar(0, alvo - Vector2(0.45, -0.45))
	jogo.tacar(Vector2(1, -1).normalized(), 0.35)
	_esperar_parar(jogo)
	confere(jogo.regras.pontos == [0, 8] and jogo.regras.bola_da_vez() == 2, "encaçapou a 1: %s" % [jogo.regras.pontos])

	jogo.fisica.colocar(0, jogo.fisica.CACAPAS[0] * 0.8)
	jogo.tacar(jogo.fisica.CACAPAS[0].normalized(), 0.5)
	_esperar_parar(jogo)
	confere(jogo.fisica.na_mesa(0) and jogo.branca_na_mao, "a branca volta para a mão")

	print("teste do jogo: %d falhas" % falhas)
	quit(1 if falhas > 0 else 0)
