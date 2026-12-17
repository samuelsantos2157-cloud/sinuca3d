extends Node3D
## Liga a física, as regras, a mesa em 3D e os comandos.

const Fisica = preload("res://scripts/fisica.gd")
const Regras = preload("res://scripts/regras.gd")
const Mesa = preload("res://scripts/mesa.gd")
const Placar = preload("res://scripts/placar.gd")
const Sons = preload("res://scripts/sons.gd")

const NOMES := {1: "Vermelha (1)", 2: "Amarela (2)", 3: "Verde (3)", 4: "Marrom (4)", 5: "Azul (5)", 6: "Rosa (6)", 7: "Preta (7)"}
const CORES := {
	0: Color(0.96, 0.95, 0.9), 1: Color(0.8, 0.04, 0.04), 2: Color(0.98, 0.79, 0.03), 3: Color(0.0, 0.55, 0.22),
	4: Color(0.42, 0.2, 0.06), 5: Color(0.03, 0.22, 0.82), 6: Color(0.98, 0.42, 0.6), 7: Color(0.03, 0.03, 0.03),
}
const TEMPO_DE_CARGA := 1.3 ## Segundos para ir de zero à força máxima.

var fisica := Fisica.new()
var regras := Regras.new()
var no_menu := true
var rolando := false
var branca_na_mao := true

var _placar: Placar
var _sons: Sons
var _bolas := {}
var _camera: Camera3D
var _taco: Node3D
var _linha: MeshInstance3D
var _linha_alvo: MeshInstance3D
var _fantasma: MeshInstance3D
var _direcao := Vector2.RIGHT
var _carregando := false
var _tempo_carga := 0.0
var _giro := 0.0
var _inclinacao := 0.85
var _distancia := 2.75
var _vista_de_cima := false
var _pausado := false


func _ready() -> void:
	add_child(Mesa.new())
	_montar_luzes()
	_montar_bolas()
	_montar_mira()
	_camera = Camera3D.new()
	_camera.fov = 50
	add_child(_camera)
	_sons = Sons.new()
	add_child(_sons)
	_placar = Placar.new()
	add_child(_placar)
	_placar.jogar.connect(_ao_jogar)
	_placar.sair.connect(func(): get_tree().quit())
	fisica.bateu.connect(func(f): _sons.tocar("bola", f / 2.5))
	fisica.tabelou.connect(func(f): _sons.tocar("tabela", f / 3.0))
	fisica.caiu.connect(func(_n): _sons.tocar("cacapa"))
	fisica.arrumar()
	_placar.menu("Sinuca 3D")
	_atualizar_placar()
	_placar.forca(0)
	_atualizar_cena()


## Partida nova.
func comecar() -> void:
	regras = Regras.new()
	fisica.arrumar()
	no_menu = false
	rolando = false
	branca_na_mao = true
	_direcao = Vector2.RIGHT
	_placar.fechar_menu()
	_placar.avisar("Branca na mão: use as setas para mover dentro do D")
	_atualizar_placar()
	_atualizar_cena()


## forca vai de 0 a 1.
func tacar(direcao: Vector2, forca: float) -> void:
	if no_menu or rolando or regras.acabou:
		return
	rolando = true
	branca_na_mao = false
	_placar.avisar("")
	_sons.tocar("taco", forca)
	fisica.tacar(direcao, lerpf(0.25, Fisica.VELOCIDADE_MAXIMA, clampf(forca, 0.0, 1.0)))


func simular(delta: float) -> void:
	if not rolando:
		return
	fisica.avancar(delta)
	if fisica.parada():
		_encerrar_jogada()


func _encerrar_jogada() -> void:
	rolando = false
	var caiu_a_branca := not fisica.na_mesa(0)
	var jogador := regras.vez
	var res := regras.resolver(fisica.primeira_tocada, fisica.encacapadas)
	for numero in res.voltam:
		fisica.devolver(numero)
	if caiu_a_branca:
		fisica.devolver(0)
		branca_na_mao = true
	if res.falta:
		_placar.avisar("Falta! %s: +%d para o Jogador %d" % [res.motivo, res.pontos, regras.vez + 1])
	elif res.pontos > 0:
		_placar.avisar("Jogador %d fez %d ponto(s)!" % [jogador + 1, res.pontos])
	_atualizar_placar()
	if regras.acabou:
		var v := regras.vencedor()
		var titulo := "Empate!" if v == -1 else "Jogador %d venceu!" % (v + 1)
		no_menu = true
		_placar.menu("%s\n%d x %d" % [titulo, regras.pontos[0], regras.pontos[1]], "Nova partida")


