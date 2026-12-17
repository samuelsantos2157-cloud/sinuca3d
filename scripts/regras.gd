extends RefCounted
## Sinuca brasileira (bola da vez), versão simplificada da primeira versão:
## - a branca precisa tocar primeiro na bola da vez (a de menor número na mesa);
## - encaçapou a da vez: ganha o número dela, ela sai e você continua;
## - outra bola que caia numa jogada válida vale o número dela e volta para a marca;
## - falta (não tocar em nada, tocar na errada ou derrubar a branca): 7 pontos ao adversário,
##   as coloridas que caíram voltam e a vez passa;
## - a partida acaba quando a 7 (preta) é encaçapada na vez dela.

const PONTOS_FALTA := 7

var pontos := [0, 0]
var vez := 0
var acabou := false
var _na_mesa: Array[int] = [1, 2, 3, 4, 5, 6, 7]


func bola_da_vez() -> int:
	return _na_mesa[0] if not _na_mesa.is_empty() else 0


## Devolve {falta, pontos, voltam, motivo}.
func resolver(primeira_tocada: int, encacapadas: Array) -> Dictionary:
	var da_vez := bola_da_vez()
	var coloridas := encacapadas.filter(func(n): return n != 0)
	var motivo := ""
	if 0 in encacapadas:
		motivo = "A branca caiu"
	elif primeira_tocada == -1:
		motivo = "Não tocou em nenhuma bola"
	elif primeira_tocada != da_vez:
		motivo = "Tocou primeiro na bola errada"

	if motivo != "":
		pontos[1 - vez] += PONTOS_FALTA
		vez = 1 - vez
		return {"falta": true, "pontos": PONTOS_FALTA, "voltam": coloridas, "motivo": motivo}

	var ganho := 0
	for numero in coloridas:
		ganho += numero
	pontos[vez] += ganho
	if da_vez in coloridas:
		_na_mesa.erase(da_vez)
	var voltam := coloridas.filter(func(n): return n != da_vez)

	if _na_mesa.is_empty():
		acabou = true
		voltam = []
	elif coloridas.is_empty():
		vez = 1 - vez
	return {"falta": false, "pontos": ganho, "voltam": voltam, "motivo": ""}


## 0 ou 1; -1 em caso de empate.
func vencedor() -> int:
	if pontos[0] == pontos[1]:
		return -1
	return 0 if pontos[0] > pontos[1] else 1
