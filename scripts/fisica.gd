extends RefCounted
## Física da mesa, em metros, vista de cima (x = comprimento, y = largura, centro em 0,0).
## Não usa o motor de física do Godot: assim a batida é previsível e testável.

const MEIO_COMPRIMENTO := 1.42
const MEIA_LARGURA := 0.71
const RAIO := 0.026
const BOCA := 0.075 ## Metade da abertura da tabela em cada caçapa.
const RAIO_CACAPA := 0.062
const ATRITO := 0.22 ## Desaceleração constante do pano (m/s²).
const RESISTENCIA := 0.35 ## Parte proporcional à velocidade (1/s).
const RESTITUICAO_BOLA := 0.95
const RESTITUICAO_TABELA := 0.8
const VELOCIDADE_MAXIMA := 6.0
const SUBPASSO := 1.0 / 900.0

const X_SAIDA := -0.852
const RAIO_D := 0.284
const POSICAO_BRANCA := Vector2(-0.95, 0.12)
## Onde cada bola começa e para onde volta.
const MARCAS := {
	1: Vector2(0.93, 0.0),
	2: Vector2(X_SAIDA, RAIO_D),
	3: Vector2(X_SAIDA, -RAIO_D),
	4: Vector2(X_SAIDA, 0.0),
	5: Vector2(0.0, 0.0),
	6: Vector2(0.71, 0.0),
	7: Vector2(1.16, 0.0),
}
const CACAPAS: Array[Vector2] = [
	Vector2(-MEIO_COMPRIMENTO, -MEIA_LARGURA), Vector2(0, -MEIA_LARGURA), Vector2(MEIO_COMPRIMENTO, -MEIA_LARGURA),
	Vector2(-MEIO_COMPRIMENTO, MEIA_LARGURA), Vector2(0, MEIA_LARGURA), Vector2(MEIO_COMPRIMENTO, MEIA_LARGURA),
]

signal bateu(forca: float) ## Bola em bola.
signal tabelou(forca: float)
signal caiu(numero: int)

var _posicoes := {} ## número -> Vector2 (só as que estão na mesa). 0 = branca.
var _velocidades := {}
var primeira_tocada := -1
var encacapadas: Array[int] = []


func arrumar() -> void:
	_posicoes.clear()
	_velocidades.clear()
	colocar(0, POSICAO_BRANCA)
	for numero in MARCAS:
		colocar(numero, MARCAS[numero])


func colocar(numero: int, posicao: Vector2) -> void:
	_posicoes[numero] = posicao
	_velocidades[numero] = Vector2.ZERO


func na_mesa(numero: int) -> bool:
	return _posicoes.has(numero)


func posicao(numero: int) -> Vector2:
	return _posicoes.get(numero, Vector2.ZERO)


func numeros() -> Array:
	return _posicoes.keys()


func parada() -> bool:
	for v in _velocidades.values():
		if v != Vector2.ZERO:
			return false
	return true


func tacar(direcao: Vector2, velocidade: float) -> void:
	primeira_tocada = -1
	encacapadas = []
	if na_mesa(0):
		_velocidades[0] = direcao.normalized() * clampf(velocidade, 0.0, VELOCIDADE_MAXIMA)


## Coloca a bola na marca; se estiver ocupada, no lugar livre mais próximo.
func devolver(numero: int) -> void:
	var marca: Vector2 = MARCAS.get(numero, POSICAO_BRANCA)
	for passo in range(0, 80):
		for lado in [1.0, -1.0]:
			var tentativa := marca + Vector2(passo * RAIO * 0.5 * lado, 0)
			if absf(tentativa.x) <= MEIO_COMPRIMENTO - RAIO and _livre(tentativa, numero):
				colocar(numero, tentativa)
				return
	colocar(numero, marca)


func _livre(p: Vector2, ignorar: int) -> bool:
	for n in _posicoes:
		if n != ignorar and p.distance_to(_posicoes[n]) < RAIO * 2.05:
			return false
	return true


func avancar(delta: float) -> void:
	var passos := ceili(delta / SUBPASSO)
	var dt := delta / maxi(passos, 1)
	for i in passos:
		if parada():
			return
		_passo(dt)


func _passo(dt: float) -> void:
	for n in _posicoes.keys():
		var v: Vector2 = _velocidades[n]
		if v == Vector2.ZERO:
			continue
		_posicoes[n] += v * dt
		var rapidez := v.length()
		var nova := rapidez - (ATRITO + RESISTENCIA * rapidez) * dt
		_velocidades[n] = Vector2.ZERO if nova < 0.008 else v * (nova / rapidez)

	var lista := _posicoes.keys()
	for i in lista.size():
		for j in range(i + 1, lista.size()):
			_colidir(lista[i], lista[j])

	for n in _posicoes.keys():
		if not _tentar_encacapar(n):
			_tabelar(n)


