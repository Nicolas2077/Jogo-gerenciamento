extends Node
class_name ConstrucaoSystem

signal construcao_criada(id: String, posicao: Vector2)
signal aviso_exibido(mensagem: String)

var building_definitions: Dictionary = {
	"casa": preload("res://scripts/data/casa.tres"),
	"deposito": preload("res://scripts/data/deposito.tres")
}

var modo_construcao_ativo: String = "" # id da construcao ou ""
var _fantasma: Node2D = null
var _inventario: InventarioSystem
var _hud: CanvasLayer

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_hud = get_node_or_null("/root/Main/HUD")

func iniciar_modo_construcao(building_id: String) -> void:
	if not building_definitions.has(building_id):
		return
	
	var def: BuildingDefinition = building_definitions[building_id]
	if not _tem_recursos(def):
		emit_signal("aviso_exibido", "Recursos insuficientes para construir " + def.nome)
		return
		
	modo_construcao_ativo = building_id
	_criar_fantasma(def)

func cancelar_modo_construcao() -> void:
	modo_construcao_ativo = ""
	if _fantasma and is_instance_valid(_fantasma):
		_fantasma.queue_free()
	_fantasma = null

func _tem_recursos(def: BuildingDefinition) -> bool:
	if not _inventario:
		return false
	for res_id in def.custo.keys():
		var necessario = def.custo[res_id]
		var atual = _inventario.consultar(res_id)
		if atual < necessario:
			return false
	return true

func _criar_fantasma(def: BuildingDefinition) -> void:
	if _fantasma and is_instance_valid(_fantasma):
		_fantasma.queue_free()

	_fantasma = Node2D.new()
	_fantasma.name = "BuildingGhost"
	var vis = Node2D.new()
	vis.script = preload("res://scripts/visuals/building_visual.gd")
	vis.set("building_id", def.id)
	vis.set("is_ghost", true)
	_fantasma.add_child(vis)

	get_tree().get_root().add_child(_fantasma)

func _unhandled_input(event: InputEvent) -> void:
	if modo_construcao_ativo == "":
		return
		
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_tentar_construir()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancelar_modo_construcao()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancelar_modo_construcao()
		get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if modo_construcao_ativo != "" and _fantasma and is_instance_valid(_fantasma):
		var mouse_pos = get_viewport().get_mouse_position()
		var camera = get_tree().get_root().find_child("Camera", true, false)
		if camera:
			mouse_pos = camera.get_screen_center_position() + (mouse_pos - get_viewport().get_visible_rect().size / 2.0) / camera.zoom
		
		# Snap to grid (32x32)
		var snap_pos = Vector2(
			int(mouse_pos.x / 32) * 32,
			int(mouse_pos.y / 32) * 32
		)
		_fantasma.global_position = snap_pos
		
		var def: BuildingDefinition = building_definitions[modo_construcao_ativo]
		var valida = _validar_posicao(snap_pos, def)
		
		var vis = _fantasma.get_child(0)
		if vis and vis.has_method("set_valido"):
			vis.set_valido(valida)

func _validar_posicao(pos: Vector2, def: BuildingDefinition) -> bool:
	# 1. Fora do mapa ou limites (ex: 0 a 1280 x 0 a 720)
	if pos.x < 64 or pos.x > 1216 or pos.y < 64 or pos.y > 656:
		return false
		
	# 2. Sobre recurso, outra construcao, player ou worker
	var space_state = get_tree().get_root().get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(def.tamanho.x * 32, def.tamanho.y * 32)
	query.shape = shape
	query.transform = Transform2D(0, pos)
	query.collide_with_bodies = true
	
	var results = space_state.intersect_shape(query)
	if results.size() > 0:
		return false
		
	return true

func _tentar_construir() -> void:
	if modo_construcao_ativo == "" or not _fantasma or not is_instance_valid(_fantasma):
		return
		
	var def: BuildingDefinition = building_definitions[modo_construcao_ativo]
	var pos = _fantasma.global_position
	
	if not _validar_posicao(pos, def):
		emit_signal("aviso_exibido", "Local inválido para construção!")
		return
		
	if not _tem_recursos(def):
		emit_signal("aviso_exibido", "Recursos insuficientes!")
		cancelar_modo_construcao()
		return
		
	# Desconta recursos uma única vez
	for res_id in def.custo.keys():
		var sucesso = _inventario.remover(res_id, def.custo[res_id])
		if not sucesso:
			emit_signal("aviso_exibido", "Erro ao descontar recursos!")
			cancelar_modo_construcao()
			return
			
	# Instancia a construção no mapa
	var building_node = StaticBody2D.new()
	building_node.name = "Building_" + def.id + "_" + str(Time.get_ticks_msec())
	building_node.set_script(preload("res://scripts/core/building.gd"))
	building_node.set("building_id", def.id)
	building_node.global_position = pos
	
	var col = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(def.tamanho.x * 32, def.tamanho.y * 32)
	col.shape = rect
	building_node.add_child(col)
	
	var vis = Node2D.new()
	vis.script = preload("res://scripts/visuals/building_visual.gd")
	vis.set("building_id", def.id)
	vis.set("is_ghost", false)
	building_node.add_child(vis)
	
	get_tree().get_root().find_child("Main", true, false).add_child(building_node)
	
	emit_signal("construcao_criada", def.id, pos)
	emit_signal("aviso_exibido", def.nome + " construída!")
	
	cancelar_modo_construcao()