func pausar() -> void:
	if no_menu:
		return
	no_menu = true
	_pausado = true
	_carregando = false
	_placar.forca(0)
	_placar.menu("Pausado", "Continuar")


## O botão do menu continua a partida pausada ou começa outra.
func _ao_jogar() -> void:
	if _pausado:
		_pausado = false
		no_menu = false
		_placar.fechar_menu()
	else:
		comecar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		if _pausado:
			_ao_jogar()
		else:
			pausar()
		return
	if no_menu:
		return
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			if evento.pressed and not rolando:
				_mirar(evento.position)
				_carregando = true
				_tempo_carga = 0.0
			elif not evento.pressed and _carregando:
				_carregando = false
				tacar(_direcao, _forca_atual())
				_placar.forca(0)
		elif evento.pressed and evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distancia = maxf(_distancia - 0.2, 1.4)
		elif evento.pressed and evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distancia = minf(_distancia + 0.2, 5.0)
	elif evento is InputEventMouseMotion:
		if evento.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_giro -= evento.relative.x * 0.006
			_inclinacao = clampf(_inclinacao + evento.relative.y * 0.005, 0.25, 1.45)
		elif not rolando and not _carregando:
			_mirar(evento.position)
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_C:
		_vista_de_cima = not _vista_de_cima


## A mira aponta da branca para o ponto do pano embaixo do mouse.
func _mirar(na_tela: Vector2) -> void:
	var origem := _camera.project_ray_origin(na_tela)
	var raio := _camera.project_ray_normal(na_tela)
	var ponto = Plane(Vector3.UP, Fisica.RAIO).intersects_ray(origem, raio)
	if ponto == null:
		return
	var direcao := Vector2(ponto.x, ponto.z) - fisica.posicao(0)
	if direcao.length() > 0.01:
		_direcao = direcao.normalized()


## Sobe e desce enquanto o botão está apertado.
func _forca_atual() -> float:
	return pingpong(_tempo_carga / TEMPO_DE_CARGA, 1.0)


func _process(delta: float) -> void:
	if not no_menu:
		if branca_na_mao and not rolando:
			var seta := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			if seta != Vector2.ZERO:
				fisica.mover_no_d(fisica.posicao(0) + seta.rotated(-_giro) * delta * 0.4)
		if _carregando:
			_tempo_carga += delta
			_placar.forca(_forca_atual())
		simular(delta)
	_atualizar_cena()


func _atualizar_placar() -> void:
	_placar.mostrar(regras.pontos, regras.vez, NOMES.get(regras.bola_da_vez(), "-"))


func _atualizar_cena() -> void:
	for numero in _bolas:
		var bola: MeshInstance3D = _bolas[numero]
		bola.visible = fisica.na_mesa(numero)
		if bola.visible:
			var p := fisica.posicao(numero)
			bola.position = Vector3(p.x, Fisica.RAIO, p.y)
	_atualizar_mira()
	_atualizar_camera()


func _atualizar_mira() -> void:
	var mostrar := not no_menu and not rolando and fisica.na_mesa(0)
	_taco.visible = mostrar
	_linha.visible = mostrar
	_fantasma.visible = mostrar
	_linha_alvo.visible = false
	if not mostrar:
		return
	var branca := fisica.posicao(0)
	var p := fisica.prever(_direcao)
	var recuo := Fisica.RAIO + 0.02 + (_forca_atual() * 0.28 if _carregando else 0.0)
	_taco.position = Vector3(branca.x, Fisica.RAIO, branca.y) - Vector3(_direcao.x, 0, _direcao.y) * recuo
	_taco.rotation = Vector3(0, -_direcao.angle(), -0.1) # Cabo um pouco levantado, por cima da moldura.
	_esticar(_linha, branca, p.ponto)
	_fantasma.position = Vector3(p.ponto.x, Fisica.RAIO, p.ponto.y)
	if p.bola != -1:
		var alvo := fisica.posicao(p.bola)
		_linha_alvo.visible = true
		_esticar(_linha_alvo, alvo, alvo + p.direcao_bola * 0.25)


