#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _main
var _workers = []
var _inventario
var _timer = 0.0
var _test_passed = false

func _initialize():
	print("=== Testes Trabalhadores Autônomos ===")


	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar main.tscn")
		quit(1)

	_main = scene.instantiate()
	get_root().add_child(_main)

	_inventario = _main.get_node_or_null("InventarioSystem")
	if not _inventario:
		push_error("InventarioSystem não encontrado")
		quit(1)

	for c in _main.get_children():
		if c.name.begins_with("Worker"):
			_workers.append(c)

	if _workers.size() < 2:
		push_error("Trabalhadores autônomos não encontrados na cena (precisa de 2)")
		quit(1)

	print("PASS: Cena carregada com 2 trabalhadores autônomos")

func _physics_process(delta: float) -> bool:
	_timer += delta

	# Simular alguns segundos para ver os trabalhadores saindo, coletando e entregando
	if _timer >= 25.0:
		var madeira = _inventario.consultar("wood")
		var pedra = _inventario.consultar("stone")
		print("Inventário atual -> Madeira: ", madeira, ", Pedra: ", pedra)

		if madeira > 0 or pedra > 0:
			print("PASS: Teste Trabalhadores Autônomos - Coletaram e entregaram com sucesso!")
			print("\n=== TODOS OS TESTES PASSARAM ===")
			quit(0)
		else:
			push_error("FAIL: Trabalhadores nao entregaram nada em 25s")
			quit(1)

	return false
