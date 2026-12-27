extends Node

const SAVE_PATH := "user://save.txt"
const SAVE_VERSION := 1
const AUTO_SAVE_INTERVAL := 30.0
const LIMITE_BASE := 2
const POSICOES_INICIAIS := [Vector2(580, 360), Vector2(700, 360)]

var _auto_save_timer: float = 0.0

var _inventario: InventarioSystem
var _construcao: ConstrucaoSystem
var _objetivo_sys = null
var _player: Node2D
var _main: Node

func _ready() -> void:
	_main = get_tree().get_root().find_child("Main", true, false)
	if _main:
		_inventario = _main.get_node_or_null("InventarioSystem")
		_construcao = _main.get_node_or_null("ConstrucaoSystem")
		_objetivo_sys = _main.get_node_or_null("ObjetivoSystem")
		_player = _main.get_node_or_null("Player")
	# Ao abrir o jogo de verdade (Main é a cena atual), carrega o save.
	# Nos testes a cena é instanciada à mão, então não carrega e a suíte
	# continua determinística mesmo havendo um save do jogador.
	if _main and get_tree().current_scene == _main:
		call_deferred("_carregar_ao_abrir")

func _carregar_ao_abrir() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		carregar()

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

	if _inventario:
		var itens = _inventario._itens
		for chave in itens.keys():
			linhas.append("inv:" + chave + "=" + str(itens[chave]))

	if _main:
		for c in _main.get_children():
			if c is BuildingNode and is_instance_valid(c) and not c.is_queued_for_deletion():
				var linha = "build:" + c.building_id + "=" + str(c.global_position.x) + "," + str(c.global_position.y)
				# Fazenda também salva o estágio de crescimento
				if c is BuildingNode and c.building_id == "fazenda" and c.has_method("esta_pronta"):
					linha += "," + str(c._estagio)
				linhas.append(linha)

	for w in get_tree().get_nodes_in_group("workers"):
		if is_instance_valid(w) and not w.is_queued_for_deletion():
			linhas.append("worker=" + str(w.global_position.x) + "," + str(w.global_position.y))

	if _player and is_instance_valid(_player):
		linhas.append("player=" + str(_player.global_position.x) + "," + str(_player.global_position.y))

	# Quantidade restante de cada recurso (0 = esgotado, renasce depois)
	for r in get_tree().get_nodes_in_group("recursos"):
		if r is ResourceNode and is_instance_valid(r):
			linhas.append("res:" + str(r.global_position.x) + "," + str(r.global_position.y) + "=" + str(r.quantidade_restante))

	# Estado dos objetivos
	if _objetivo_sys:
		var estado = _objetivo_sys.salvar_estado()
		linhas.append("obj:index=" + str(estado["indice_atual"]))
		linhas.append("obj:progresso=" + str(estado["progresso"]))
		for pago in estado["recompensas_pagas"]:
			linhas.append("obj:pago=" + str(pago))

	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(linhas))
		file.close()

func _coords(texto: String) -> Vector2:
	var partes = texto.split(",")
	if partes.size() < 2:
		return Vector2.ZERO
	return Vector2(partes[0].to_float(), partes[1].to_float())

