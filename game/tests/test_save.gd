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
var _frames_espera: int = 0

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
		_player.global_position = Vector2(1585, 1776)
		_save.salvar()
		_player.global_position = Vector2(999, 999)
		_save.carregar()
		if _player.global_position != Vector2(1585, 1776):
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

		# Teste 5: save ANTIGO (com outro tipo de worker) carrega como
		# Guardioes, sem duplicar: Ninho + 3 workers = limite 3, 3 Guardioes.
		var f5 = FileAccess.open("user://save.txt", FileAccess.WRITE)
		f5.store_string("version=1\ninv:wood=10\nbuild:casa=500,500\nworker=580,360,humano,coletar,2;0;0;0;\nworker=700,360,humano,guardar,0;0;3;0;\nworker=560,500,robo,defender,0;0;0;1;\nplayer=100,200")
		f5.close()
		if not _save.carregar():
			push_error("FAIL: carregar save antigo retornou falso")
			quit(1)
		if _construcao.limite_guardioes != 3:
			push_error("FAIL: limite apos carregar 1 Ninho = " + str(_construcao.limite_guardioes) + " (esperado 3)")
			quit(1)
		var guardioes = get_nodes_in_group("workers").filter(func(w): return not w.is_queued_for_deletion())
		if guardioes.size() != 3 or _construcao.guardioes_atual() != 3:
			push_error("FAIL: Guardioes apos carregar save antigo = " + str(guardioes.size()))
			quit(1)
		for w in guardioes:
			if not w.eh_robo or not w.get_node_or_null("CharacterVisual") or not w.get_node_or_null("CollisionShape2D"):
				push_error("FAIL: Guardiao carregado invisivel/sem colisao: " + w.name)
				quit(1)
		print("PASS: Teste 5 - Save antigo vira Guardioes sem duplicar (limite 3/3, visiveis)")

		# Teste 5b: carregar de novo nao duplica Guardioes nem limite.
		if not _save.carregar():
			push_error("FAIL: segundo carregar retornou falso")
			quit(1)
		_test_stage = 5
		_aguardando_frame = true
		return false

	elif _test_stage == 5:
		var guardioes2 = get_nodes_in_group("workers").filter(func(w): return not w.is_queued_for_deletion())
		if guardioes2.size() != 3 or _construcao.limite_guardioes != 3:
			push_error("FAIL: reabrir duplicou Guardioes/limite: " + str(guardioes2.size()) + "/" + str(_construcao.limite_guardioes))
			quit(1)
		print("PASS: Teste 5b - Reabrir nao duplica Guardioes nem limite")

		# Teste 6: novo_jogo apaga o save e volta a ZERO Guardioes
		# (comeco so com o Espirito).
		_save.novo_jogo()
		if FileAccess.file_exists("user://save.txt"):
			push_error("FAIL: novo_jogo nao apagou o save")
			quit(1)
		if _construcao.limite_guardioes != 2 or _construcao.guardioes_atual() != 0:
			push_error("FAIL: novo_jogo limite/guardioes = " + str(_construcao.limite_guardioes) + "/" + str(_construcao.guardioes_atual()))
			quit(1)
		_test_stage = 2
		_aguardando_frame = true
		return false

	elif _test_stage == 2:
		var restantes = get_nodes_in_group("workers").filter(func(w): return not w.is_queued_for_deletion())
		if restantes.size() != 0:
			push_error("FAIL: novo_jogo deixou " + str(restantes.size()) + " Guardioes (esperado 0)")
			quit(1)
		print("PASS: Teste 6 - Novo jogo apaga save e volta a zero Guardioes")

		# Teste 7: reabrir o jogo (cena principal de verdade) carrega o save sozinho
		var f7 = FileAccess.open("user://save.txt", FileAccess.WRITE)
		f7.store_string("version=1\ninv:wood=7\ninv:stone=2\nworker=580,360,humano,coletar,0;0;0;0;\nworker=700,360,humano,coletar,0;0;0;0;\nplayer=100,200")
		f7.close()
		# Remove a cena instanciada à mão: no jogo real só existe uma Main.
		_main.queue_free()
		_test_stage = 3
		_aguardando_frame = true
		return false

	elif _test_stage == 3:
		change_scene_to_file("res://scenes/main.tscn")
		_test_stage = 4
		_aguardando_frame = true
		return false

	elif _test_stage == 4:
		# Espera alguns frames para a cena nova abrir e carregar o save
		_frames_espera += 1
		if _frames_espera < 10:
			return false
		if not current_scene:
			push_error("FAIL: cena principal nao reabriu")
			quit(1)
			return true
		var inv_novo = current_scene.get_node("InventarioSystem")
		if inv_novo.consultar("wood") != 7 or inv_novo.consultar("stone") != 2:
			push_error("FAIL: reabrir nao carregou o save: wood=" + str(inv_novo.consultar("wood")))
			quit(1)
			return true
		var guardioes_reabrir = get_nodes_in_group("workers").filter(func(w): return not w.is_queued_for_deletion() and w.eh_robo)
		if guardioes_reabrir.size() != 2:
			push_error("FAIL: reabrir save antigo deveria dar 2 Guardioes: " + str(guardioes_reabrir.size()))
			quit(1)
			return true
		print("PASS: Teste 7 - Reabrir carrega o save e workers antigos viram Guardioes")
		var d7 = DirAccess.open("user://")
		if d7:
			d7.remove("save.txt")
		print("\n=== TODOS OS TESTES DE SAVE/LOAD PASSARAM ===")
		quit(0)

	return false
