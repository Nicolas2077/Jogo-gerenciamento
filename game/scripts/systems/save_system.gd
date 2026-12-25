extends Node

const SAVE_PATH := "user://save.txt"
const SAVE_VERSION := 1
const AUTO_SAVE_INTERVAL := 30.0

var _auto_save_timer: float = 0.0

var _inventario: InventarioSystem
var _construcao: ConstrucaoSystem
var _player: Node2D
var _main: Node

func _ready() -> void:
	_main = get_tree().get_root().find_child("Main", true, false)
	if _main:
		_inventario = _main.get_node_or_null("InventarioSystem")
		_construcao = _main.get_node_or_null("ConstrucaoSystem")
		_player = _main.get_node_or_null("Player")

func _process(delta: float) -> void:
	_auto_save_timer += delta
	if _auto_save_timer >= AUTO_SAVE_INTERVAL:
		_auto_save_timer = 0.0
		salvar()

func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_WM_CLOSE_REQUEST:
		salvar()

func salvar() -> void:
	var linhas = []
	linhas.append("version=" + str(SAVE_VERSION))

	# Inventario
	if _inventario:
		var itens = _inventario._itens
		for chave in itens.keys():
			linhas.append("inv:" + chave + "=" + str(itens[chave]))

	# Construcoes (BuildingNode filhos de Main)
	if _main:
		for c in _main.get_children():
			if c is BuildingNode and is_instance_valid(c):
				linhas.append("build:" + c.building_id + "=" + str(c.global_position.x) + "," + str(c.global_position.y))

	# Trabalhadores (grupo "workers")
	for w in get_tree().get_nodes_in_group("workers"):
		if is_instance_valid(w):
			linhas.append("worker=" + str(w.global_position.x) + "," + str(w.global_position.y))

	# Player
	if _player and is_instance_valid(_player):
		linhas.append("player=" + str(_player.global_position.x) + "," + str(_player.global_position.y))

	# Recursos esgotados
	for r in get_tree().get_nodes_in_group("recursos"):
		if r is ResourceNode and is_instance_valid(r):
			if r.quantidade_restante <= 0:
				linhas.append("depleted=" + str(r.global_position.x) + "," + str(r.global_position.y))

	var texto = "\n".join(linhas)
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(texto)
		file.close()

func carregar() -> bool:
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_warning("Save nao encontrado: " + SAVE_PATH)
		return false

	var texto = file.get_as_text()
	file.close()

	var linhas = texto.split("\n")
	var versao_valida = false

	for linha in linhas:
		if linha == "":
			continue
		var partes = linha.split("=")
		if partes.size() < 2:
			continue
		var chave = partes[0]
		var valor = partes[1]

		if chave == "version":
			if valor == str(SAVE_VERSION):
				versao_valida = true
			else:
				push_warning("Versao do save invalida")
				return false

	if not versao_valida:
		push_warning("Save sem versao valida")
		return false

	# Inventario: clear + append
	if _inventario:
		_inventario.limpar()

	for linha in linhas:
		if linha == "":
			continue
		var partes = linha.split("=")
		if partes.size() < 2:
			continue
		var chave = partes[0]
		var valor = partes[1]

		if chave.begins_with("inv:"):
			var item_id = chave.substr(4, chave.length() - 4)
			var qtd = valor.to_int()
			if _inventario and qtd > 0:
				_inventario.adicionar(item_id, qtd)

		elif chave == "build":
			if _main and _construcao:
				var coords = valor.split(",")
				if coords.size() >= 2:
					var building_id = chave  # ja é "build", nao o id
					# Na verdade o formato é "build:id=x,y"
					pass

	# Re-processar construcoes (formato: build:id=x,y)
	if _main and _construcao:
		for linha in linhas:
			if linha == "":
				continue
			if not linha.begins_with("build:"):
				continue
			var resto = linha.substr(6, linha.length() - 6)  # remove "build:"
			var eq_pos = resto.find("=")
			if eq_pos < 0:
				continue
			var building_id = resto.substr(0, eq_pos)
			var coords_str = resto.substr(eq_pos + 1, resto.length() - eq_pos - 1)
			var coords = coords_str.split(",")
			if coords.size() < 2:
				continue
			var def = _construcao.building_definitions[building_id]
			if not def:
				continue
			var nodo = StaticBody2D.new()
			nodo.name = "Building_" + building_id + "_load"
			nodo.set_script(preload("res://scripts/core/building.gd"))
			nodo.set("building_id", building_id)
			nodo.global_position = Vector2(coords[0].to_int(), coords[1].to_int())
			var col = CollisionShape2D.new()
			var rect = RectangleShape2D.new()
			rect.size = Vector2(def.tamanho.x * 32, def.tamanho.y * 32)
			col.shape = rect
			nodo.add_child(col)
			var vis = Node2D.new()
			vis.script = preload("res://scripts/visuals/building_visual.gd")
			vis.set("building_id", building_id)
			vis.set("is_ghost", false)
			nodo.add_child(vis)
			_main.add_child(nodo)
			_construcao.emit_signal("construcao_criada", building_id, nodo.global_position)
			if building_id == "casa":
				_construcao.limite_trabalhadores += 1

	# Trabalhadores: recriar se houver menos que o salvo
	var trabalhadores_salvos = 0
	for linha in linhas:
		if linha == "worker" or linha.begins_with("worker="):
			trabalhadores_salvos += 1
	var trabalhadores_atuais = get_tree().get_nodes_in_group("workers").size()
	if trabalhadores_atuais < trabalhadores_salvos:
		var worker_script = preload("res://scripts/core/worker.gd")
		var criados = 0
		for linha in linhas:
			if not linha.begins_with("worker="):
				continue
			var coords_str = linha.substr(7, linha.length() - 7)
			var coords = coords_str.split(",")
			if coords.size() < 2:
				continue
			var w = worker_script.new()
			w.global_position = Vector2(coords[0].to_int(), coords[1].to_int())
			get_parent().add_child(w)
			criados += 1
			if criados >= (trabalhadores_salvos - trabalhadores_atuais):
				break

	# Player
	if _player and is_instance_valid(_player):
		for linha in linhas:
			if linha.begins_with("player="):
				var coords_str = linha.substr(7, linha.length() - 7)
				var coords = coords_str.split(",")
				if coords.size() >= 2:
					_player.global_position = Vector2(coords[0].to_int(), coords[1].to_int())
				break

	# Recursos esgotados
	for linha in linhas:
		if not linha.begins_with("depleted="):
			continue
		var coords_str = linha.substr(9, linha.length() - 9)
		var coords = coords_str.split(",")
		if coords.size() < 2:
			continue
		var pos = Vector2(coords[0].to_int(), coords[1].to_int())
		for r in get_tree().get_nodes_in_group("recursos"):
			if r is ResourceNode and is_instance_valid(r):
				if r.global_position.distance_to(pos) < 16.0:
					r.quantidade_restante = 0

	return true

func novo_jogo() -> void:
	if _inventario:
		_inventario.limpar()
	if _main:
		for c in _main.get_children():
			if c is BuildingNode and is_instance_valid(c):
				c.queue_free()
	for w in get_tree().get_nodes_in_group("workers"):
		if is_instance_valid(w):
			w.queue_free()
	if _construcao:
		_construcao.limite_trabalhadores = 2
		_construcao.trabalhadores_atual = 0
	if _player and is_instance_valid(_player):
		_player.global_position = Vector2(640, 360)
