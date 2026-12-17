extends Node3D
## Monta a mesa. Coordenadas da física (x, y) viram (x, altura, y) no mundo; o pano fica na altura 0.

const Fisica = preload("res://scripts/fisica.gd")

const PANO := Color(0.04, 0.38, 0.22)
const PANO_ESCURO := Color(0.03, 0.29, 0.17)
const MADEIRA := Color(0.24, 0.11, 0.05)


func _ready() -> void:
	var cx := Fisica.MEIO_COMPRIMENTO
	var cy := Fisica.MEIA_LARGURA
	_caixa(Vector3(cx * 2 + 0.16, 0.08, cy * 2 + 0.16), Vector3(0, -0.04, 0), PANO, 0.95)

	# Tabelas: interrompidas na boca de cada caçapa.
	var trecho := cx - Fisica.BOCA * 2
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			_caixa(Vector3(trecho, 0.045, 0.05), Vector3(sx * (Fisica.BOCA + trecho / 2), 0.022, sz * (cy + 0.025)), PANO_ESCURO, 0.9)
	for sx in [-1.0, 1.0]:
		_caixa(Vector3(0.05, 0.045, cy * 2 - Fisica.BOCA * 2), Vector3(sx * (cx + 0.025), 0.022, 0), PANO_ESCURO, 0.9)

	# Moldura de madeira e pés.
	for sz in [-1.0, 1.0]:
		_caixa(Vector3(cx * 2 + 0.36, 0.13, 0.13), Vector3(0, -0.01, sz * (cy + 0.115)), MADEIRA, 0.65)
	for sx in [-1.0, 1.0]:
		_caixa(Vector3(0.13, 0.13, cy * 2 + 0.36), Vector3(sx * (cx + 0.115), -0.01, 0), MADEIRA, 0.65)
		for sz in [-1.0, 1.0]:
			_caixa(Vector3(0.16, 0.7, 0.16), Vector3(sx * (cx - 0.05), -0.42, sz * (cy - 0.05)), MADEIRA, 0.4)

	for cacapa in Fisica.CACAPAS:
		var boca := MeshInstance3D.new()
		var forma := CylinderMesh.new()
		forma.top_radius = Fisica.RAIO_CACAPA + 0.008
		forma.bottom_radius = forma.top_radius
		forma.height = 0.102
		boca.mesh = forma
		boca.material_override = _material(Color(0.015, 0.015, 0.015), 1.0)
		# Um pouco para fora da linha da tabela, como na mesa de verdade.
		boca.position = Vector3(cacapa.x * 1.012, 0.001 - 0.05, cacapa.y * 1.022)
		add_child(boca)

	_linhas()
	_caixa(Vector3(14, 0.05, 10), Vector3(0, -0.8, 0), Color(0.09, 0.08, 0.1), 0.8)


## Linha de saída e o "D".
func _linhas() -> void:
	var branco := Color(0.85, 0.9, 0.85)
	_caixa(Vector3(0.004, 0.001, Fisica.MEIA_LARGURA * 2), Vector3(Fisica.X_SAIDA, 0.0006, 0), branco, 1.0)
	for i in 24:
		var angulo := PI / 2 + PI * (i + 0.5) / 24.0
		var p := Vector2(Fisica.X_SAIDA, 0) + Vector2.from_angle(angulo) * Fisica.RAIO_D
		var traco := _caixa(Vector3(0.004, 0.001, PI * Fisica.RAIO_D / 24.0), Vector3(p.x, 0.0006, p.y), branco, 1.0)
		traco.rotation.y = -angulo


func _caixa(tamanho: Vector3, posicao: Vector3, cor: Color, aspereza: float) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var forma := BoxMesh.new()
	forma.size = tamanho
	no.mesh = forma
	no.position = posicao
	no.material_override = _material(cor, aspereza)
	add_child(no)
	return no


func _material(cor: Color, aspereza: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspereza
	return m