func carregar() -> bool:
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_warning("Save não encontrado: " + SAVE_PATH)
		return false
	var texto = file.get_as_text()
	file.close()

	var linhas = texto.split("\n")
	var versao_valida = false
	for linha in linhas:
		if linha.begins_with("version="):
			if linha.substr(8) == str(SAVE_VERSION):
				versao_valida = true
			else:
				push_warning("Versão do save inválida")
				return false
	if not versao_valida:
		push_warning("Save sem versão válida")
		return false

	# Inventário
	if _inventario:
		_inventario.limpar()
		for linha in linhas:
			if linha.begins_with("inv:"):
				var resto = linha.substr(4)
				var eq = resto.find("=")
				if eq > 0:
					var qtd = resto.substr(eq + 1).to_int()
					if qtd > 0:
						_inventario.adicionar(resto.substr(0, eq), qtd)

	# Construções: remove as atuais e recria as do save. O limite volta à
	# base e cada Casa recriada soma 1 pelo sinal construcao_criada
	# (sem somar de novo aqui, senão conta em dobro).
	if _main and _construcao:
		for c in _main.get_children():
			if c is BuildingNode:
				c.queue_free()
		_construcao.limite_trabalhadores = LIMITE_BASE
		for linha in linhas:
			if not linha.begins_with("build:"):
				continue
			var resto = linha.substr(6)
			var eq = resto.find("=")
			if eq < 0:
				continue
			var building_id = resto.substr(0, eq)
			if not _construcao.building_definitions.has(building_id):
				continue
			var def = _construcao.building_definitions[building_id]
			# Fazenda usa seu próprio script com estágio de crescimento
			var eh_fazenda = (building_id == "fazenda")
			var nodo
			if eh_fazenda:
				nodo = preload("res://scripts/core/fazenda.gd").new()
			else:
				nodo = StaticBody2D.new()
				nodo.set_script(preload("res://scripts/core/building.gd"))
			nodo.name = "Building_" + building_id + "_load"
			nodo.set("building_id", building_id)

			# Parse posição e (opcional) estágio da fazenda
			var partes_pos = resto.substr(eq + 1).split(",")
			nodo.global_position = _coords(partes_pos[0] + "," + partes_pos[1])

			var col = CollisionShape2D.new()
			var rect = RectangleShape2D.new()
			rect.size = Vector2(def.tamanho.x * 32, def.tamanho.y * 32)
			col.shape = rect
			nodo.add_child(col)
			var vis = Node2D.new()
			vis.name = "BuildingVisual"
			vis.set_script(preload("res://scripts/visuals/building_visual.gd"))
			vis.set("building_id", building_id)
			vis.set("is_ghost", false)
			nodo.add_child(vis)
			_main.add_child(nodo)

			# Restaura o estágio de crescimento da fazenda
			if eh_fazenda and partes_pos.size() >= 3:
				var estagio = partes_pos[2].to_int()
				var fazenda = nodo
				fazenda._estagio = estagio
				fazenda._timer_crescimento = 0.0
				fazenda._atualizar_visual()

			_construcao.emit_signal("construcao_criada", building_id, nodo.global_position)

	# Trabalhadores: reposiciona os que existem, cria os que faltam
	# (com visual/colisão, via worker.gd) e remove os que sobram.
	var posicoes_salvas: Array[Vector2] = []
	for linha in linhas:
		if linha.begins_with("worker="):
			posicoes_salvas.append(_coords(linha.substr(7)))
	if not posicoes_salvas.is_empty():
		_ajustar_trabalhadores(posicoes_salvas)

	# Player
	if _player and is_instance_valid(_player):
		for linha in linhas:
			if linha.begins_with("player="):
				_player.global_position = _coords(linha.substr(7))
				break

	# Recursos: quantidade restante por posição (formato novo "res:")
	# e compatibilidade com o formato antigo "depleted=".
	for linha in linhas:
		if linha.begins_with("res:"):
			var resto = linha.substr(4)
			var eq = resto.find("=")
			if eq < 0:
				continue
			var pos = _coords(resto.substr(0, eq))
			var qtd = resto.substr(eq + 1).to_int()
			for r in get_tree().get_nodes_in_group("recursos"):
				if r is ResourceNode and r.global_position.distance_to(pos) < 16.0:
					r.definir_quantidade(qtd)
					break
		elif linha.begins_with("depleted="):
			var pos = _coords(linha.substr(9))
			for r in get_tree().get_nodes_in_group("recursos"):
				if r is ResourceNode and r.global_position.distance_to(pos) < 16.0:
					r.definir_quantidade(0)
					break

	if _construcao:
		_construcao.trabalhadores_atual = get_tree().get_nodes_in_group("workers").filter(
			func(w): return not w.is_queued_for_deletion()).size()

	# Objetivos: restaura indice, progresso e recompensas ja pagas (sem pagar de novo)
	if _objetivo_sys:
		var indice = -1
		var progresso = 0
		var pagos: Array[String] = []
		for linha in linhas:
			if linha.begins_with("obj:index="):
				indice = linha.substr(10).to_int()
			elif linha.begins_with("obj:progresso="):
				progresso = linha.substr(14).to_int()
			elif linha.begins_with("obj:pago="):
				pagos.append(linha.substr(9))
		if indice >= 0:
			var estado = {
				"indice_atual": indice,
				"progresso": progresso,
				"recompensas_pagas": pagos,
			}
			_objetivo_sys.carregar_estado(estado)

	return true

func _ajustar_trabalhadores(posicoes: Array[Vector2]) -> void:
	var atuais = get_tree().get_nodes_in_group("workers").filter(
		func(w): return not w.is_queued_for_deletion())
	var worker_script = preload("res://scripts/core/worker.gd")
	for i in posicoes.size():
		if i < atuais.size():
			atuais[i].global_position = posicoes[i]
		else:
			var w = worker_script.new()
			w.name = "Worker" + str(i + 1)
			w.set("worker_color", Color(0.9, 0.6, 0.2, 1.0))
			w.global_position = posicoes[i]
			_main.add_child(w)
	for i in range(posicoes.size(), atuais.size()):
		atuais[i].queue_free()

func novo_jogo() -> void:
	# Apaga o save: sem isto o próximo carregamento traria o jogo antigo.
	var dir = DirAccess.open("user://")
	if dir and dir.file_exists("save.txt"):
		dir.remove("save.txt")
	if _inventario:
		_inventario.limpar()
	if _main:
		for c in _main.get_children():
			if c is BuildingNode:
				c.queue_free()
	if _construcao:
		_construcao.limite_trabalhadores = LIMITE_BASE
	# Recomeça com os 2 trabalhadores iniciais, nas posições iniciais.
	var posicoes: Array[Vector2] = []
	posicoes.assign(POSICOES_INICIAIS)
	_ajustar_trabalhadores(posicoes)
	if _construcao:
		_construcao.trabalhadores_atual = posicoes.size()
	for r in get_tree().get_nodes_in_group("recursos"):
		if r is ResourceNode and r.definition:
			r.definir_quantidade(r.definition.quantidade_maxima)
	if _player and is_instance_valid(_player):
		_player.global_position = Vector2(640, 360)
	_auto_save_timer = 0.0
	if _objetivo_sys:
		_objetivo_sys.zerar()
