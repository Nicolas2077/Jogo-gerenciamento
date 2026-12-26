extends CharacterBody2D
class_name Player

@export var speed: float = 300.0

var _movement_system: Node
var _inventario: InventarioSystem
var _ferramenta_sys: Node
var _alvo_coleta = null
var _esta_coletando: bool = false
var _tempo_coleta: float = 0.0
var _tempo_coleta_total: float = 0.0

func _ready() -> void:
	_movement_system = get_node_or_null("/root/Main/MovementSystem")
	if _movement_system:
		if not _movement_system.chegou.is_connected(_on_chegou):
			_movement_system.chegou.connect(_on_chegou)
		if not _movement_system.travado.is_connected(_on_travado):
			_movement_system.travado.connect(_on_travado)

	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")

func get_speed() -> float:
	return speed

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		handle_click(get_global_mouse_position())

func handle_click(mouse_pos: Vector2) -> void:
	if true:

		var click_marker = get_tree().get_root().find_child("ClickMarker", true, false)
		if click_marker and click_marker.has_method("add_marker"):
			click_marker.add_marker(mouse_pos)

		var space_state = get_world_2d().direct_space_state
		var query = PhysicsPointQueryParameters2D.new()
		query.position = mouse_pos
		query.collide_with_bodies = true
		query.collide_with_areas = true
		var results = space_state.intersect_point(query)

		for result in results:
			var collider = result.collider
			if collider is ResourceNode:
				ir_para_recurso(collider)
				return
			if collider is BuildingNode and collider.building_id == "fazenda" and collider.has_method("esta_pronta") and collider.esta_pronta():
				ir_para_fazenda(collider)
				return

		var mais_perto: Node2D = null
		var menor_dist := 72.0
		for node in get_tree().get_nodes_in_group("recursos"):
			if node is ResourceNode:
				var d := mouse_pos.distance_to(node.global_position)
				if d < menor_dist:
					menor_dist = d
					mais_perto = node
		if mais_perto:
			ir_para_recurso(mais_perto)
			return

		# Procura tambem por fazenda pronta mais proxima
		var main = get_tree().get_root().find_child("Main", true, false)
		if main:
			var fazenda_perto = null
			var menor_dist_f := 72.0
			for child in main.get_children():
				if child is BuildingNode and child.building_id == "fazenda" and child.has_method("esta_pronta") and child.esta_pronta():
					var d := mouse_pos.distance_to(child.global_position)
					if d < menor_dist_f:
						menor_dist_f = d
						fazenda_perto = child
			if fazenda_perto:
				ir_para_fazenda(fazenda_perto)
				return

		_cancelar_coleta_atual()
		if _movement_system:
			_movement_system.ir_para(self, mouse_pos)

func _on_chegou(alvo: Node2D) -> void:
	if alvo != self:
		return

	if _alvo_coleta != null and is_instance_valid(_alvo_coleta):
		if _movement_system:
			_movement_system.parar(self)

		if _alvo_coleta is BuildingNode and _alvo_coleta.building_id == "fazenda":
			# Colheita instantanea da fazenda
			var comida_qtd = _alvo_coleta.colher()
			if comida_qtd > 0 and _inventario:
				_inventario.adicionar("comida", comida_qtd)
			_alvo_coleta = null
			_esta_coletando = false
			_tempo_coleta = 0.0
		else:
			_iniciar_coleta(_alvo_coleta)

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		_cancelar_coleta_atual()

func ir_para_recurso(recurso: ResourceNode) -> void:
	if not is_instance_valid(recurso):
		return

	_cancelar_coleta_atual()
	_alvo_coleta = recurso
	if _movement_system:
		var dir = (global_position - recurso.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		_movement_system.ir_para(self, recurso.global_position + dir * 44.0)

func ir_para_fazenda(fazenda) -> void:
	if not is_instance_valid(fazenda):
		return

	_cancelar_coleta_atual()
	_alvo_coleta = fazenda
	if _movement_system:
		var dir = (global_position - fazenda.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		_movement_system.ir_para(self, fazenda.global_position + dir * 44.0)

func _iniciar_coleta(recurso: ResourceNode) -> void:
	if _esta_coletando:
		return

	if not is_instance_valid(recurso):
		_alvo_coleta = null
		return

	_esta_coletando = true
	_tempo_coleta = 0.0

	if recurso.definition != null:
		_tempo_coleta_total = recurso.definition.tempo_coleta
	else:
		_tempo_coleta_total = 1.0

	# Aplica bonus da ferramenta (coleta mais rapida) - sempre, independente de ter definicao
	if not _ferramenta_sys:
		_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	if _ferramenta_sys and _ferramenta_sys.has_method("bonus_multiplicador"):
		_tempo_coleta_total *= _ferramenta_sys.bonus_multiplicador(recurso.resource_id)

func _cancelar_coleta_atual() -> void:
	if _esta_coletando or _alvo_coleta != null:
		_esta_coletando = false
		_tempo_coleta = 0.0
		_alvo_coleta = null

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length() > 0.1:
		_cancelar_coleta_atual()
		if _movement_system:
			_movement_system.parar(self)
		velocity = input_dir * speed
		move_and_slide()
	elif not (_movement_system and self in _movement_system._moving_nodes):
		if _esta_coletando and is_instance_valid(_alvo_coleta):
			_tempo_coleta += delta
			if _tempo_coleta >= _tempo_coleta_total:
				_finalizar_coleta()
		elif _esta_coletando and not is_instance_valid(_alvo_coleta):
			_cancelar_coleta_atual()

func _finalizar_coleta() -> void:
	if not is_instance_valid(_alvo_coleta):
		_cancelar_coleta_atual()
		return

	var colhido = _alvo_coleta.coletar(1)
	if colhido > 0 and _inventario:
		_inventario.adicionar(_alvo_coleta.resource_id, colhido)

	if _alvo_coleta.quantidade_restante <= 0 or not is_instance_valid(_alvo_coleta):
		_alvo_coleta = null
		_esta_coletando = false
		_tempo_coleta = 0.0
	else:
		_tempo_coleta = 0.0
		_iniciar_coleta(_alvo_coleta)