func _esticar(linha: MeshInstance3D, de: Vector2, ate: Vector2) -> void:
	var meio := (de + ate) / 2
	linha.position = Vector3(meio.x, 0.004, meio.y)
	linha.rotation = Vector3(0, -(ate - de).angle(), 0)
	linha.scale = Vector3(maxf(de.distance_to(ate), 0.001), 1, 1)


func _atualizar_camera() -> void:
	if _vista_de_cima:
		# Afasta o bastante para a mesa caber em telas estreitas.
		var tela := get_viewport().get_visible_rect().size
		var altura := maxf(2.6, 2.6 * 1.78 * tela.y / maxf(tela.x, 1.0))
		_camera.position = Vector3(0, altura, 0.001)
		_camera.look_at(Vector3.ZERO, Vector3(0, 0, -1))
		return
	var afastamento := Vector3(0, sin(_inclinacao), cos(_inclinacao)) * _distancia
	_camera.position = afastamento.rotated(Vector3.UP, _giro)
	_camera.look_at(Vector3(0, -0.1, 0))


func _montar_luzes() -> void:
	var ambiente := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.04, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8)
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.environment = e
	add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-65, 30, 0)
	sol.light_energy = 0.35
	sol.shadow_enabled = true
	add_child(sol)
	for x in [-0.7, 0.7]:
		var lampada := OmniLight3D.new()
		lampada.position = Vector3(x, 1.2, 0)
		lampada.light_color = Color(1.0, 0.94, 0.82)
		lampada.omni_range = 3.5
		lampada.light_energy = 0.45
		add_child(lampada)


func _montar_bolas() -> void:
	for numero in CORES:
		var bola := MeshInstance3D.new()
		var forma := SphereMesh.new()
		forma.radius = Fisica.RAIO
		forma.height = Fisica.RAIO * 2
		bola.mesh = forma
		var m := StandardMaterial3D.new()
		m.albedo_color = CORES[numero]
		m.roughness = 0.12
		m.metallic_specular = 0.7
		bola.material_override = m
		add_child(bola)
		_bolas[numero] = bola


func _montar_mira() -> void:
	# O taco aponta para +x e a ponta fica na origem do nó.
	_taco = Node3D.new()
	add_child(_taco)
	for parte in [[0.0, 0.02, 0.006, Color(0.15, 0.35, 0.6)], [0.02, 0.85, 0.008, Color(0.82, 0.62, 0.35)], [0.87, 0.55, 0.012, Color(0.18, 0.07, 0.03)]]:
		var trecho := MeshInstance3D.new()
		var forma := CylinderMesh.new()
		forma.top_radius = parte[2]
		forma.bottom_radius = parte[2] * 1.15
		forma.height = parte[1]
		trecho.mesh = forma
		trecho.rotation_degrees = Vector3(0, 0, -90)
		trecho.position = Vector3(-(parte[0] + parte[1] / 2.0), 0.0, 0)
		var m := StandardMaterial3D.new()
		m.albedo_color = parte[3]
		m.roughness = 0.3
		trecho.material_override = m
		_taco.add_child(trecho)
	_linha = _risco(Color(1, 1, 1, 0.7))
	_linha_alvo = _risco(Color(1.0, 0.85, 0.2, 0.9))
	_fantasma = MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = Fisica.RAIO
	bola.height = Fisica.RAIO * 2
	_fantasma.mesh = bola
	_fantasma.material_override = _transparente(Color(1, 1, 1, 0.28))
	add_child(_fantasma)


func _risco(cor: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var forma := BoxMesh.new()
	forma.size = Vector3(1, 0.001, 0.006)
	no.mesh = forma
	no.material_override = _transparente(cor)
	add_child(no)
	return no


func _transparente(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
