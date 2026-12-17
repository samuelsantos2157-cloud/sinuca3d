extends CanvasLayer
## Placar, avisos, barra de força e menu.

signal jogar
signal sair

var _nomes: Array[PanelContainer] = []
var _pontos: Array[Label] = []
var _vez: Label
var _aviso: Label
var _forca: ProgressBar
var _menu: Control
var _titulo_menu: Label
var _botao_jogar: Button
var botao_sair: Button
## No navegador não existe "sair": a pessoa fecha a aba.
var no_navegador := OS.has_feature("web")


func _ready() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	var topo := HBoxContainer.new()
	topo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	topo.offset_left = 16
	topo.offset_right = -16
	topo.offset_top = 12
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(topo)
	_painel_jogador(topo, 0)
	_vez = _texto(topo, 20)
	_vez.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_painel_jogador(topo, 1)

	_aviso = _texto(raiz, 22)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_aviso.offset_top = -96
	_aviso.offset_bottom = -64

	_forca = ProgressBar.new()
	_forca.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_forca.offset_left = -180
	_forca.offset_right = 180
	_forca.offset_top = -58
	_forca.offset_bottom = -40
	_forca.max_value = 1.0
	_forca.step = 0.001
	_forca.show_percentage = false
	_forca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_forca)

	var dica := _texto(raiz, 13)
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dica.offset_top = -30
	dica.offset_bottom = -8
	dica.modulate.a = 0.65
	dica.text = "Mouse: mirar · Segurar o botão esquerdo: força · Botão direito: girar a câmera · Rolagem: aproximar · C: vista de cima · Esc: menu"

	_montar_menu(raiz)


func _painel_jogador(pai: Control, indice: int) -> void:
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(200, 64)
	var caixa := VBoxContainer.new()
	painel.add_child(caixa)
	pai.add_child(painel)
	_texto(caixa, 15).text = "Jogador %d" % (indice + 1)
	var numero := _texto(caixa, 28)
	_nomes.append(painel)
	_pontos.append(numero)


func _montar_menu(raiz: Control) -> void:
	_menu = ColorRect.new()
	_menu.color = Color(0.02, 0.03, 0.05, 0.82)
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(_menu)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(centro)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 16)
	centro.add_child(caixa)
	_titulo_menu = _texto(caixa, 54)
	_texto(caixa, 18).text = "Sinuca brasileira · 2 jogadores"
	_botao_jogar = _botao(caixa, "Jogar", func(): jogar.emit())
	botao_sair = _botao(caixa, "Sair", func(): sair.emit())
	botao_sair.visible = not no_navegador


func _botao(pai: Control, rotulo: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = rotulo
	b.custom_minimum_size = Vector2(280, 52)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(acao)
	pai.add_child(b)
	return b


func _texto(pai: Control, tamanho: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func mostrar(pontos: Array, vez: int, da_vez: String) -> void:
	for i in 2:
		_pontos[i].text = str(pontos[i])
		_nomes[i].modulate = Color.WHITE if i == vez else Color(1, 1, 1, 0.45)
	_vez.text = "Vez do Jogador %d\nBola da vez: %s" % [vez + 1, da_vez]


func avisar(texto: String) -> void:
	_aviso.text = texto


func forca(valor: float) -> void:
	_forca.value = valor
	_forca.visible = valor > 0.0


func menu(titulo: String, botao := "Jogar") -> void:
	_titulo_menu.text = titulo
	_botao_jogar.text = botao
	_menu.visible = true


func fechar_menu() -> void:
	_menu.visible = false
