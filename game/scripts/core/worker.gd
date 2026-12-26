extends CharacterBody2D
class_name AutonomousWorker

@export var speed: float = 180.0
@export var worker_color: Color = Color(1.0, 0.5, 0.2, 1.0) # Laranja/distinto

var _movement_system: Node
var _inventario: InventarioSystem
var _ferramenta_sys: Node
var _alvo_recurso: Node2D = null
var _alvo_base: Node2D = null
var _alvo_eh_fazenda: bool = false
var _comida_para_entregar: int = 0

enum State { IDLE, GOING_TO_RESOURCE, COLLECTING, GOING_TO_BASE, DELIVERING }
var _state: State = State.IDLE

var _tempo_coleta: float = 0.0
var _tempo_coleta_total: float = 1.0
var _idle_timer: float = 0.0

func _ready() -> void:
	add_to_group("workers")
	# Trabalhador criado em codigo (contratado ou vindo do save) nao tem os
	# filhos da cena: sem isto ele nasce invisivel e sem colisao.
	if not get_node_or_null("CharacterVisual"):
		var visual_novo = Node2D.new()
		visual_novo.name = "CharacterVisual"
		visual_novo.set_script(preload("res://scripts/visuals/character_visual.gd"))
		visual_novo.set("body_color", worker_color)
		add_child(visual_novo)
	if not get_node_or_null("CollisionShape2D"):
		var col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect = RectangleShape2D.new()
		rect.size = Vector2(32, 32)
		col.shape = rect
		add_child(col)
	_movement_system = get_node_or_null("/root/Main/MovementSystem")
	_inventario = get_node_or_null("/root/Main/InventarioSystem")

	if _movement_system:
		if not _movement_system.is_connected("chegou", _on_chegou):
			_movement_system.chegou.connect(_on_chegou)
		if not _movement_system.is_connected("travado", _on_travado):
			_movement_system.travado.connect(_on_travado)

	var visual = get_node_or_null("CharacterVisual")
	if visual:
		visual.body_color = worker_color

func get_speed() -> float:
	return speed

func _physics_process(delta: float) -> void:
	if not _movement_system or not _inventario:
		_movement_system = get_node_or_null("/root/Main/MovementSystem")
		_inventario = get_node_or_null("/root/Main/InventarioSystem")
	if not _ferramenta_sys:
		_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	if not _movement_system or not _inventario:
		return

	match _state:
		State.IDLE:
			_idle_timer += delta
			if _idle_timer >= 1.0: # Procurar recurso a cada 1s se ocioso
				_idle_timer = 0.0
				_procurar_recurso()

		State.GOING_TO_RESOURCE:
			if not is_instance_valid(_alvo_recurso):
				_state = State.IDLE

		State.COLLECTING:
			if not is_instance_valid(_alvo_recurso):
				_state = State.IDLE
				return

			_tempo_coleta += delta
			if _tempo_coleta >= _tempo_coleta_total:
				_finalizar_coleta()

		State.GOING_TO_BASE:
			pass

		State.DELIVERING:
			# Entregar ao inventario geral/deposito
			if _comida_para_entregar > 0:
				_inventario.adicionar("comida", _comida_para_entregar)
				_comida_para_entregar = 0
			elif is_instance_valid(_alvo_recurso):
				_inventario.adicionar(_alvo_recurso.resource_id, 1)
			_alvo_recurso = null
			_alvo_eh_fazenda = false
			_state = State.IDLE

