extends SceneTree
## Testes sem janela: godot --headless --path . -s testes/testes.gd

const Fisica = preload("res://scripts/fisica.gd")
const Regras = preload("res://scripts/regras.gd")

var falhas := 0
var total := 0


func _init() -> void:
	for metodo in get_method_list():
		if metodo.name.begins_with("teste_"):
			call(metodo.name)
	print("%d verificações, %d falhas" % [total, falhas])
	quit(1 if falhas > 0 else 0)


func confere(condicao: bool, mensagem: String) -> void:
	total += 1
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func mesa_com(bolas: Dictionary) -> RefCounted:
	var f = Fisica.new()
	for numero in bolas:
		f.colocar(numero, bolas[numero])
	return f


func rodar(f, segundos := 15.0) -> void:
	var passos := int(segundos * 60)
	for i in passos:
		f.avancar(1.0 / 60.0)
		if f.parada():
			return


func teste_bola_perde_velocidade_e_para() -> void:
	var f = mesa_com({0: Vector2(-0.5, 0.2)})
	f.tacar(Vector2.RIGHT, 0.6)
	confere(not f.parada(), "deveria estar andando")
	rodar(f)
	confere(f.parada(), "deveria parar com o atrito")
	confere(f.posicao(0).x > -0.5, "deveria ter andado para a direita")


func teste_batida_passa_o_movimento_e_marca_a_primeira_bola() -> void:
	var f = mesa_com({0: Vector2(-0.5, 0.2), 1: Vector2(-0.2, 0.2)})
	f.tacar(Vector2.RIGHT, 1.0)
	rodar(f)
	confere(f.primeira_tocada == 1, "a primeira tocada é a 1")
	confere(f.posicao(1).x > -0.2, "a bola 1 andou")
	confere(f.posicao(0).x < f.posicao(1).x, "a branca não atravessa a bola")


func teste_tabela_devolve_a_bola() -> void:
	var f = mesa_com({0: Vector2(0.7, 0.2)})
	f.tacar(Vector2.DOWN, 1.5)
	var maior := 0.0
	for i in 600:
		f.avancar(1.0 / 60.0)
		maior = max(maior, f.posicao(0).y)
	confere(maior <= Fisica.MEIA_LARGURA - Fisica.RAIO + 0.001, "não passa da tabela")
	confere(f.na_mesa(0), "continua na mesa")


func teste_bola_cai_na_cacapa_do_canto_e_do_meio() -> void:
	for cacapa in [Vector2(Fisica.MEIO_COMPRIMENTO, Fisica.MEIA_LARGURA), Vector2(0, -Fisica.MEIA_LARGURA)]:
		var inicio: Vector2 = cacapa * 0.6 if cacapa.x != 0 else Vector2(0, -0.3)
		var f = mesa_com({0: inicio})
		f.tacar((cacapa - inicio).normalized(), 2.5)
		rodar(f)
		confere(not f.na_mesa(0), "deveria cair em %s" % cacapa)
		confere(f.encacapadas == [0], "registra a bola que caiu")


func teste_nenhuma_bola_sai_da_mesa_numa_tacada_forte() -> void:
	var f = Fisica.new()
	f.arrumar()
	f.tacar(Vector2(1, 0.03).normalized(), Fisica.VELOCIDADE_MAXIMA)
	rodar(f, 40.0)
	confere(f.parada(), "tudo para")
	for numero in range(8):
		if f.na_mesa(numero):
			var p: Vector2 = f.posicao(numero)
			confere(absf(p.x) <= Fisica.MEIO_COMPRIMENTO and absf(p.y) <= Fisica.MEIA_LARGURA, "bola %d dentro da mesa: %s" % [numero, p])


func teste_arrumacao_tem_oito_bolas_sem_encostar() -> void:
	var f = Fisica.new()
	f.arrumar()
	for a in range(8):
		confere(f.na_mesa(a), "bola %d na mesa" % a)
		for b in range(a + 1, 8):
			confere(f.posicao(a).distance_to(f.posicao(b)) >= Fisica.RAIO * 2, "bolas %d e %d separadas" % [a, b])


