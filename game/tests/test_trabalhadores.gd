#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

## Comeco so com o Espirito: nenhum Guardiao na cena. Guardiao
## montado (entidade do Atelie) coleta e entrega sozinho, bebendo
## Essencia; sem Essencia desliga e reabastece quando ela volta.

var _main
var _inventario
var _timer = 0.0
var _stage = 0
var _guardiao = null

func _initialize():
	print("=== Testes Guardioes de Madeira ===")
	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar main.tscn")
		quit(1)
	_main = scene.instantiate()
	get_root().add_child(_main)
	_inventario = _main.get_node_or_null("InventarioSystem")
	_stage = 1

func _physics_process(delta: float) -> bool:
	_timer += delta
	if _stage == 1:
		if _timer < 0.6:
			return false
		if get_nodes_in_group("workers").size() != 0:
			push_error("FAIL: jogo deveria comecar sem nenhum Guardiao")
			quit(1)
			return true
		if _main.get_node("OficinaSystem").montar_guardiao() != null:
			push_error("FAIL: Guardiao montou sem Atelie/Ponte (deveria ser conquista)")
			quit(1)
			return true
		print("PASS: Teste 1 - Comeco so com o Espirito, Guardiao bloqueado sem Atelie")
		# Entidade do Guardiao (como o Atelie monta) trabalhando.
		_inventario.adicionar("essencia", 5)
		_guardiao = preload("res://scripts/core/worker.gd").new()
		_guardiao.name = "Guardiao1"
		_guardiao.global_position = Vector2(1883, 1920)
		_main.add_child(_guardiao)
		_stage = 2
		_timer = 0.0
	elif _stage == 2:
		if _inventario.consultar("wood") + _inventario.consultar("stone") > 0:
			print("PASS: Teste 2 - Guardiao coleta e entrega sozinho")
			# Sem Essencia desliga; com Essencia reabastece e volta.
			while _inventario.consultar("essencia") > 0:
				_inventario.remover("essencia", _inventario.consultar("essencia"))
			_guardiao._atualizar_energia(46.0)
			var desligou = _guardiao.desligado
			_inventario.adicionar("essencia", 3)
			_guardiao._atualizar_energia(0.1)
			if not desligou or _guardiao.desligado:
				push_error("FAIL: Guardiao nao desligou/reabasteceu com Essencia")
				quit(1)
				return true
			print("PASS: Teste 3 - Guardiao bebe Essencia, desliga sem ela e reabastece")
			print("\n=== TODOS OS TESTES DE GUARDIOES PASSARAM ===")
			quit(0)
			return true
		if _timer > 30.0:
			push_error("FAIL: Guardiao nao entregou nada em 30s")
			quit(1)
			return true
	return false
