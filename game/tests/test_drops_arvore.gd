extends SceneTree

## Drops de verdade: coletar arvore pelo clique derruba Madeira no
## chao (nada direto na HUD); auto-coleta desligada so pega com [E],
## ligada pega ao encostar; Luma e Guardiao tambem derrubam drop;
## producao e inimigo idem.
var _falhas := 0

func _ok(cond: bool, msg: String) -> bool:
	if cond:
		print("PASS: ", msg)
	else:
		print("FAIL: ", msg)
		_falhas += 1
	return cond

func _drops(item_id: String = "") -> Array:
	var achados: Array = []
	for item in get_nodes_in_group("itens_chao"):
		if is_instance_valid(item) and (item_id == "" or str(item.item_id) == item_id):
			achados.append(item)
	return achados

func _esperar_drop(item_id: String, origem: String, segundos: float):
	var tempo := 0.0
	while tempo < segundos:
		for item in _drops(item_id):
			if origem == "" or str(item.origem) == origem:
				return item
		await create_timer(0.1).timeout
		tempo += 0.1
	return null

func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.6).timeout
	var player = cena.get_node("Player")
	var inv = cena.get_node("InventarioSystem")
	var hud = cena.get_node("HUD")
	var fada = cena.get_node_or_null("Fada")
	if fada:
		fada.set_process(false)
	# Limpa drops do inicio para o teste enxergar so os dele.
	for item in _drops():
		item.queue_free()
	await create_timer(0.2).timeout
	inv.limpar()

	var arvores: Array = []
	for c in cena.get_children():
		if c.get("resource_id") != null and str(c.resource_id) == "wood" and c.quantidade_restante > 2:
			arvores.append(c)
	arvores.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	if not _ok(arvores.size() >= 3, "Drops - ha arvores para coletar"):
		quit(1)
		return

	# 1) Auto-coleta DESLIGADA: clique na arvore derruba Madeira no
	# chao e ela NAO entra na mochila sozinha.
	if inv.auto_coleta():
		inv.alternar_auto_coleta()
	var madeira_antes = inv.consultar("wood")
	player.global_position = arvores[0].global_position + Vector2(120, 40)
	player.handle_click(arvores[0].global_position)
	var drop = await _esperar_drop("wood", "espirito", 8.0)
	_ok(drop != null and drop.visible, "Drops - clicar na arvore derrubou Madeira visivel no chao")
	await create_timer(1.6).timeout
	_ok(inv.consultar("wood") == madeira_antes and is_instance_valid(drop),
		"Drops - auto-coleta desligada: Madeira ficou no chao, HUD nao subiu")
	if drop and is_instance_valid(drop):
		_ok(drop.nome_item() == "Madeira", "Drops - drop mostra o nome Madeira")
		var opcoes = hud.opcoes_contextuais()
		var tem_prompt = false
		for opcao in opcoes:
			if str(opcao["texto"]).contains("Pegar Madeira"):
				tem_prompt = true
		_ok(tem_prompt, "Drops - balaozinho [E] Pegar Madeira perto do drop")
		hud.executar_contextual(false)
		await create_timer(0.3).timeout
		_ok(inv.consultar("wood") == madeira_antes + 1,
			"Drops - [E] pegou a Madeira e a mochila subiu")

	# 2) Auto-coleta LIGADA: drop aparece e depois entra ao encostar.
	if not inv.auto_coleta():
		inv.alternar_auto_coleta()
	madeira_antes = inv.consultar("wood")
	player.global_position = arvores[1].global_position + Vector2(120, 40)
	player.handle_click(arvores[1].global_position)
	var drop2 = await _esperar_drop("wood", "espirito", 8.0)
	_ok(drop2 != null, "Drops - com auto-coleta ligada o drop tambem cai no chao primeiro")
	var tempo := 0.0
	while inv.consultar("wood") <= madeira_antes and tempo < 5.0:
		await create_timer(0.1).timeout
		tempo += 0.1
	_ok(inv.consultar("wood") == madeira_antes + 1,
		"Drops - auto-coleta pegou o drop ao encostar e a mochila subiu")

	# 3) Luma derruba drop (nao entrega direto).
	if fada:
		for item in _drops():
			item.queue_free()
		await create_timer(0.2).timeout
		player.global_position = arvores[2].global_position + Vector2(90, 0)
		fada.global_position = player.global_position + Vector2(40, -40)
		fada.set_process(true)
		var drop_luma = await _esperar_drop("", "luma", 8.0)
		_ok(drop_luma != null, "Drops - Luma coletou e derrubou item no chao: " + (str(drop_luma.item_id) if drop_luma else "nenhum"))
		fada.set_process(false)

	# 4) Guardiao derruba drop reservado, pega e entrega.
	for item in _drops():
		item.queue_free()
	await create_timer(0.2).timeout
	inv.adicionar("essencia", 20)
	var guardiao = preload("res://scripts/core/worker.gd").new()
	guardiao.name = "GuardiaoDrops"
	guardiao.global_position = arvores[2].global_position + Vector2(140, 60)
	cena.add_child(guardiao)
	var viu_reservado = false
	var total_antes = inv.consultar("wood") + inv.consultar("stone") + inv.consultar_celeiro("wood") + inv.consultar_celeiro("stone")
	tempo = 0.0
	while tempo < 14.0:
		for item in _drops():
			if item.reservado():
				viu_reservado = true
		var total = inv.consultar("wood") + inv.consultar("stone") + inv.consultar_celeiro("wood") + inv.consultar_celeiro("stone")
		if viu_reservado and total > total_antes:
			break
		await create_timer(0.1).timeout
		tempo += 0.1
	_ok(viu_reservado, "Drops - Guardiao derrubou drop reservado no chao ao coletar")
	var total_depois = inv.consultar("wood") + inv.consultar("stone") + inv.consultar_celeiro("wood") + inv.consultar_celeiro("stone")
	_ok(total_depois > total_antes, "Drops - Guardiao pegou o drop e entregou")

	# 5) Producao concluida e inimigo morto derrubam no chao.
	var construcao = cena.get_node("ConstrucaoSystem")
	var def_serra = construcao.building_definitions.get("serraria")
	if def_serra:
		var serra = construcao.criar_no_construcao(def_serra, Vector2(1841, 2172))
		cena.add_child(serra)
		await create_timer(0.3).timeout
		serra.estoque["wood"] = 4
		var gerado = serra.produzir_ciclo()
		await create_timer(0.2).timeout
		_ok(gerado != "" and not _drops(gerado).is_empty(),
			"Drops - producao concluida derrubou " + gerado + " no chao")
	var inimigos_sys = cena.get_node_or_null("InimigosSystem")
	var inimigo_teste = inimigos_sys.spawn_da_ilha(1, Vector2(3200, 1920)) if inimigos_sys else null
	if inimigo_teste:
		var drops_antes = _drops().size()
		inimigo_teste.receber_dano(99999, player)
		await create_timer(0.3).timeout
		_ok(_drops().size() > drops_antes, "Drops - inimigo morto derrubou itens no chao")

	# 6) Guardiao pega drop de arvore longe do Espirito e deposita.
	for item in _drops():
		item.queue_free()
	await create_timer(0.2).timeout
	var def_celeiro = construcao.building_definitions.get("deposito")
	if def_celeiro and not inv.tem_celeiro():
		var celeiro = construcao.criar_no_construcao(def_celeiro, Vector2(2158, 1884))
		cena.add_child(celeiro)
		await create_timer(0.3).timeout
	for c in cena.get_children():
		if c.get("building_id") == "serraria":
			c.queue_free()
	player.global_position = Vector2(1920, 1920)
	inv.dropar_no_chao("wood", 2, Vector2(1709, 2136), null, "espirito")
	var celeiro_antes = inv.consultar_celeiro("wood")
	var viu_carregando = false
	tempo = 0.0
	while tempo < 25.0:
		if guardiao._carregando_id == "wood":
			viu_carregando = true
		if inv.consultar_celeiro("wood") >= celeiro_antes + 2:
			break
		await create_timer(0.1).timeout
		tempo += 0.1
	_ok(viu_carregando, "Drops - Guardiao pegou drop de arvore e carregou visivel")
	_ok(inv.consultar_celeiro("wood") >= celeiro_antes + 2, "Drops - Guardiao depositou drop no Celeiro")

	# 7) Luma traz drop pertinho aos pes do Espirito (auto desligada).
	if inv.auto_coleta():
		inv.alternar_auto_coleta()
	for item in _drops():
		item.queue_free()
	await create_timer(0.2).timeout
	player.global_position = Vector2(1920, 1920)
	inv.dropar_no_chao("stone", 1, Vector2(2032, 1920), null, "espirito")
	fada.global_position = player.global_position + Vector2(40, -40)
	fada.set_process(true)
	var drop_trazido = await _esperar_drop("stone", "luma_entregue", 8.0)
	_ok(drop_trazido != null and drop_trazido.global_position.distance_to(player.global_position) < 120.0,
		"Drops - Luma pegou drop perto e trouxe aos pes do Espirito")
	fada.set_process(false)
	if not inv.auto_coleta():
		inv.alternar_auto_coleta()

	# 8) Todas as fontes nascem drop: pesca, evento, craft, ferramenta,
	# recompensa e retirar do Celeiro.
	for item in _drops():
		item.queue_free()
	await create_timer(0.2).timeout
	player._pescar()
	player._timer_pesca = 2.9
	var drop_pesca = await _esperar_drop("comida", "pesca", 3.0)
	_ok(drop_pesca != null, "Drops - pesca derrubou Comida no chao")
	var eventos = cena.get_node_or_null("EventosSystem")
	if eventos:
		eventos.disparar("chuva_essencia")
		await create_timer(0.2).timeout
		_ok(not _drops("essencia").is_empty(), "Drops - chuva de Essencia caiu como orbes pegaveis")
	var consumiveis = cena.get_node_or_null("ConsumiveisSystem")
	var def_lab = construcao.building_definitions.get("laboratorio")
	if def_lab:
		var lab = construcao.criar_no_construcao(def_lab, Vector2(1761, 2172))
		cena.add_child(lab)
		await create_timer(0.3).timeout
	if consumiveis and consumiveis.definicoes.has("pocao_vida"):
		var def_pocao = consumiveis.definicoes["pocao_vida"]
		for res_id in def_pocao.custo.keys():
			inv.adicionar(res_id, int(def_pocao.custo[res_id]) + 2)
		var pocao_antes = inv.consultar("pocao_vida")
		var craftou = consumiveis.craftar("pocao_vida")
		await create_timer(0.2).timeout
		_ok(craftou and not _drops("pocao_vida").is_empty() and inv.consultar("pocao_vida") == pocao_antes,
			"Drops - craft de consumivel caiu no chao, nao direto na mochila")
	var ferramentas = cena.get_node_or_null("FerramentaSystem")
	if ferramentas and ferramentas.definicoes.has("machadinha") and not ferramentas.tem("machadinha"):
		for res_id in ferramentas.definicoes["machadinha"].custo.keys():
			inv.adicionar(res_id, int(ferramentas.definicoes["machadinha"].custo[res_id]) + 2)
		var comprou = ferramentas.comprar("machadinha")
		await create_timer(0.2).timeout
		_ok(comprou and not _drops("machadinha").is_empty() and not ferramentas.tem("machadinha"),
			"Drops - ferramenta comprada caiu no chao, so vale ao pegar")
	inv.dropar_recompensa("cristal", 1, "objetivo")
	await create_timer(0.2).timeout
	_ok(not _drops("cristal").is_empty(), "Drops - recompensa fisica caiu no chao")
	if inv.consultar_celeiro("wood") > 0:
		inv.retirar_do_celeiro("wood", 1)
		await create_timer(0.2).timeout
		var achou_celeiro = false
		for item in _drops("wood"):
			if str(item.origem) == "celeiro":
				achou_celeiro = true
		_ok(achou_celeiro, "Drops - retirar do Celeiro caiu no chao aos pes")

	if _falhas == 0:
		print("=== TODOS OS TESTES DE DROPS PASSARAM ===")
		quit(0)
	else:
		print("=== FALHAS: ", _falhas, " ===")
		quit(1)
