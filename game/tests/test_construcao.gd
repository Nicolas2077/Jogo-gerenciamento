#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario: InventarioSystem
var _construcao_sys: ConstrucaoSystem
var _main: Node
var _test_stage: int = 0
var _awaiting_frame: bool = false

func _initialize():
	print("=== Testes de Construção ===")


	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("FAIL: Falha ao carregar main.tscn")
		quit(1)

	_main = scene.instantiate()
	if not _main:
		push_error("FAIL: Falha ao instanciar cena principal")
		quit(1)

	get_root().add_child(_main)

	_inventario = _main.get_node("InventarioSystem")
	_construcao_sys = _main.get_node("ConstrucaoSystem")

	if not _inventario or not _construcao_sys:
		push_error("FAIL: Sistemas não encontrados")
		quit(1)

	# Os sistemas carregam dependências no _ready, que só roda apos o
	# primeiro frame. Aguarda um frame antes de chamar os sistemas.
	_test_stage = 1
	_awaiting_frame = true

func _process(delta: float) -> bool:
	if _awaiting_frame:
		_awaiting_frame = false
		if _test_stage == 1:
			# Teste 1: Sem recursos não entra em modo
			_inventario.limpar()
			_construcao_sys.iniciar_modo_construcao("casa")
			if _construcao_sys.modo_construcao_ativo != "":
				push_error("FAIL: Entrou em modo construção sem recursos")
				quit(1)
			print("PASS: Teste 1 - Sem recursos bloqueia modo construção")

			# Teste 2: Recursos insuficientes para depósito
			_inventario.adicionar("wood", 1)
			_construcao_sys.iniciar_modo_construcao("deposito")
			if _construcao_sys.modo_construcao_ativo != "":
				push_error("FAIL: Entrou em modo construção com recursos insuficientes")
				quit(1)
			print("PASS: Teste 2 - Recursos insuficientes bloqueiam depósito")

			# Teste 3: Com recursos suficientes para casa
			_inventario.adicionar("wood", 5) # Total 6 wood
			_construcao_sys.iniciar_modo_construcao("casa")
			if _construcao_sys.modo_construcao_ativo != "casa":
				push_error("FAIL: Não entrou em modo construção com recursos suficientes")
				quit(1)
			print("PASS: Teste 3 - Entrou em modo construção com recursos suficientes")

			# Teste 4: Cancelar não gasta nada
			_construcao_sys.cancelar_modo_construcao()
			if _inventario.consultar("wood") != 6:
				push_error("FAIL: Cancelar gastou recursos incorretamente: " + str(_inventario.consultar("wood")))
				quit(1)
			print("PASS: Teste 4 - Cancelar preserva recursos")

			# Teste 5: Construir em posição válida desconta custo exato uma vez
			_construcao_sys.iniciar_modo_construcao("casa")
			# Aguarda um frame para o fantasma ser criado
			_test_stage = 5
			_awaiting_frame = true
			return false

	if _test_stage == 5:
		# Simula posição válida
		_construcao_sys._fantasma.global_position = Vector2(500, 500)
		_construcao_sys._tentar_construir()

		if _inventario.consultar("wood") != 3:
			push_error("FAIL: Custo incorreto descontado: " + str(_inventario.consultar("wood")))
			quit(1)

		print("PASS: Teste 5 - Construir descontou custo exato uma única vez (wood=3)")

		# Teste 6: Posição inválida (sobre outra construção)
		_construcao_sys.iniciar_modo_construcao("casa")
		_test_stage = 6
		_awaiting_frame = true
		return false

	elif _test_stage == 6:
		_construcao_sys._fantasma.global_position = Vector2(500, 500)

		var wood_antes = _inventario.consultar("wood")
		_construcao_sys._tentar_construir()

		if _inventario.consultar("wood") != wood_antes:
			push_error("FAIL: Construiu em posição inválida e descontou recursos")
			quit(1)

		print("PASS: Teste 6 - Posição inválida recusada sem gastar recursos")

		print("\n=== TODOS OS TESTES DE CONSTRUÇÃO PASSARAM ===")
		quit(0)

	return false
