extends SceneTree

## Regressao: coletar Comida NUNCA queima sozinha na Fogueira.
## Queimar e so por interacao explicita por proximidade (E/A).
var _cena
var _construcao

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
						for c in _cena.get_children():
							if c.get("building_id") == building_id:
								return c
	return null

func _initialize() -> void:
	_cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(_cena)
	await create_timer(0.6).timeout
	var falhas = 0
	var hud = _cena.get_node("HUD")
	var inv = _cena.get_node("InventarioSystem")
	var player = _cena.get_node("Player")
	_construcao = _cena.get_node("ConstrucaoSystem")
	inv.adicionar("wood", 40)
	inv.adicionar("stone", 30)
	inv.adicionar("resina", 3)
	var fogueira = _construir("fogueira", Vector2(1920, 2057))
	if not fogueira:
		print("FAIL: Fogueira nao construiu")
		quit(1)
		return
	# Coletar Comida (mochila) com a Fogueira ja construida
	player.global_position = fogueira.global_position + Vector2(0, -80)
	var ess_antes = inv.consultar("essencia")
	inv.pegar("comida", 3)
	print("ANTES: Comida=", inv.consultar("comida"), " Essencia=", ess_antes)
	if inv.consultar("comida") != 3:
		print("FAIL: coletar Comida nao foi para a mochila")
		falhas += 1
	# Chamada nao-manual nunca queima
	if fogueira.converter_comida(false) != 0 or inv.consultar("comida") != 3:
		print("FAIL: converter_comida(false) queimou")
		falhas += 1
	else:
		print("PASS: conversao nao-manual recusada")
	# Esperar alem do antigo intervalo automatico (6s): nada muda
	await create_timer(7.0).timeout
	print("DEPOIS DE 7s SEM APERTAR E: Comida=", inv.consultar("comida"), " Essencia=", inv.consultar("essencia"))
	if inv.consultar("comida") != 3 or inv.consultar("essencia") != ess_antes:
		print("FAIL: Comida queimou sozinha")
		falhas += 1
	else:
		print("PASS: Comida coletada nao queimou sozinha")
	# Interacao explicita na Fogueira queima 1 e gera Essencia
	var fada_teste = get_nodes_in_group("fada")[0] if not get_nodes_in_group("fada").is_empty() else null
	if fada_teste:
		fada_teste.set_process(false)
	for item in get_nodes_in_group("itens_chao"):
		item.queue_free()
	await create_timer(0.3).timeout
	var opcoes = hud.opcoes_contextuais()
	if opcoes.is_empty() or opcoes[0]["acao"] != "queimar" or not opcoes[0]["habilitado"]:
		print("FAIL: opcao de queimar nao apareceu perto: ", opcoes)
		falhas += 1
	hud.executar_contextual(false)
	for item in get_nodes_in_group("itens_chao"):
		if str(item.item_id) == "essencia":
			player.global_position = item.global_position + Vector2(40, 0)
	await create_timer(1.6).timeout  # orbe de Essencia cai e a auto-coleta pega
	print("APOS E NA FOGUEIRA: Comida=", inv.consultar("comida"), " Essencia=", inv.consultar("essencia"))
	if inv.consultar("comida") != 2 or inv.consultar("essencia") != ess_antes + 1:
		print("FAIL: E na Fogueira nao queimou 1 Comida -> 1 Essencia")
		falhas += 1
	else:
		print("PASS: E na Fogueira queimou 1 Comida -> 1 Essencia")
	if falhas == 0:
		print("=== TODOS OS TESTES COMIDA NAO QUEIMA SOZINHA PASSARAM ===")
	quit(1 if falhas > 0 else 0)
