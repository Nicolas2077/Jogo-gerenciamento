extends Node
class_name GeracaoRecursos

## Gera os recursos iniciais do mapa em posicoes validas:
## sem nascer sobre construcao, personagem ou outro recurso.

@export var qtd_arvores: int = 8
@export var qtd_pedras: int = 6
@export var seed: int = 20261223

var _rng: RandomNumberGenerator
var _proximo_indice: int = 0

func _ready() -> void:
	var main = get_parent()
	if not main:
		return

	_rng = RandomNumberGenerator.new()
	_rng.seed = seed

	var definicao_madeira = load("res://scripts/data/wood.tres")
	var definicao_pedra = load("res://scripts/data/stone.tres")

	# Posicoes ja ocupadas no mapa (recursos, player e trabalhadores da cena)
	var ocupadas: Array[Vector2] = []
	for child in get_parent().get_children():
		if child is ResourceNode or child is CharacterBody2D:
			ocupadas.append(child.global_position)

	var colocadas: Array[Vector2] = []
	_gerar(definicao_madeira, "wood", qtd_arvores, ocupadas, colocadas)
	_gerar(definicao_pedra, "stone", qtd_pedras, ocupadas, colocadas)

func _gerar(definicao: ResourceDefinition, resource_id: String, quantidade: int, ocupadas: Array[Vector2], colocadas: Array[Vector2]) -> void:
	var gerados = 0
	var tentativas = 0
	while gerados < quantidade and tentativas < 3000:
		tentativas += 1
		var pos = Vector2(_rng.randf_range(128.0, 1152.0), _rng.randf_range(128.0, 592.0))
		pos = Vector2(int(pos.x / 32) * 32, int(pos.y / 32) * 32)
		if _posicao_valida(pos, ocupadas, colocadas):
			_criar_recurso(definicao, resource_id, pos)
			ocupadas.append(pos)
			colocadas.append(pos)
			gerados += 1

func _posicao_valida(pos: Vector2, ocupadas: Array[Vector2], colocadas: Array[Vector2]) -> bool:
	# 1. Nao sobrepor colisoes ja existentes (recursos, player, trabalhadores)
	var space_state = get_tree().get_root().get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(30, 30)
	query.shape = shape
	query.transform = Transform2D(0, pos)
	query.collide_with_bodies = true
	if space_state.intersect_shape(query).size() > 0:
		return false

	# 2. Distancia minima do que ja esta no mapa e do que ja foi colocado
	var distancia_minima = 96.0
	for p in ocupadas:
		if pos.distance_to(p) < distancia_minima:
			return false
	for p in colocadas:
		if pos.distance_to(p) < distancia_minima:
			return false

	return true

func _criar_recurso(definicao: ResourceDefinition, resource_id: String, posicao: Vector2) -> void:
	var node = ResourceNode.new()
	node.resource_id = resource_id
	node.definition = definicao
	node.quantidade_restante = definicao.quantidade_maxima
	node.global_position = posicao

	var colisao = CollisionShape2D.new()
	var forma = RectangleShape2D.new()
	forma.size = Vector2(32, 32)
	colisao.shape = forma
	node.add_child(colisao)

	var visual = Node2D.new()
	visual.set_script(preload("res://scripts/visuals/resource_visual.gd"))
	visual.resource_type = resource_id
	node.add_child(visual)

	node.name = resource_id + "_" + str(_proximo_indice)
	_proximo_indice += 1

	get_parent().add_child.call_deferred(node)
