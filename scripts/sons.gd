extends Node
## Sons curtos gerados por código (sem arquivos de terceiros).

var _tocadores: Array[AudioStreamPlayer] = []
var _proximo := 0
var _sons := {}


func _ready() -> void:
	for i in 6:
		var t := AudioStreamPlayer.new()
		add_child(t)
		_tocadores.append(t)
	_sons["bola"] = _estalo(2600.0, 0.05, 90.0)
	_sons["tabela"] = _estalo(320.0, 0.09, 45.0)
	_sons["cacapa"] = _estalo(130.0, 0.25, 16.0)
	_sons["taco"] = _estalo(900.0, 0.06, 70.0)


func tocar(nome: String, forca := 1.0) -> void:
	var t := _tocadores[_proximo]
	_proximo = (_proximo + 1) % _tocadores.size()
	t.stream = _sons[nome]
	t.volume_db = linear_to_db(clampf(forca, 0.05, 1.0))
	t.play()


func _estalo(frequencia: float, duracao: float, queda: float) -> AudioStreamWAV:
	var taxa := 22050
	var dados := PackedByteArray()
	var amostras := int(taxa * duracao)
	dados.resize(amostras * 2)
	for i in amostras:
		var t := float(i) / taxa
		var valor := sin(TAU * frequencia * t) * exp(-queda * t)
		dados.encode_s16(i * 2, int(valor * 22000))
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = taxa
	som.data = dados
	return som
