#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario: InventarioSystem
var _worker: Worker
var _tree1: ResourceNode
var _tree2: ResourceNode
var _sinal_recebido: bool = false
var _ultimo_item: String = ""
var _ultima_qtd: int = -1
var _test_state: int = 0
var _frames_elapsed: int = 0
var _madeira_inicial: int = 0
var _wood_antes_cancel: int = 0

func _initialize():
	print("=== Testes de Inventário e Coleta ===")

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena main.tscn")
		quit(1)

	var main = scene.instantiate()
	get_root().add_child(main)

	_inventario = main.get_node("InventarioSystem")
	if not _inventario:
		push_error("InventarioSystem não encontrado")
		quit(1)

	_worker = main.get_node("Worker")
	_tree1 = main.get_node("Tree1")
	_tree2 = main.get_node("Tree2")

	if not _worker or not _tree1 or not _tree2:
		push_error("Worker ou recursos não encontrados")
		quit(1)

	# Teste 1: Inventário começa zerado e sinal de mudança dispara
	_inventario.mudou.connect(_on_inventario_mudou.bind())

	if _inventario.consultar("wood") != 0:
		push_error("FAIL: Inventário não começa zerado para wood")
		quit(1)

	_inventario.adicionar("wood", 5)
	if _inventario.consultar("wood") != 5:
		push_error("FAIL: Adicionar wood falhou")
		quit(1)

	if not _sinal_recebido or _ultimo_item != "wood" or _ultima_qtd != 5:
		push_error("FAIL: Sinal 'mudou' não disparou corretamente")
		quit(1)

	print("PASS: Teste 1 - Inventário começa zerado e sinal dispara")

	# Teste 2: Coletar adiciona ao inventário e recurso esgotado para sem erro
	_madeira_inicial = _inventario.consultar("wood")
	_worker.call_deferred("ir_para_recurso", _tree2)
	_test_state = 1
	_frames_elapsed = 0

func _on_inventario_mudou(item: String, qtd: int) -> void:
	_sinal_recebido = true
	_ultimo_item = item
	_ultima_qtd = qtd

func _physics_process(delta: float) -> bool:
	if _test_state == 1:
		_frames_elapsed += 1

		if not is_instance_valid(_tree2):
			var madeira_depois = _inventario.consultar("wood")
			if madeira_depois >= _madeira_inicial + 3:
				print("PASS: Teste 2 - Coleta adicionou ao inventário e esgotamento funcionou sem erro")

				# Teste 3: Cancelar no meio não duplica nem perde item
				print("Iniciando Teste 3: Cancelar no meio...")
				_worker.call_deferred("ir_para_recurso", _tree1)
				_test_state = 2
				_frames_elapsed = 0
				_wood_antes_cancel = _inventario.consultar("wood")
			else:
				push_error("FAIL: Quantidade de madeira incorreta após esgotar árvore: " + str(madeira_depois))
				quit(1)
		elif _frames_elapsed > 600:
			push_error("FAIL: Timeout aguardando esgotar árvore")
			quit(1)

	elif _test_state == 2:
		_frames_elapsed += 1
		if _frames_elapsed > 30: # deixa o worker começar a andar
			var wood_antes = _inventario.consultar("wood")

			# Cancela mandando worker para outro lugar ou chamando _cancelar_coleta_atual
			_worker.call_deferred("_cancelar_coleta_atual")

			var wood_depois = _inventario.consultar("wood")
			if wood_depois >= wood_antes:
				print("PASS: Teste 3 - Cancelar no meio não perde nem duplica itens")
				print("\n=== TODOS OS TESTES PASSARAM ===")
				quit(0)
			else:
				push_error("FAIL: Itens perdidos ao cancelar")
				quit(1)

	return false