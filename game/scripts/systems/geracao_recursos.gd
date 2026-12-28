extends Node
class_name GeracaoRecursos
const ResourceNodeScript = preload("res://scripts/systems/recurso.gd")
const IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")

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

	# Posicoes ja ocupadas no mapa (recursos e o Espirito da cena)
	var ocupadas: Array[Vector2] = []
	for child in get_parent().get_children():
		# NPC e construcao tambem ocupam: recurso nunca nasce dentro deles.
		if (child.get("resource_id") != null) or (child.get("npc_id") != null) or (child.get("building_id") != null) or child is CharacterBody2D:
			ocupadas.append(child.global_position)

	var colocadas: Array[Vector2] = []
	_gerar(definicao_madeira, "wood", qtd_arvores, ocupadas, colocadas)
	_gerar(definicao_pedra, "stone", qtd_pedras, ocupadas, colocadas)
	_gerar_ilha_nova(ocupadas)
	_gerar_novos_recursos(ocupadas)
	_gerar_amanhecer(ocupadas)

func _gerar_ilha_nova(ocupadas: Array[Vector2] = []) -> void:
	_ocupadas_fixas = ocupadas.duplicate()
	# Bosque do Ferro (x > agua): arvores, pedras e veios proprios.
	var definicao_madeira = load("res://scripts/data/wood.tres")
	var definicao_pedra = load("res://scripts/data/stone.tres")
	var definicao_ferro = load("res://scripts/data/ferro.tres")
	for pos in [Vector2(1600, 160), Vector2(1856, 512), Vector2(2112, 192), Vector2(2368, 512), Vector2(2112, 384)]:
		_criar_recurso(definicao_madeira, "wood", pos)
	for pos in [Vector2(1728, 352), Vector2(2240, 384)]:
		_criar_recurso(definicao_pedra, "stone", pos)
	for pos in [Vector2(1984, 160), Vector2(2304, 160), Vector2(2112, 544)]:
		_criar_recurso(definicao_ferro, "ferro", pos)
	# Bosque do Cristal: Cristal raro e algumas arvores.
	var definicao_cristal = load("res://scripts/data/cristal.tres")
	for pos in [Vector2(2880, 160), Vector2(3136, 512), Vector2(3008, 288)]:
		_criar_recurso(definicao_cristal, "cristal", pos)
	for pos in [Vector2(2880, 512), Vector2(3200, 192)]:
		_criar_recurso(definicao_madeira, "wood", pos)
	# Bosque Gelado: Gelo Eterno e pinheiros.
	var definicao_gelo = load("res://scripts/data/gelo_eterno.tres")
	for pos in [Vector2(4300, 160), Vector2(4576, 544), Vector2(4850, 192)]:
		_criar_recurso(definicao_gelo, "gelo_eterno", pos)
	for pos in [Vector2(4300, 512), Vector2(4850, 512)]:
		_criar_recurso(definicao_madeira, "wood", pos)
	# Bosque das Cinzas: Obsidiana e pedra.
	var definicao_obsidiana = load("res://scripts/data/obsidiana.tres")
	for pos in [Vector2(5580, 160), Vector2(5856, 544), Vector2(6130, 192)]:
		_criar_recurso(definicao_obsidiana, "obsidiana", pos)
	for pos in [Vector2(5580, 512), Vector2(6130, 512)]:
		_criar_recurso(definicao_pedra, "stone", pos)
	# Coracao da Floresta: Essencia Concentrada e arvores antigas.
	var definicao_essencia = load("res://scripts/data/essencia_concentrada.tres")
	for pos in [Vector2(6860, 160), Vector2(7136, 544), Vector2(7410, 192)]:
		_criar_recurso(definicao_essencia, "essencia_concentrada", pos)
	for pos in [Vector2(6860, 512), Vector2(7410, 512), Vector2(7136, 160)]:
		_criar_recurso(definicao_madeira, "wood", pos)

func _gerar(definicao, resource_id: String, quantidade: int, ocupadas: Array[Vector2], colocadas: Array[Vector2]) -> void:
	var gerados = 0
	var tentativas = 0
	while gerados < quantidade and tentativas < 3000:
		tentativas += 1
		var angulo = _rng.randf_range(0.0, TAU)
		var raio = sqrt(_rng.randf()) * 470.0
		var pos = IlhaScript.CENTRO + Vector2.from_angle(angulo) * raio
		pos = Vector2(int(pos.x / 32) * 32, int(pos.y / 32) * 32)
		if _posicao_valida(pos, ocupadas, colocadas):
			_criar_recurso(definicao, resource_id, pos)
			ocupadas.append(pos)
			colocadas.append(pos)
			gerados += 1