func _colidir(a: int, b: int) -> void:
	var entre: Vector2 = _posicoes[b] - _posicoes[a]
	var distancia := entre.length()
	if distancia >= RAIO * 2 or distancia == 0.0:
		return
	var normal := entre / distancia
	var sobra := (RAIO * 2 - distancia) / 2.0
	_posicoes[a] -= normal * sobra
	_posicoes[b] += normal * sobra
	var aproximacao: float = (_velocidades[a] - _velocidades[b]).dot(normal)
	if aproximacao <= 0:
		return
	var impulso := normal * aproximacao * (1.0 + RESTITUICAO_BOLA) / 2.0
	_velocidades[a] -= impulso
	_velocidades[b] += impulso
	if primeira_tocada == -1 and (a == 0 or b == 0):
		primeira_tocada = b if a == 0 else a
	bateu.emit(aproximacao)


func _tentar_encacapar(n: int) -> bool:
	var p: Vector2 = _posicoes[n]
	var fora := absf(p.x) > MEIO_COMPRIMENTO or absf(p.y) > MEIA_LARGURA
	for cacapa in CACAPAS:
		# Quem passou da linha da tabela só pode ter entrado por uma boca.
		if p.distance_to(cacapa) < RAIO_CACAPA or (fora and p.distance_to(cacapa) < BOCA * 2):
			_posicoes.erase(n)
			_velocidades.erase(n)
			encacapadas.append(n)
			caiu.emit(n)
			return true
	return false


func _tabelar(n: int) -> void:
	var p: Vector2 = _posicoes[n]
	var v: Vector2 = _velocidades[n]
	var limite_x := MEIO_COMPRIMENTO - RAIO
	var limite_y := MEIA_LARGURA - RAIO
	var boca_na_lateral := absf(p.y) > MEIA_LARGURA - BOCA
	var boca_no_fundo := absf(p.x) > MEIO_COMPRIMENTO - BOCA or absf(p.x) < BOCA
	if absf(p.x) > limite_x and not boca_na_lateral:
		if v.x * p.x > 0:
			tabelou.emit(absf(v.x))
			v.x = -v.x * RESTITUICAO_TABELA
		p.x = signf(p.x) * limite_x
	if absf(p.y) > limite_y and not boca_no_fundo:
		if v.y * p.y > 0:
			tabelou.emit(absf(v.y))
			v.y = -v.y * RESTITUICAO_TABELA
		p.y = signf(p.y) * limite_y
	# Bola parada na boca, sem cair, não fica para fora da mesa.
	if v == Vector2.ZERO:
		p.x = clampf(p.x, -limite_x, limite_x)
		p.y = clampf(p.y, -limite_y, limite_y)
	_posicoes[n] = p
	_velocidades[n] = v


## Para onde a branca vai nesta direção: {ponto, bola (-1 = tabela), direcao_bola}.
func prever(direcao: Vector2) -> Dictionary:
	var origem := posicao(0)
	var d := direcao.normalized()
	var distancia := INF
	var bola := -1
	for n in _posicoes:
		if n == 0:
			continue
		var ate: Vector2 = _posicoes[n] - origem
		var ao_longo := ate.dot(d)
		var folga := 4.0 * RAIO * RAIO - (ate.length_squared() - ao_longo * ao_longo)
		if ao_longo > 0 and folga >= 0 and ao_longo - sqrt(folga) < distancia:
			distancia = maxf(ao_longo - sqrt(folga), 0.0)
			bola = n
	var tabela := INF
	if d.x != 0:
		tabela = minf(tabela, (signf(d.x) * (MEIO_COMPRIMENTO - RAIO) - origem.x) / d.x)
	if d.y != 0:
		tabela = minf(tabela, (signf(d.y) * (MEIA_LARGURA - RAIO) - origem.y) / d.y)
	if tabela < distancia:
		return {"ponto": origem + d * tabela, "bola": -1, "direcao_bola": Vector2.ZERO}
	var ponto := origem + d * distancia
	return {"ponto": ponto, "bola": bola, "direcao_bola": (posicao(bola) - ponto).normalized()}


## Branca na mão: leva para o ponto mais próximo dentro do D, se estiver livre.
func mover_no_d(p: Vector2) -> void:
	var centro := Vector2(X_SAIDA, 0)
	var relativo := p - centro
	relativo.x = minf(relativo.x, 0.0)
	var destino := centro + relativo.limit_length(RAIO_D)
	if _livre(destino, 0):
		colocar(0, destino)
