#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _main
var _inventario
var _construcao
var _save
var _player
var _test_stage: int = 0
var _aguardando_frame: bool = false

func _initialize():
	print("=== Testes de Save/Load JSON ===")

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena")
		quit(1)

	_main = scene.instantiate()
	if not _main:
		push_error("Falha ao instanciar cena principal")
		quit(1)

	get_root().add_child(_main)

	_inventario = _main.get_node("InventarioSystem")
	_construcao = _main.get_node("ConstrucaoSystem")
	_save = _main.get_node("SaveSystem")
	_player = _main.get_node("Player")

	if not _inventario or not _construcao or not _save or not _player:
		push_error("Sistemas não encontrados")
		quit(1)

	_test_stage = 1
	_aguardando_frame = true

func _process(delta: float) -> bool:
	if _aguardando_frame:
		_aguardando_frame = false
		return false

	if _test_stage == 1:
		# Teste 1: Salvar inventario e carregar
		_inventario.limpar()
		_inventario.adicionar("wood", 10)
		_inventario.adicionar("stone", 5)

		_save.salvar()

		# Modificar estado
		_inventario.limpar()

		# Carregar
		var ok = _save.carregar()
		if not ok:
			push_error("FAIL: Carregar retornou falso")
			quit(1)
		if _inventario.consultar("wood") != 10:
			push_error("FAIL: Inventario nao restaurou wood: " + str(_inventario.consultar("wood")))
			quit(1)
		if _inventario.consultar("stone") != 5:
			push_error("FAIL: Inventario nao restaurou stone: " + str(_inventario.consultar("stone")))
			quit(1)
		print("PASS: Teste 1 - Salvar e carregar inventario")

		# Teste 2: Salvar posicao do player e carregar
		_player.global_position = Vector2(100, 200)
		_save.salvar()
		_player.global_position = Vector2(999, 999)
		_save.carregar()
		if _player.global_position != Vector2(100, 200):
			push_error("FAIL: Player nao restaurou posicao: " + str(_player.global_position))
			quit(1)
		print("PASS: Teste 2 - Salvar e carregar posicao do player")

		# Teste 3: Save corrompido nao quebra o jogo
		var file = FileAccess.open("user://save.txt", FileAccess.WRITE)
		if file:
			file.store_string("isso nao e um save valido")
			file.close()
		var ok2 = _save.carregar()
		if ok2:
			push_error("FAIL: Carregar deveria falhar com save corrompido")
			quit(1)
		# O jogo deve continuar funcionando apos save corrompido
		_inventario.limpar()
		_inventario.adicionar("wood", 1)
		if _inventario.consultar("wood") != 1:
			push_error("FAIL: Jogo quebrou apos save corrompido")
			quit(1)
		print("PASS: Teste 3 - Save corrompido nao quebra o jogo")

		# Teste 4: Save nao encontrado
		var d = DirAccess.open("user://")
		if d:
			d.remove("save.txt")
		var ok3 = _save.carregar()
		if ok3:
			push_error("FAIL: Carregar deveria falhar sem save")
			quit(1)
		print("PASS: Teste 4 - Save nao encontrado nao quebra o jogo")

		print("\n=== TODOS OS TESTES DE SAVE/LOAD PASSARAM ===")
		quit(0)

	return false