func _posicao_valida(pos: Vector2, ocupadas: Array[Vector2], colocadas: Array[Vector2]) -> bool:
	# 1. Nao sobrepor colisoes ja existentes (recursos, Espirito, NPCs)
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

var _ocupadas_fixas: Array[Vector2] = []

func _criar_recurso(definicao, resource_id: String, posicao: Vector2) -> void:
	# Posicoes fixas foram desenhadas no mapa antigo em faixa:
	# cada uma cai na sua ilha do anel, em volta da principal.
	posicao = IlhaScript.converter_posicao_antiga(posicao)
	for ocupada in _ocupadas_fixas:
		if posicao.distance_to(ocupada) < 80.0:
			return  # nunca dentro de NPC/construcao/personagem
	_ocupadas_fixas.append(posicao)
	var node = ResourceNodeScript.new()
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
	visual.name = "ResourceVisual"
	visual.set_script(preload("res://scripts/visuals/resource_visual.gd"))
	visual.resource_type = resource_id
	node.add_child(visual)

	node.name = resource_id + "_" + str(_proximo_indice)
	_proximo_indice += 1

	get_parent().add_child.call_deferred(node)

## Bosque do Amanhecer (nordeste): Orvalho Dourado e arvores claras.
func _gerar_amanhecer(ocupadas: Array[Vector2]) -> void:
	var definicao_orvalho = load("res://scripts/data/orvalho_dourado.tres")
	var definicao_madeira = load("res://scripts/data/wood.tres")
	var centro = IlhaScript.centro_ilha(6)
	for desloc in [Vector2(-260, -180), Vector2(240, -200), Vector2(-40, 60), Vector2(280, 190), Vector2(-300, 210)]:
		_criar_recurso(definicao_orvalho, "orvalho_dourado", centro + desloc)
	for desloc in [Vector2(-140, -300), Vector2(150, -310), Vector2(-360, 20), Vector2(370, -30), Vector2(60, 320)]:
		_criar_recurso(definicao_madeira, "wood", centro + desloc)

## Recursos novos da floresta antiga, cada um no bosque que faz
## sentido. Posicoes candidatas: se uma estiver perto demais de algo
## ja colocado, tenta a proxima (nunca nasce sobreposto).
func _gerar_novos_recursos(ocupadas: Array[Vector2]) -> void:
	var mapa = {
		"cogumelo": [Vector2(192, 64), Vector2(1088, 640), Vector2(192, 640)],
		"mel": [Vector2(352, 64), Vector2(928, 640)],
		"fibra": [Vector2(512, 64), Vector2(768, 640), Vector2(96, 480)],
		"semente": [Vector2(672, 64), Vector2(352, 640)],
		"erva_medicinal": [Vector2(832, 64), Vector2(512, 640)],
		"flor_luminosa": [Vector2(992, 64), Vector2(96, 256)],
		"resina": [Vector2(1152, 160), Vector2(1216, 640)],
		"argila": [Vector2(1152, 512), Vector2(1600, 640)],
		"areia": [Vector2(1152, 640), Vector2(1856, 64)],
		"agua_pura": [Vector2(1216, 256)],
		"carvao": [Vector2(1600, 64), Vector2(2368, 64), Vector2(2112, 640)],
		"ouro": [Vector2(1984, 640), Vector2(2496, 192)],
		"prata": [Vector2(2240, 64), Vector2(1728, 640)],
		"perola": [Vector2(2816, 640), Vector2(3264, 64)],
		"sal": [Vector2(4032 + 160, 640), Vector2(4976, 64)],
		"osso": [Vector2(4576, 64), Vector2(5984, 640)],
		"ambar": [Vector2(6736, 64), Vector2(7520, 640)],
	}
	for resource_id in mapa.keys():
		var definicao = load("res://scripts/data/" + resource_id + ".tres")
		if not definicao:
			continue
		for pos_antiga in mapa[resource_id]:
			var pos = IlhaScript.converter_posicao_antiga(pos_antiga)
			var livre = true
			for ocupada in ocupadas:
				if pos.distance_to(ocupada) < 80.0:
					livre = false
					break
			if livre:
				_criar_recurso(definicao, resource_id, pos)
				ocupadas.append(pos)
