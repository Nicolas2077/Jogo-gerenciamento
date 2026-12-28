extends Node
class_name ConstrucaoSystem
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

signal construcao_criada(id: String, posicao: Vector2)
signal aviso_exibido(mensagem: String)

const IDS_CONSTRUCOES := ["casa", "deposito", "fazenda", "fogueira", "ponte", "serraria",
	"pedreira", "moinho", "oficina", "forno", "forja", "celeiro", "estufa", "apiario",
	"porto_pesca", "torre_vigia", "muralha", "tocha", "poco", "altar_chama", "biblioteca",
	"laboratorio", "bau_grande", "estabulo_guardioes", "comedouro", "tronco_flutuante",
	"ponte2", "ponte3", "ponte4", "ponte5", "ponte6",
	"fundicao_viva", "oficina_celeste", "destilaria_amanhecer",
	"estufa_amanhecer", "torre_amanhecer", "altar_amanhecer", "portal_viagem"]

var building_definitions: Dictionary = {}

func _carregar_definicoes() -> void:
	if not building_definitions.is_empty():
		return
	for id_construcao in IDS_CONSTRUCOES:
		var def = load("res://scripts/data/" + id_construcao + ".tres")
		if def:
			building_definitions[id_construcao] = def

var modo_construcao_ativo: String = "" # id da construcao ou ""
var _fantasma: Node2D = null
var _movendo_no = null # construcao existente sendo reposicionada (segurar E)
var _movendo_pos_original: Vector2 = Vector2.ZERO
var _inventario
var _hud: CanvasLayer

var limite_guardioes: int = 2 # base; cada Ninho +1, Estabulo +2 (dados)

func guardioes_atual() -> int:
	return get_tree().get_nodes_in_group("workers").filter(func(w): return is_instance_valid(w) and not w.is_queued_for_deletion()).size()

func _init() -> void:
	_carregar_definicoes()

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_hud = get_node_or_null("/root/Main/HUD")
	construcao_criada.connect(_on_construcao_criada)


func iniciar_modo_construcao(building_id: String) -> void:
	if not building_definitions.has(building_id):
		return
	
	var def = building_definitions[building_id]
	var main_gate = get_tree().get_root().find_child("Main", true, false)
	if building_id in IlhaSystemScript.PONTES:
		var indice_ponte = IlhaSystemScript.PONTES.find(building_id)
		if indice_ponte > 0 and not IlhaSystemScript.tem_ponte(main_gate, IlhaSystemScript.PONTES[indice_ponte - 1]):
			emit_signal("aviso_exibido", "Desbloqueie o bosque anterior primeiro!")
			return
	if building_id == "oficina":
		var tem_serraria = false
		if main_gate:
			for c in main_gate.get_children():
				if (c.get("building_id") != null) and c.building_id == "serraria":
					tem_serraria = true
		if not tem_serraria or not IlhaSystemScript.tem_ponte(main_gate):
			emit_signal("aviso_exibido", "O Atelie dos Guardioes e conquista de progressao: precisa da Serra do Tronco e da Ponte de Raizes!")
			return
	if building_id == "tronco_flutuante":
		var tec_log = main_gate.get_node_or_null("TecnologiaSystem") if main_gate else null
		if not tec_log or not tec_log.pesquisada("logistica_viva"):
			emit_signal("aviso_exibido", "A Estacao do Tronco Flutuante exige o saber Logistica Viva (painel de Saberes)!")
			return
	if not _tem_recursos(def):
		emit_signal("aviso_exibido", "Recursos insuficientes para construir " + def.nome)
		return
		
	modo_construcao_ativo = building_id
	_criar_fantasma(def)
	if building_id in IlhaSystemScript.PONTES and _fantasma:
		_fantasma.global_position = IlhaSystemScript.centro_ponte(building_id)
		_fantasma.rotation = IlhaSystemScript.angulo_ponte(building_id)

func cancelar_modo_construcao() -> void:
	if _movendo_no and is_instance_valid(_movendo_no):
		_movendo_no.global_position = _movendo_pos_original
		_movendo_no.visible = true
		for filho in _movendo_no.get_children():
			if filho is CollisionShape2D:
				filho.disabled = false
	_movendo_no = null
	modo_construcao_ativo = ""
	if _fantasma and is_instance_valid(_fantasma):
		_fantasma.queue_free()
	_fantasma = null

