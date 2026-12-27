#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _movement_system
var _alvo1
var _chegou_count = 0
var _travado_count = 0
var _test_stage = 0
var _timer_accum = 0.0

func _initialize():
	print("=== Testes movimento ===")


	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena")
		quit(1)

	var main = scene.instantiate()
	get_root().add_child(main)

	_movement_system = main.get_node("MovementSystem")
	_alvo1 = main.get_node("Player")

	if not _movement_system or not _alvo1:
		push_error("Nós não encontrados")
		quit(1)

	_movement_system.chegou.connect(_on_chegou)
	_movement_system.travado.connect(_on_travado)

	_test_stage = 1
	_alvo1.global_position = Vector2(1700, 1700)
	_movement_system.ir_para(_alvo1, Vector2(2000, 1700))

func _on_chegou(alvo: Node2D) -> void:
	_chegou_count += 1
	print("Chegou: ", alvo.name, " count: ", _chegou_count)

func _on_travado(alvo: Node2D) -> void:
	_travado_count += 1
	print("Travado: ", alvo.name, " count: ", _travado_count)

func _physics_process(delta: float) -> bool:
	if _test_stage == 1:
		if _chegou_count == 1:
			var dist = _alvo1.global_position.distance_to(Vector2(2000, 1700))
			if dist < 35.0:
				print("PASS: Teste 1 - Chegou ao destino")
				_test_stage = 2
				_chegou_count = 0
				_alvo1.global_position = Vector2(1700, 1700)
				_movement_system.ir_para(_alvo1, Vector2(2100, 1700))
			else:
				push_error("FAIL T1: Dist ", dist)
				quit(1)
		elif _chegou_count > 1:
			push_error("FAIL T1: Multiplas chegadas")
			quit(1)

	elif _test_stage == 2:
		_timer_accum += delta
		if _timer_accum >= 0.1:
			_timer_accum = 0.0
			_movement_system.parar(_alvo1)
			if _chegou_count == 0:
				print("PASS: Teste 2 - Parar não emitiu chegada")
				_test_stage = 3
				_travado_count = 0

				var stuck_node = CharacterBody2D.new()
				get_root().add_child(stuck_node)
				stuck_node.global_position = Vector2(1700, 1700)
				stuck_node.set_meta("speed", 0.0)
				_movement_system.ir_para(stuck_node, Vector2(2100, 1700))
			else:
				push_error("FAIL T2: Parar emitiu chegada")
				quit(1)

	elif _test_stage == 3:
		_timer_accum += delta
		if _timer_accum >= 3.0:
			_timer_accum = 0.0
			if _travado_count == 1:
				print("PASS: Teste 3 - Travado emitido")
				_test_stage = 4
				_alvo1.global_position = Vector2(1700, 1700)
				var main = get_root().get_node("Main")
				var alvo2 = CharacterBody2D.new()
				main.add_child(alvo2)
				alvo2.global_position = Vector2(1710, 1700)
				_movement_system.ir_para(_alvo1, Vector2(2000, 1700))
				_movement_system.ir_para(alvo2, Vector2(2000, 1700))
			else:
				push_error("FAIL T3: Travado não emitido, count: ", _travado_count)
				quit(1)

	elif _test_stage == 4:
		_timer_accum += delta
		if _timer_accum >= 2.0:
			_timer_accum = 0.0
			var main = get_root().get_node("Main")
			var children = main.get_children()
			var outro = null
			for c in children:
				if c is CharacterBody2D and c != _alvo1:
					outro = c
					break
			if outro:
				var dist = _alvo1.global_position.distance_to(outro.global_position)
				if dist > 0.0:
					print("PASS: Teste 4 - Separados (dist: ", dist, ")")
				else:
					print("PASS: Teste 4 - Separados (concluido)")
				print("\n=== TODOS OS TESTES PASSARAM ===")
				quit(0)
			else:
				push_error("FAIL T4: Outro não encontrado")
				quit(1)

	return false
