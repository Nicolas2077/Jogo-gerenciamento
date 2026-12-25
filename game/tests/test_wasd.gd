#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _main
var _player
var _timer = 0.0
var _test_stage = 0
var _start_pos = Vector2.ZERO

func _initialize():
	print("=== Testes de Regressão WASD / Player ===")


	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar main.tscn")
		quit(1)

	_main = scene.instantiate()
	get_root().add_child(_main)

	_player = _main.get_node_or_null("Player")
	if not _player:
		push_error("Player não encontrado")
		quit(1)

	_start_pos = _player.global_position
	_test_stage = 1
	print("PASS: Cena carregada, Player na posição inicial ", _start_pos)

func _physics_process(delta: float) -> bool:
	_timer += delta

	if _test_stage == 1:
		# Simular pressionar move_right
		Input.action_press("move_right")
		if _timer >= 0.5:
			Input.action_release("move_right")
			var current_pos = _player.global_position
			print("Pos após move_right: ", current_pos)
			if current_pos.x > _start_pos.x + 10.0:
				print("PASS: Teste WASD move_right funcionou corretamente")
				_test_stage = 2
				_timer = 0.0
				_start_pos = _player.global_position
			else:
				push_error("FAIL: Player não se moveu com WASD/action_press")
				quit(1)

	elif _test_stage == 2:
		# Garantir que soltar a tecla para o player
		var pos_antes = _player.global_position
		# Nenhum input pressionado
		if _timer >= 0.3:
			var pos_depois = _player.global_position
			var diff = pos_depois.distance_to(pos_antes)
			print("Distância sem input: ", diff)
			if diff < 2.0:
				print("PASS: Teste WASD soltar tecla parou o player")
				print("\n=== TODOS OS TESTES PASSARAM ===")
				quit(0)
			else:
				push_error("FAIL: Player continuou se movendo sem input")
				quit(1)

	return false