## Segurar E perto de uma construcao: pega ela para reposicionar
## sem custo (ponte nao move, ela e a passagem). Clique confirma,
## ESC/botao direito devolve ao lugar original.
func iniciar_mover_construcao(no) -> bool:
	if not is_instance_valid(no) or modo_construcao_ativo != "":
		return false
	var bid = no.get("building_id")
	if bid == null or bid in IlhaSystemScript.PONTES or not building_definitions.has(bid):
		return false
	_movendo_no = no
	_movendo_pos_original = no.global_position
	modo_construcao_ativo = bid
	_criar_fantasma(building_definitions[bid])
	_fantasma.global_position = no.global_position
	no.visible = false
	for filho in no.get_children():
		if filho is CollisionShape2D:
			filho.disabled = true
	emit_signal("aviso_exibido", "Movendo " + building_definitions[bid].nome + ": clique no novo lugar, ESC cancela.")
	return true

func esta_movendo() -> bool:
	return _movendo_no != null

func _tem_recursos(def) -> bool:
	if not _inventario:
		return false
	for res_id in def.custo.keys():
		var necessario = def.custo[res_id]
		var atual = _inventario.consultar(res_id)
		if atual < necessario:
			return false
	return true

func _criar_fantasma(def) -> void:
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
	if event.is_action_pressed("confirmar"):
		_tentar_construir()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("cancelar"):
		cancelar_modo_construcao()
		get_viewport().set_input_as_handled()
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
	if modo_construcao_ativo in IlhaSystemScript.PONTES and _fantasma and is_instance_valid(_fantasma):
		var centro_ponte = IlhaSystemScript.centro_ponte(modo_construcao_ativo)
		_fantasma.global_position = centro_ponte
		var def_ponte = building_definitions[modo_construcao_ativo]
		var vis_ponte = _fantasma.get_child(0)
		if vis_ponte and vis_ponte.has_method("set_valido"):
			vis_ponte.set_valido(_validar_posicao(centro_ponte, def_ponte))
	elif modo_construcao_ativo != "" and _fantasma and is_instance_valid(_fantasma):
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
		
		var def = building_definitions[modo_construcao_ativo]
		var valida = _validar_posicao(snap_pos, def)
		
		var vis = _fantasma.get_child(0)
		if vis and vis.has_method("set_valido"):
			vis.set_valido(valida)

func _validar_posicao(pos: Vector2, def) -> bool:
	# Ponte: so no lugar dela sobre a agua, e uma so.
	if def.id in IlhaSystemScript.PONTES:
		var centro = IlhaSystemScript.centro_ponte(def.id)
		if pos.distance_to(centro) > 64.0:
			return false
		var main_ponte = get_tree().get_root().find_child("Main", true, false)
		return not IlhaSystemScript.tem_ponte(main_ponte, def.id)
	# Anel de Viagem: um por ilha, senao a rede vira bagunca.
	if def.id == "portal_viagem":
		var ilha_pos = IlhaSystemScript.lado(pos)
		var main_portal = get_tree().get_root().find_child("Main", true, false)
		if main_portal:
			for c in main_portal.get_children():
				if str(c.get("building_id")) == "portal_viagem" and not c.is_queued_for_deletion() and c != _movendo_no and IlhaSystemScript.lado(c.global_position) == ilha_pos:
					return false
	# 1. Fora do mapa (vila + ilha nova) ou dentro da agua
	# So dentro de uma ilha do anel (nunca na agua).
	if IlhaSystemScript.lado(pos) < 0:
		return false
		
	# 2. Sobre recurso, outra construcao, player ou Guardiao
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
		
	var def = building_definitions[modo_construcao_ativo]
	var pos = _fantasma.global_position
	
	if _movendo_no and is_instance_valid(_movendo_no):
		if not _validar_posicao(pos, def):
			emit_signal("aviso_exibido", "Local inválido para construção!")
			return
		_movendo_no.global_position = pos
		_movendo_no.visible = true
		for filho in _movendo_no.get_children():
			if filho is CollisionShape2D:
				filho.disabled = false
		_movendo_no = null
		emit_signal("aviso_exibido", def.nome + " movida!")
		cancelar_modo_construcao()
		return
	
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
			
	var building_node = criar_no_construcao(def, pos)
	get_tree().get_root().find_child("Main", true, false).add_child(building_node)
	
	emit_signal("construcao_criada", def.id, pos)
	emit_signal("aviso_exibido", def.nome + " construída!")

	cancelar_modo_construcao()