func _procurar_recurso() -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return

	var recursos = main.get_children().filter(func(c): return c is ResourceNode and is_instance_valid(c) and c.quantidade_restante > 0)
	var fazendas = main.get_children().filter(func(c): return c is BuildingNode and c.building_id == "fazenda" and is_instance_valid(c) and c.has_method("esta_pronta") and c.esta_pronta())

	# Lista unificada de alvos: recursos e fazendas prontas
	var alvos = []
	for r in recursos:
		alvos.append({"node": r, "tipo": "recurso"})
	for f in fazendas:
		alvos.append({"node": f, "tipo": "fazenda"})

	if alvos.is_empty():
		return

	# Escolher o mais próximo disponível que não esteja sendo visado por outro trabalhador
	var mais_proximo = null
	var tipo_proximo = ""
	var menor_dist = INF

	var ocupados = []
	for outro in get_tree().get_nodes_in_group("workers"):
		if outro != self and outro._alvo_recurso != null:
			ocupados.append(outro._alvo_recurso)

	for alvo in alvos:
		var node = alvo["node"]
		var tipo = alvo["tipo"]
		if node in ocupados and alvos.size() > 1:
			continue
		var d = global_position.distance_to(node.global_position)
		if d < menor_dist:
			menor_dist = d
			mais_proximo = node
			tipo_proximo = tipo

	if mais_proximo:
		_alvo_recurso = mais_proximo
		_alvo_eh_fazenda = (tipo_proximo == "fazenda")
		_state = State.GOING_TO_RESOURCE
		# Ir para um ponto ao lado do alvo (offset de 35px para nao ficar em cima)
		var dir = (global_position - mais_proximo.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		var dest = mais_proximo.global_position + dir * 48.0
		_movement_system.ir_para(self, dest)

func _on_chegou(alvo: Node2D) -> void:
	if alvo != self:
		return

	if _state == State.GOING_TO_RESOURCE:
		if is_instance_valid(_alvo_recurso):
			if _alvo_eh_fazenda:
				# Colheita instantanea da fazenda pronta
				var comida_qtd = _alvo_recurso.colher()
				if comida_qtd > 0 and _inventario:
					_comida_para_entregar = comida_qtd
				else:
					_comida_para_entregar = 0
				_alvo_recurso = null
				_alvo_eh_fazenda = false
				_state = State.GOING_TO_BASE
				# Vai ate a base entregar a comida
				var main = get_tree().get_root().find_child("Main", true, false)
				var base_pos = Vector2(640, 360)
				if main:
					for id_procurado in ["deposito", "casa"]:
						var min_d = INF
						var achou = false
						for e in main.get_children():
							if e is BuildingNode and e.building_id == id_procurado:
								var d = global_position.distance_to(e.global_position)
								if d < min_d:
									min_d = d
									base_pos = e.global_position
									achou = true
						if achou:
							break
				var offset = Vector2(-56, 40) if name == "Worker1" else Vector2(56, 40)
				_movement_system.ir_para(self, base_pos + offset)
			else:
				_state = State.COLLECTING
				_tempo_coleta = 0.0
				if _alvo_recurso.definition != null:
					_tempo_coleta_total = _alvo_recurso.definition.tempo_coleta
				# Aplica bonus da ferramenta (coleta mais rapida) - sempre, independente de ter definicao
				if not _ferramenta_sys:
					_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
				if _ferramenta_sys and _ferramenta_sys.has_method("bonus_multiplicador"):
					_tempo_coleta_total *= _ferramenta_sys.bonus_multiplicador(_alvo_recurso.resource_id)
		else:
			_state = State.IDLE

	elif _state == State.GOING_TO_BASE:
		_state = State.DELIVERING

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		_movement_system.parar(self)
		_alvo_recurso = null
		_state = State.IDLE

func _finalizar_coleta() -> void:
	if not is_instance_valid(_alvo_recurso):
		_state = State.IDLE
		return

	var colhido = _alvo_recurso.coletar(1)
	if colhido > 0:
		# Coletou 1 unidade, agora vai levar para a Casa, Depósito ou Ponto de Partida (Base)
		_state = State.GOING_TO_BASE

		# Depósito é o ponto de entrega oficial; sem Depósito, entrega na
		# Casa mais próxima; sem nenhuma, no ponto de partida.
		var main = get_tree().get_root().find_child("Main", true, false)
		var base_pos = Vector2(640, 360) # Ponto padrão / Player start
		if main:
			for id_procurado in ["deposito", "casa"]:
				var min_d = INF
				var achou = false
				for e in main.get_children():
					if e is BuildingNode and e.building_id == id_procurado:
						var d = global_position.distance_to(e.global_position)
						if d < min_d:
							min_d = d
							base_pos = e.global_position
							achou = true
				if achou:
					break

		var offset = Vector2(-56, 40) if name == "Worker1" else Vector2(56, 40)
		_movement_system.ir_para(self, base_pos + offset)
	else:
		_alvo_recurso = null
		_state = State.IDLE
