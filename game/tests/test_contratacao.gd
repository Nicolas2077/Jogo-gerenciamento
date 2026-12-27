#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

## Sem contratacao e sem humanos: Ninho aumenta o limite de
## Guardioes, Fogueira converte Comida em Essencia/Folego e o
## primeiro Guardiao so nasce no Atelie (custo crescente, limite).

var _main
var _inventario
var _construcao
var _player
var _stage: int = 0
var _timer: float = 0.0

func _initialize():
	print("=== Testes Ninho, Fogueira e Primeiro Guardiao ===")
	_main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(_main)
	_inventario = _main.get_node("InventarioSystem")
	_construcao = _main.get_node("ConstrucaoSystem")
	_player = _main.get_node("Player")
	_stage = 1

func _construir(building_id: String, centro: Vector2) -> Node2D:
	_construcao.iniciar_modo_construcao(building_id)
	if _construcao.modo_construcao_ativo == "":
		return null
	var def = _construcao.building_definitions[building_id]
	for raio in [0, 96, 192, 288]:
		for dx in range(-raio, raio + 1, 64):
			for dy in range(-raio, raio + 1, 64):
				var pos = centro + Vector2(dx, dy)
				if _construcao._validar_posicao(pos, def):
					_construcao._fantasma.global_position = pos
					_construcao._tentar_construir()
					if _construcao.modo_construcao_ativo == "":
						for c in _main.get_children():
							if (c.get("building_id") != null) and c.building_id == building_id and not c.is_queued_for_deletion():
								return c
						return null
	return null

func _falha(msg: String) -> bool:
	push_error("FAIL: " + msg)
	quit(1)
	return true

func _process(delta: float) -> bool:
	_timer += delta
	if _stage == 1:
		if _timer < 0.6:
			return false
		if get_nodes_in_group("workers").size() != 0:
			return _falha("Comeco deveria ser so o Espirito, sem Guardiao")
		if _construcao.has_method("contratar_trabalhador"):
			return _falha("Contratacao ainda existe no sistema de construcao")
		print("PASS: Teste 1 - Sem contratacao, comeco so com o Espirito")
		# Ninho aumenta limite de Guardioes futuros
		_inventario.adicionar("wood", 30)
		_inventario.adicionar("stone", 20)
		_inventario.adicionar("resina", 3)
		if _construir("casa", Vector2(1761, 2057)) == null:
			return _falha("Ninho nao construiu")
		if _construcao.limite_guardioes != 3:
			return _falha("Ninho nao aumentou limite: " + str(_construcao.limite_guardioes))
		print("PASS: Teste 2 - Ninho dos Guardioes aumenta o limite para 3")
		# Fogueira: Comida vira Essencia + Folego chegando perto dela
		var fogueira = _construir("fogueira", Vector2(1920, 2057))
		if fogueira == null:
			return _falha("Fogueira nao construiu")
		_inventario.adicionar("comida", 4)
		_player.folego = 20.0
		var hud = _main.get_node("HUD")
		_player.global_position = fogueira.global_position + Vector2(0, -80)
		hud.executar_contextual(false)  # queima na Fogueira, por proximidade
		var orbe = false
		for item in get_nodes_in_group("itens_chao"):
			if str(item.item_id) == "essencia":
				orbe = true
		if (_inventario.consultar("essencia") < 1 and not orbe) or _inventario.consultar("comida") != 3 or _player.folego <= 20.0:
			return _falha("Queimar Comida nao virou Essencia/Folego: ess=" + str(_inventario.consultar("essencia")) + " comida=" + str(_inventario.consultar("comida")) + " folego=" + str(_player.folego))
		print("PASS: Teste 3 - Comida vira Essencia e Folego na Fogueira (por proximidade)")
		_stage = 2
		_timer = 0.0
	elif _stage == 2:
		# Progressao ate o primeiro Guardiao: Ponte, Serra, Atelie.
		_inventario.adicionar("wood", 80)
		_inventario.adicionar("stone", 60)
		_inventario.adicionar("tabua", 40)
		_inventario.adicionar("ferro", 40)
		_inventario.adicionar("essencia", 20)
		_construcao.iniciar_modo_construcao("ponte")
		_construcao._tentar_construir()
		if not IlhaSystemScript.tem_ponte(_main):
			return _falha("Ponte de Raizes nao construiu")
		if _construir("serraria", Vector2(1682, 2057)) == null:
			return _falha("Serra do Tronco nao construiu")
		if _construir("oficina", Vector2(896.0, 512.0)) == null:
			return _falha("Atelie nao construiu")
		if _construir("deposito", Vector2(2158, 1884)) == null:
			return _falha("Tronco-Celeiro nao construiu")
		var oficina = _main.get_node("OficinaSystem")
		var custo1 = oficina.custo_guardiao()
		_inventario.adicionar("peca_robo", 5)
		var guardiao = oficina.montar_guardiao()
		if guardiao == null or oficina.guardioes().size() != 1:
			return _falha("Primeiro Guardiao nao montou no Atelie")
		var custo2 = oficina.custo_guardiao()
		if int(custo2["peca_robo"]) <= int(custo1["peca_robo"]):
			return _falha("Custo do Guardiao nao cresceu")
		print("PASS: Teste 4 - Primeiro Guardiao montado no Atelie, custo crescente")
		_stage = 3
		_timer = 0.0
	elif _stage == 3:
		# Guardiao trabalhando e entregando (experiencia sobe a cada entrega;
		# a Serra consome madeira, entao o inventario sozinho mascara)
		_stage = 4
		_timer = 0.0
	elif _stage == 4:
		var guardioes = _main.get_node("OficinaSystem").guardioes()
		if guardioes.size() > 0 and guardioes[0].nivel_especializacao("coletar") > 0:
			print("PASS: Teste 5 - Guardiao trabalhando e entregando")
			print("\n=== TODOS OS TESTES DE NINHO/FOGUEIRA/GUARDIAO PASSARAM ===")
			quit(0)
			return true
		if _timer > 35.0:
			return _falha("Guardiao nao entregou nada")
	return false