func _on_construcao_criada(id: String, _posicao: Vector2) -> void:
	var def = building_definitions.get(id)
	if def and def.bonus_limite_guardioes > 0:
		limite_guardioes += def.bonus_limite_guardioes

func tem_construcao(building_id: String) -> bool:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return false
	for c in main.get_children():
		if (c.get("building_id") != null) and c.building_id == building_id and not c.is_queued_for_deletion():
			return true
	return false

func _posicao_do_edificio(building_id: String) -> Vector2:
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		for c in main.get_children():
			if (c.get("building_id") != null) and c.building_id == building_id:
				return c.global_position
	return Vector2(1920, 1920)

## Cria o no de uma construcao com script, colisao e visual certos.
## Usado ao construir pelo menu e ao carregar o save, para os dois
## caminhos nascerem iguais (Horta cresce, Serra produz, Fogueira queima...).
func criar_no_construcao(def, pos: Vector2) -> Node2D:
	var building_node
	if def.id == "fazenda":
		building_node = preload("res://scripts/core/fazenda.gd").new()
	elif def.producao_id != "" or def.dano_defesa > 0 or def.conversao_comida_qtd > 0:
		# Serra/Pedreira/Fogueira/Moinho e as construcoes novas de
		# producao/defesa/conversao usam o mesmo no generico (dados).
		building_node = preload("res://scripts/core/producao.gd").new()
	else:
		building_node = StaticBody2D.new()
		building_node.set_script(preload("res://scripts/core/building.gd"))
	building_node.name = "Building_" + def.id + "_" + str(Time.get_ticks_msec())
	building_node.set("building_id", def.id)
	# Ponte sempre no meio da agua, na direcao do bosque: save antigo
	# convertido nao pode deixar o retangulo marrom dela na grama.
	if def.id in IlhaSystemScript.PONTES:
		pos = IlhaSystemScript.centro_ponte(def.id)
	building_node.global_position = pos
	if def.id in IlhaSystemScript.PONTES:
		building_node.rotation = IlhaSystemScript.angulo_ponte(def.id)
	if def.id not in IlhaSystemScript.PONTES and def.id != "portal_viagem":
		# Ponte nao tem colisao: e a passagem sobre a agua.
		var col = CollisionShape2D.new()
		var rect = RectangleShape2D.new()
		rect.size = Vector2(def.tamanho.x * 32, def.tamanho.y * 32)
		col.shape = rect
		building_node.add_child(col)
	var vis = Node2D.new()
	vis.name = "BuildingVisual"
	vis.script = preload("res://scripts/visuals/building_visual.gd")
	vis.set("building_id", def.id)
	vis.set("is_ghost", false)
	building_node.add_child(vis)
	return building_node

## Desbloquear ilha pelo mapa: paga o custo real da ponte e cria a
## ponte no lugar dela, sem modo de posicionar. Respeita a ordem.
func desbloquear_ponte(building_id: String) -> bool:
	if building_id not in IlhaSystemScript.PONTES or not building_definitions.has(building_id):
		return false
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main or IlhaSystemScript.tem_ponte(main, building_id):
		return false
	var indice = IlhaSystemScript.PONTES.find(building_id)
	if indice > 0 and not IlhaSystemScript.tem_ponte(main, IlhaSystemScript.PONTES[indice - 1]):
		emit_signal("aviso_exibido", "Desbloqueie o bosque anterior primeiro!")
		return false
	var def = building_definitions[building_id]
	if not _tem_recursos(def):
		emit_signal("aviso_exibido", "Recursos insuficientes para " + def.nome)
		return false
	for res_id in def.custo.keys():
		if not _inventario.remover(res_id, def.custo[res_id]):
			return false
	var no = criar_no_construcao(def, IlhaSystemScript.centro_ponte(building_id))
	main.add_child(no)
	emit_signal("construcao_criada", building_id, IlhaSystemScript.centro_ponte(building_id))
	emit_signal("aviso_exibido", def.nome + " construída! Bosque desbloqueado.")
	return true
