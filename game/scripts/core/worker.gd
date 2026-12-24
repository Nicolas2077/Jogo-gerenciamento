extends CharacterBody2D
class_name AutonomousWorker

@export var speed: float = 180.0
@export var worker_color: Color = Color(1.0, 0.5, 0.2, 1.0) # Laranja/distinto

var _movement_system: Node
var _inventario: InventarioSystem
var _alvo_recurso: Node2D = null
var _alvo_base: Node2D = null

enum State { IDLE, GOING_TO_RESOURCE, COLLECTING, GOING_TO_BASE, DELIVERING }
var _state: State = State.IDLE

var _tempo_coleta: float = 0.0
var _tempo_coleta_total: float = 1.0
var _idle_timer: float = 0.0

func _ready() -> void:
	add_to_group("workers")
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
			_inventario.adicionar(_alvo_recurso.resource_id if is_instance_valid(_alvo_recurso) else "wood", 1)
			_alvo_recurso = null
			_state = State.IDLE

func _procurar_recurso() -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return

	var recursos = main.get_children().filter(func(c): return c is ResourceNode and is_instance_valid(c) and c.quantidade_restante > 0)
	if recursos.is_empty():
		return

	# Escolher o mais próximo disponível que não esteja sendo visado por outro trabalhador
	var mais_proximo = null
	var menor_dist = INF

	var ocupados = []
	for outro in get_tree().get_nodes_in_group("workers"):
		if outro != self and outro._alvo_recurso != null:
			ocupados.append(outro._alvo_recurso)
	for r in recursos:
		if r in ocupados and recursos.size() > 1:
			continue
		var d = global_position.distance_to(r.global_position)
		if d < menor_dist:
			menor_dist = d
			mais_proximo = r

	if mais_proximo:
		_alvo_recurso = mais_proximo
		_state = State.GOING_TO_RESOURCE
		# Ir para um ponto ao lado do recurso (offset de 35px para nao ficar em cima)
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
			_state = State.COLLECTING
			_tempo_coleta = 0.0
			if _alvo_recurso.definition != null:
				_tempo_coleta_total = _alvo_recurso.definition.tempo_coleta
			else:
				_tempo_coleta_total = 1.0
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

		# Procurar Casa ou Depósito mais próximo
		var main = get_tree().get_root().find_child("Main", true, false)
		var base_pos = Vector2(640, 360) # Ponto padrão / Player start
		if main:
			var edificios = main.get_children().filter(func(c): return c.has_method("get_building_id") or c.name.begins_with("Casa") or c.name.begins_with("Deposito"))
			if not edificios.is_empty():
				var min_d = INF
				for e in edificios:
					var d = global_position.distance_to(e.global_position)
					if d < min_d:
						min_d = d
						base_pos = e.global_position

		var offset = Vector2(-56, 40) if name == "Worker1" else Vector2(56, 40)
		_movement_system.ir_para(self, base_pos + offset)
	else:
		_alvo_recurso = null
		_state = State.IDLE
