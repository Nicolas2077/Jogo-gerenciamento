#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario
var _player
var _tree1
var _tree2
var _test_state: int = 0
var _frames_elapsed: int = 0
var _madeira_inicial: int = 0

func _initialize():
	print("=== Testes de Clique e Coleta ===")

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena main.tscn")
		quit(1)

	var main = scene.instantiate()
	get_root().add_child(main)

	_inventario = main.get_node("InventarioSystem")
	_player = main.get_node("Player")
	_tree1 = main.get_node("Tree1")
	_tree2 = main.get_node("Tree2")

	if not _inventario or not _player or not _tree1 or not _tree2:
		push_error("Nós principais não encontrados")
		quit(1)

	_madeira_inicial = _inventario.consultar("wood")

	# Teste 1: Simular clique esquerdo no recurso Tree2 usando a point query do _unhandled_input do Player
	# Posicionamos o mouse do viewport sobre a Tree2 em (800, 400)
	var viewport = main.get_viewport()
	viewport.warp_mouse(Vector2(800, 400))

	var ev = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true

	# Aciona diretamente o input handler do player simulando o clique do Nicolas na árvore
	_player._unhandled_input(ev)

	_test_state = 1
	_frames_elapsed = 0
	print("INFO: Clique esquerdo simulado na árvore Tree2 em (800, 400)")

func _physics_process(delta: float) -> bool:
	if _test_state == 1:
		_frames_elapsed += 1
		if not is_instance_valid(_tree2) or _inventario.consultar("wood") > _madeira_inicial:
			print("PASS: Teste - Clique no recurso acionou movimentação, chegada e coleta com sucesso")
			print("\n=== TODOS OS TESTES PASSARAM ===")
			quit(0)
		elif _frames_elapsed > 400:
			push_error("FAIL: Timeout aguardando conclusão da coleta após clique")
			quit(1)

	return false
