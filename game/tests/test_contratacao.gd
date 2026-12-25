#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _main
var _inventario
var _construcao
var _test_stage: int = 0
var _aguardando_frame: bool = false # aguarda o _ready de todos os nos (incluindo contagem de trabalhadores)

func _trabalhadores() -> int:
	return get_nodes_in_group("workers").size()

func _initialize():
	print("=== Testes de Contratacao e Limite de Trabalhadores ===")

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
	if not _inventario or not _construcao:
		push_error("Sistemas não encontrados")
		quit(1)

	# Os sistemas e os workers irmãos carregam dependencias no _ready, que so
	# rola apos o primeiro frame. Aguarda um frame antes de iniciar os testes.
	_test_stage = 1
	_aguardando_frame = true

func _process(delta: float) -> bool:
	if _aguardando_frame:
		_aguardando_frame = false
		return false

	if _test_stage == 1:
		# Teste 1: com recursos disponíveis, mas no limite inicial (2), contratar fica bloqueado
		_inventario.limpar()
		_inventario.adicionar("wood", 3)
		_inventario.adicionar("stone", 2)
		_construcao.contratar_trabalhador()
		if _trabalhadores() != 2:
			push_error("FAIL: Contratou trabalhador sem aumento de limite (grupo=" + str(_trabalhadores()) + ")")
			quit(1)
		print("PASS: Teste 1 - Contratar bloqueado no limite inicial (2/2)")

		# Teste 2: construir primeira Casa aumenta o limite para 3
		_inventario.limpar()
		_inventario.adicionar("wood", 3)
		_construcao.iniciar_modo_construcao("casa")
		_test_stage = 2
		_aguardando_frame = true # aguarda o fantasma ser criado
		return false

	elif _test_stage == 2:
		_construcao._fantasma.global_position = Vector2(500, 500)
		_construcao._tentar_construir()
		if _inventario.consultar("wood") != 0:
			push_error("FAIL: Casa nao descontou custo: wood=" + str(_inventario.consultar("wood")))
			quit(1)
		if _construcao.limite_trabalhadores != 3:
			push_error("FAIL: Casa nao aumentou limite: " + str(_construcao.limite_trabalhadores))
			quit(1)
		print("PASS: Teste 2 - Casa construída; limite de trabalhadores agora 3")

		# Teste 3: contratar primeiro trabalhador (custo 3 wood + 2 stone)
		_inventario.limpar()
		_inventario.adicionar("wood", 3)
		_inventario.adicionar("stone", 2)
		_construcao.contratar_trabalhador()
		_test_stage = 3
		_aguardando_frame = true # aguarda o novo trabalhador entrar no grupo
		return false

	elif _test_stage == 3:
		if _trabalhadores() != 3:
			push_error("FAIL: Nao contratou trabalhador (grupo=" + str(_trabalhadores()) + ")")
			quit(1)
		if _inventario.consultar("wood") != 0 or _inventario.consultar("stone") != 0:
			push_error("FAIL: Custo de contratacao descontado errado: wood=" + str(_inventario.consultar("wood")) + " stone=" + str(_inventario.consultar("stone")))
			quit(1)
		# O novo trabalhador nasce perto da Casa em (500, 500)
		var perto = false
		for w in get_nodes_in_group("workers"):
			if w.global_position.distance_to(Vector2(500, 500)) < 100.0:
				perto = true
				break
		if not perto:
			push_error("FAIL: Novo trabalhador nao nasceu perto da Casa")
			quit(1)
		for w in get_nodes_in_group("workers"):
			if not w.get_node_or_null("CharacterVisual") or not w.get_node_or_null("CollisionShape2D"):
				push_error("FAIL: Trabalhador contratado invisivel/sem colisao: " + w.name)
				quit(1)
		print("PASS: Teste 3 - Trabalhador contratado visivel, custo descontado uma vez, nasceu perto da Casa")

		# Teste 4: segunda Casa aumenta o limite para 4
		_inventario.limpar()
		_inventario.adicionar("wood", 3)
		_construcao.iniciar_modo_construcao("casa")
		_test_stage = 4
		_aguardando_frame = true
		return false

	elif _test_stage == 4:
		var casa_def = _construcao.building_definitions["casa"]
		var posicoes = [Vector2(600, 500), Vector2(700, 500), Vector2(500, 300), Vector2(700, 700), Vector2(300, 500)]
		var construido = false
		for pos in posicoes:
			if _construcao._validar_posicao(pos, casa_def):
				_construcao._fantasma.global_position = pos
				_construcao._tentar_construir()
				construido = true
				break
		if not construido:
			push_error("FAIL: Nao encontrou posicao valida para a segunda Casa")
			quit(1)
		if _construcao.limite_trabalhadores != 4:
			push_error("FAIL: Segunda Casa nao aumentou limite: " + str(_construcao.limite_trabalhadores))
			quit(1)
		print("PASS: Teste 4 - Segunda Casa construída; limite agora 4")

		# Teste 5: contratar segundo trabalhador (chega ao limite 4/4)
		_inventario.limpar()
		_inventario.adicionar("wood", 3)
		_inventario.adicionar("stone", 2)
		_construcao.contratar_trabalhador()
		_test_stage = 5
		_aguardando_frame = true
		return false

	elif _test_stage == 5:
		if _trabalhadores() != 4:
			push_error("FAIL: Nao contratou segundo trabalhador (grupo=" + str(_trabalhadores()) + ")")
			quit(1)
		print("PASS: Teste 5 - Segundo trabalhador contratado (limite 4/4)")

		# Teste 6: limite atingido bloqueia nova contratacao
		_inventario.limpar()
		_inventario.adicionar("wood", 3)
		_inventario.adicionar("stone", 2)
		_construcao.contratar_trabalhador()
		if _trabalhadores() != 4:
			push_error("FAIL: Contratou trabalhador acima do limite: " + str(_trabalhadores()) + " (esperado 4)")
			quit(1)
		print("PASS: Teste 6 - Contratar bloqueado ao atingir o limite")

		print("\n=== TODOS OS TESTES DE CONTRATACAO PASSARAM ===")
		quit(0)

	return false
