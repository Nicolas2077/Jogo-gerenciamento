extends SceneTree

## Interacao por proximidade: baloezinho junto ao alvo, queimar so
## na Fogueira com item, segurar E move, barrinha de progresso.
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
	# Sem botao de queimar na HUD
	if hud.find_child("QueimarComidaButton", true, false) != null:
		print("FAIL: botao de queimar ainda existe na HUD")
		falhas += 1
	else:
		print("PASS: sem botao de queimar na HUD")
	inv.adicionar("wood", 40)
	inv.adicionar("stone", 30)
	inv.adicionar("resina", 3)
	var fogueira = _construir("fogueira", Vector2(1920, 2057))
	if not fogueira:
		print("FAIL: Fogueira nao construiu")
		quit(1)
		return
	# Longe: sem opcoes; perto sem comida: opcao cinza e nao queima
	player.global_position = Vector2(160, 140)
	await create_timer(0.3).timeout
	if not hud.opcoes_contextuais().is_empty() and hud._ctx_alvo == fogueira:
		print("FAIL: opcao da Fogueira apareceu de longe")
		falhas += 1
	else:
		print("PASS: longe da Fogueira, sem balaozinho dela")
	player.global_position = fogueira.global_position + Vector2(0, -80)
	await create_timer(0.3).timeout
	var opcoes = hud.opcoes_contextuais()
	if opcoes.is_empty() or opcoes[0]["acao"] != "queimar" or opcoes[0]["habilitado"]:
		print("FAIL: sem comida a opcao deveria estar cinza: ", opcoes)
		falhas += 1
	else:
		print("PASS: perto sem Comida, opcao cinza: ", opcoes[0]["texto"])
	var ess_antes = inv.consultar("essencia")
	hud.executar_contextual(false)
	if inv.consultar("essencia") != ess_antes:
		print("FAIL: queimou sem Comida")
		falhas += 1
	else:
		print("PASS: sem item nao queima")
	# Com comida: prompt visivel junto ao alvo e queima na Fogueira
	inv.adicionar("comida", 3)
	player.folego = 20.0
	await create_timer(0.3).timeout
	var prompt = hud.get_node_or_null("PromptInteragir")
	opcoes = hud.opcoes_contextuais()
	if not prompt or not prompt.visible or opcoes.is_empty() or not opcoes[0]["habilitado"] or not str(opcoes[0]["texto"]).contains("Queimar 1 Comida"):
		print("FAIL: balaozinho de queimar nao apareceu perto: ", opcoes)
		falhas += 1
	else:
		print("PASS: balaozinho junto a Fogueira: ", opcoes[0]["texto"], " + ", opcoes[1]["texto"])
	hud.executar_contextual(false)
	var prog_queima = fogueira.progresso_item()
	for item in get_nodes_in_group("itens_chao"):
		if str(item.item_id) == "essencia":
			player.global_position = item.global_position + Vector2(40, 0)
	await create_timer(1.6).timeout  # orbe cai no chao e a auto-coleta pega
	if inv.consultar("essencia") <= ess_antes or inv.consultar("comida") != 2 or player.folego <= 20.0:
		print("FAIL: queimar na Fogueira nao virou Essencia/Folego")
		falhas += 1
	else:
		print("PASS: queimou na Fogueira: Essencia ", inv.consultar("essencia"), " Folego ", int(player.folego))
	# Barrinha de progresso: Fogueira queimando e Serraria serrando
	var prog = prog_queima
	if prog.is_empty() or prog["item"] != "essencia":
		print("FAIL: Fogueira sem progresso de Essencia: ", prog)
		falhas += 1
	else:
		print("PASS: barrinha da Fogueira: Essencia ", int(float(prog["fracao"]) * 100), "%")
	var serraria = _construir("serraria", Vector2(1722, 2057))
	if serraria:
		serraria._timer = serraria._def.producao_intervalo * 0.5
		prog = serraria.progresso_item()
		await create_timer(0.3).timeout
		var barra_visivel = false
		for caixa in hud._barras_pool:
			if caixa.visible:
				barra_visivel = true
		if prog.is_empty() or float(prog["fracao"]) < 0.4 or not barra_visivel:
			print("FAIL: barrinha da Serraria nao avancou/apareceu: ", prog)
			falhas += 1
		else:
			print("PASS: barrinha da Serraria serrando ", prog["item"], " em ", int(float(prog["fracao"]) * 100), "% e visivel na HUD")
	# Segurar E move a construcao sem custo
	player.global_position = fogueira.global_position + Vector2(0, -80)
	await create_timer(0.2).timeout
	if not hud.executar_contextual(true) or not _construcao.esta_movendo():
		print("FAIL: segurar E nao pegou a Fogueira para mover")
		falhas += 1
	else:
		print("PASS: segure [E] pegou a Fogueira para mover")
		_construcao.cancelar_modo_construcao()
	# NPC perto mostra falar
	var ancia = _cena.get_node_or_null("Anciao")
	if ancia:
		player.global_position = ancia.global_position + Vector2(-60, 0)
		await create_timer(0.3).timeout
		opcoes = hud.opcoes_contextuais()
		if opcoes.is_empty() or opcoes[0]["acao"] != "falar":
			print("FAIL: perto da Ancia nao mostrou falar: ", opcoes)
			falhas += 1
		else:
			print("PASS: perto da Ancia: ", opcoes[0]["texto"])
	# Mochila: slots por tipo, cheia recusa novo e aceita empilhar
	var slots = inv.slots_mochila()
	for tipo in ["ferro", "cristal", "mel", "fibra", "argila", "vidro", "carvao", "ouro"]:
		if inv.tipos_na_mochila().size() < slots:
			inv.adicionar(tipo, 1)
	if inv.tipos_na_mochila().size() != slots:
		print("FAIL: mochila nao encheu: ", inv.tipos_na_mochila().size(), "/", slots)
		falhas += 1
	if inv.pegar("perola", 1) or inv.consultar("perola") != 0:
		print("FAIL: mochila cheia aceitou item novo")
		falhas += 1
	else:
		print("PASS: mochila cheia recusou item novo (Perola)")
	var madeira_antes = inv.consultar("wood")
	if not inv.pegar("wood", 5) or inv.consultar("wood") != madeira_antes + 5:
		print("FAIL: item que ja esta nao empilhou")
		falhas += 1
	else:
		print("PASS: Madeira empilhou na mochila cheia")
	# Drop sem slot fica no chao; auto-coleta liga/desliga com C (acao)
	var chao_antes = get_nodes_in_group("itens_chao").size()
	inv.pegar_ou_chao("perola", 2, player.global_position + Vector2(30, 30))
	await create_timer(0.4).timeout
	if get_nodes_in_group("itens_chao").size() <= chao_antes:
		print("FAIL: item recusado nao ficou no chao")
		falhas += 1
	else:
		print("PASS: item sem slot ficou no chao esperando")
	if not inv.auto_coleta() or inv.alternar_auto_coleta() or inv.auto_coleta() or not inv.alternar_auto_coleta():
		print("FAIL: auto-coleta nao ligou/desligou")
		falhas += 1
	else:
		print("PASS: AUTO COLETA [C] desliga e liga")
	await create_timer(0.3).timeout
	var rotulo_auto = hud.get_node_or_null("AutoColetaLabel")
	if not rotulo_auto or not rotulo_auto.text.contains("AUTO COLETA") or not rotulo_auto.text.contains("Mochila"):
		print("FAIL: rotulo auto-coleta/mochila nao aparece: ", rotulo_auto.text if rotulo_auto else "sem rotulo")
		falhas += 1
	else:
		print("PASS: barra mostra ", rotulo_auto.text)
	# Celeiro e armazenamento da vila: NAO amplia a mochila (slots so
	# por upgrade de mochila). Libera slot jogando fora um tipo e pega.
	var def_dep = _construcao.building_definitions["deposito"]
	var celeiro = _construcao.criar_no_construcao(def_dep, Vector2(896.0, 512.0))
	_cena.add_child(celeiro)
	var slots_com_celeiro = inv.slots_mochila()
	while not inv.pode_pegar("perola"):
		var liberou = false
		for tipo in inv.tipos_na_mochila():
			if tipo != "wood":
				inv.jogar_fora(str(tipo), inv.consultar(str(tipo)), player.global_position)
				liberou = true
				break
		if not liberou:
			break
	if slots_com_celeiro != slots or not inv.pegar("perola", 1):
		print("FAIL: Celeiro ampliou a mochila ou Perola nao entrou: ", slots_com_celeiro)
		falhas += 1
	else:
		print("PASS: Celeiro nao amplia mochila (", slots, " slots); liberando espaco, Perola entrou")
	# Save guarda a mochila sem duplicar
	var tipos_antes = inv.tipos_na_mochila().size()
	var perola_antes = inv.consultar("perola")
	var save = _cena.get_node("SaveSystem")
	save.salvar()
	save.carregar()
	await create_timer(0.4).timeout
	if inv.tipos_na_mochila().size() != tipos_antes or inv.consultar("perola") < perola_antes:
		print("FAIL: save duplicou/perdeu mochila: tipos ", tipos_antes, "->", inv.tipos_na_mochila().size())
		falhas += 1
	else:
		print("PASS: save guardou a mochila sem duplicar (", tipos_antes, " tipos)")
	# Celeiro com slots: guardar, retirar, cheio recusa novo e empilha
	var perola_mochila = inv.consultar("perola")
	if not inv.guardar_no_celeiro("perola", perola_mochila) or inv.consultar_celeiro("perola") != perola_mochila or inv.consultar("perola") != 0:
		print("FAIL: guardar Perola no Celeiro")
		falhas += 1
	else:
		print("PASS: guardou Perola no Celeiro (saiu da mochila)")
	var retirou = inv.retirar_do_celeiro("perola", perola_mochila)
	for item in get_nodes_in_group("itens_chao"):
		if str(item.item_id) == "perola":
			player.global_position = item.global_position + Vector2(40, 0)
	await create_timer(1.6).timeout  # cai no chao aos pes e a auto-coleta pega
	if not retirou or inv.consultar("perola") < perola_mochila:
		print("FAIL: retirar Perola do Celeiro")
		falhas += 1
	else:
		print("PASS: retirou Perola de volta para a mochila")
	for tipo in inv.tipos_na_mochila():
		if inv.tipos_no_celeiro().size() < inv.slots_celeiro():
			inv.guardar_no_celeiro(str(tipo), 1)
	# Enche o Celeiro com tipos novos ate o limite de slots dele.
	for tipo_novo in ["ambar", "argila", "carvao", "fibra", "mel", "osso", "resina", "sal"]:
		if inv.tipos_no_celeiro().size() >= inv.slots_celeiro():
			break
		inv.adicionar(tipo_novo, 2)
		inv.guardar_no_celeiro(tipo_novo, 1)
	inv.adicionar("ouro", 2)
	if inv.tipos_no_celeiro().size() != inv.slots_celeiro():
		print("FAIL: Celeiro nao encheu: ", inv.tipos_no_celeiro().size(), "/", inv.slots_celeiro())
		falhas += 1
	elif inv.guardar_no_celeiro("ouro", 1) or inv.consultar("ouro") != 2:
		print("FAIL: Celeiro cheio aceitou tipo novo")
		falhas += 1
	else:
		print("PASS: Celeiro cheio recusou tipo novo (Ambar ficou na mochila)")
	var tipo_guardado = str(inv.tipos_no_celeiro()[0])
	var antes_celeiro = inv.consultar_celeiro(tipo_guardado)
	inv.adicionar(tipo_guardado, 3)
	if not inv.guardar_no_celeiro(tipo_guardado, 3) or inv.consultar_celeiro(tipo_guardado) != antes_celeiro + 3:
		print("FAIL: tipo ja guardado nao empilhou no Celeiro")
		falhas += 1
	else:
		print("PASS: ", tipo_guardado, " empilhou no Celeiro cheio")
	if inv.entregar_guardiao("sal", 1) != 0:
		print("FAIL: Guardiao entregou tipo novo com Celeiro cheio")
		falhas += 1
	else:
		print("PASS: Guardiao segura entrega de tipo novo com Celeiro cheio")
	if inv.entregar_guardiao(tipo_guardado, 2) != 2:
		print("FAIL: Guardiao nao entregou tipo ja guardado")
		falhas += 1
	else:
		print("PASS: Guardiao entregou empilhando no Celeiro")
	hud._abrir_painel_celeiro()
	await create_timer(0.3).timeout
	var painel_celeiro = hud.get_node_or_null("CeleiroPanel")
	if not painel_celeiro or not painel_celeiro.visible:
		print("FAIL: painel do Celeiro nao abriu")
		falhas += 1
	else:
		print("PASS: painel do Celeiro aberto com slots ", inv.tipos_no_celeiro().size(), "/", inv.slots_celeiro())
	# Save guarda conteudo do Celeiro sem duplicar
	var celeiro_antes = inv.consultar_celeiro(tipo_guardado)
	save.salvar()
	save.carregar()
	await create_timer(0.4).timeout
	if inv.consultar_celeiro(tipo_guardado) != celeiro_antes:
		print("FAIL: save duplicou/perdeu Celeiro: ", celeiro_antes, " -> ", inv.consultar_celeiro(tipo_guardado))
		falhas += 1
	else:
		print("PASS: save guardou o Celeiro sem duplicar")
	# Guardiao carrega item visivel e deposita no slot do Celeiro
	var worker = preload("res://scripts/core/worker.gd").new()
	worker.name = "GuardiaoCarregando"
	worker.global_position = Vector2(1957, 1974)
	_cena.add_child(worker)
	await create_timer(0.3).timeout
	worker._carregando_id = tipo_guardado
	worker._carregando_qtd = 2
	worker._state = 3  # GOING_TO_BASE
	await create_timer(0.3).timeout
	var item_visual = worker.get_node_or_null("ItemCarregado")
	if not item_visual or not item_visual.visible or item_visual.item_id != tipo_guardado:
		print("FAIL: Guardiao nao mostra item carregado sobre a cabeca")
		falhas += 1
	else:
		print("PASS: Guardiao carregando ", tipo_guardado, " visivel sobre a cabeca")
	var celeiro_antes_dep = inv.consultar_celeiro(tipo_guardado)
	worker._state = 4  # DELIVERING
	worker._timer_entrega = 0.0
	await create_timer(0.5).timeout
	if inv.consultar_celeiro(tipo_guardado) != celeiro_antes_dep + 2 or worker.item_carregado_id() != "":
		print("FAIL: Guardiao nao depositou no slot do Celeiro")
		falhas += 1
	else:
		print("PASS: Guardiao depositou no slot do Celeiro e soltou o item")
	worker.queue_free()
	if falhas > 0:
		print("FALHAS: ", falhas)
		quit(1)
	else:
		print("=== TODOS OS TESTES DE INTERACAO POR PROXIMIDADE PASSARAM ===")
		quit(0)