func teste_bola_volta_para_a_marca_ou_ao_lado_se_ocupada() -> void:
	var f = mesa_com({3: Fisica.MARCAS[7]})
	f.devolver(7)
	confere(f.na_mesa(7), "a 7 voltou")
	confere(f.posicao(7).distance_to(f.posicao(3)) >= Fisica.RAIO * 2, "não fica em cima de outra")


func teste_regras_comeca_no_jogador_1_com_a_bola_1_da_vez() -> void:
	var r = Regras.new()
	confere(r.vez == 0 and r.pontos == [0, 0] and r.bola_da_vez() == 1, "início")


func teste_regras_acertar_a_da_vez_sem_encacapar_passa_a_vez() -> void:
	var r = Regras.new()
	var res = r.resolver(1, [])
	confere(not res.falta and r.vez == 1 and r.pontos == [0, 0], "só troca a vez")


func teste_regras_encacapar_a_da_vez_pontua_e_continua() -> void:
	var r = Regras.new()
	var res = r.resolver(1, [1])
	confere(r.pontos == [1, 0] and r.vez == 0 and r.bola_da_vez() == 2, "marca 1 e joga de novo")
	confere(res.voltam == [], "a da vez fica fora")


func teste_regras_outra_bola_na_jogada_valida_pontua_e_volta() -> void:
	var r = Regras.new()
	var res = r.resolver(1, [7])
	confere(r.pontos == [7, 0] and r.vez == 0, "marca 7 e continua")
	confere(res.voltam == [7] and r.bola_da_vez() == 1, "a 7 volta para a marca")


func teste_regras_faltas_dao_7_ao_adversario_e_devolvem_as_bolas() -> void:
	for caso in [[-1, []], [3, []], [1, [0]], [3, [3]], [1, [1, 0]]]:
		var r = Regras.new()
		var res = r.resolver(caso[0], caso[1])
		confere(res.falta and r.pontos == [0, 7] and r.vez == 1, "falta em %s" % [caso])
		confere(r.bola_da_vez() == 1, "a da vez não muda em %s" % [caso])
		var esperadas: Array = caso[1].filter(func(n): return n != 0)
		confere(res.voltam == esperadas, "devolve as coloridas em %s" % [caso])


func teste_regras_a_7_encerra_e_vence_quem_tem_mais_pontos() -> void:
	var r = Regras.new()
	for n in range(1, 7):
		r.resolver(n, [n])
	confere(not r.acabou and r.bola_da_vez() == 7, "falta a preta")
	r.resolver(7, [7])
	confere(r.acabou and r.vencedor() == 0 and r.pontos == [28, 0], "jogador 1 vence")


func teste_previsao_da_mira_mostra_a_bola_e_para_onde_ela_vai() -> void:
	var f = mesa_com({0: Vector2(-0.5, 0.2), 1: Vector2(0.0, 0.2)})
	var p: Dictionary = f.prever(Vector2.RIGHT)
	confere(p.bola == 1, "vai bater na 1")
	confere(p.ponto.is_equal_approx(Vector2(-Fisica.RAIO * 2, 0.2)), "ponto do toque: %s" % p.ponto)
	confere(p.direcao_bola.is_equal_approx(Vector2.RIGHT), "a 1 segue reto")


func teste_previsao_sem_bola_para_na_tabela() -> void:
	var f = mesa_com({0: Vector2(0.5, 0.0)})
	var p: Dictionary = f.prever(Vector2.DOWN)
	confere(p.bola == -1, "nenhuma bola")
	confere(absf(p.ponto.y - (Fisica.MEIA_LARGURA - Fisica.RAIO)) < 0.001, "para na tabela: %s" % p.ponto)


func teste_branca_na_mao_fica_dentro_do_d() -> void:
	var f = mesa_com({0: Fisica.POSICAO_BRANCA, 4: Fisica.MARCAS[4]})
	f.mover_no_d(Vector2(1.0, 1.0))
	var centro := Vector2(Fisica.X_SAIDA, 0)
	confere(f.posicao(0).distance_to(centro) <= Fisica.RAIO_D + 0.001 and f.posicao(0).x <= Fisica.X_SAIDA + 0.001, "dentro do D: %s" % f.posicao(0))
	var antes: Vector2 = f.posicao(0)
	f.mover_no_d(Fisica.MARCAS[4])
	confere(f.posicao(0) == antes, "não coloca em cima de outra bola")
