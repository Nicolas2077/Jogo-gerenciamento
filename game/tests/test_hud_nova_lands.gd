extends SceneTree

## HUD estilo Nova Lands: balao de quests, painel lateral por categoria
## e nivel da Arvore Ancia, NPC fora de recurso, Clareira sem inimigos.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var falhas = 0
	var hud = cena.get_node("HUD")
	# Balao de quests proprio, sem letra solta sobre o mundo
	var balao = cena.get_node_or_null("HUD/BalaoQuests")
	if not balao or balao.visible:
		print("FAIL: balao de quests devia comecar fechado (tela limpa)")
		falhas += 1
	else:
		var objetivo = cena.get_node_or_null("HUD/BalaoQuests/VBoxContainer/ObjetivoLabel")
		if not objetivo:
			# procura em qualquer profundidade dentro do balao
			objetivo = balao.find_child("ObjetivoLabel", true, false)
		if not objetivo or objetivo.text == "":
			print("FAIL: objetivo fora do balao ou vazio")
			falhas += 1
		else:
			print("PASS: quest guardada no balao fechado: ", objetivo.text)
	# Painel lateral: categorias, nivel bloqueia, cinza sem recurso, claro com
	var painel = cena.get_node("HUD/BuildPanel")
	if painel.visible:
		print("FAIL: painel comeca aberto")
		falhas += 1
	hud._alternar_painel_lateral()
	await create_timer(0.3).timeout
	var casa = cena.get_node("HUD/BuildPanel/BuildButtons/CasaButton")
	var serraria = cena.get_node("HUD/BuildPanel/BuildButtons/SerrariaButton")
	if not painel.visible or not casa.visible:
		print("FAIL: painel lateral nao abriu na Moradia")
		falhas += 1
	else:
		print("PASS: painel lateral abre na Moradia, nivel ", hud.nivel_clareira())
	if casa.modulate.r > 0.5 or not casa.text.contains("Bloqueado Nv 2"):
		print("FAIL: Ninho devia estar bloqueado Nv 2 no inicio: ", casa.text, " ", casa.modulate)
		falhas += 1
	else:
		print("PASS: Ninho bloqueado no inicio (Guardiao ainda nao existe): ", casa.tooltip_text)
	var inv = cena.get_node("InventarioSystem")
	inv.adicionar("wood", 50)
	inv.adicionar("stone", 50)
	hud._atualizar_estado_botoes()
	if casa.modulate == Color.WHITE:
		print("FAIL: Ninho clareou so com recurso, sem nivel: ", casa.modulate)
		falhas += 1
	else:
		print("PASS: recurso nao libera Ninho sem nivel da Arvore")
	# Serraria e nivel 2: bloqueada no nivel 1 mesmo com recurso
	hud._mostrar_categoria("producao")
	await create_timer(0.2).timeout
	if not serraria.visible or serraria.modulate.r > 0.5:
		print("FAIL: Serraria nao esta bloqueada por nivel: ", serraria.modulate)
		falhas += 1
	else:
		print("PASS: bloqueada por nivel mostra escura: ", serraria.tooltip_text)
	serraria.emit_signal("pressed")
	await create_timer(0.2).timeout
	var info = cena.get_node("HUD/InfoPanel")
	var posicionar = cena.get_node("HUD/InfoPanel/PosicionarButton")
	if not info.visible or not posicionar.disabled:
		print("FAIL: info da bloqueada nao trava o Posicionar")
		falhas += 1
	else:
		print("PASS: clicavel p/ descricao, Posicionar travado por nivel")
	# NPC nenhum dentro de recurso
	var perto = 0
	for npc in cena.get_children():
		if npc.get("npc_id") != null:
			for c in cena.get_children():
				if c.get("resource_id") != null and npc.global_position.distance_to(c.global_position) < 80.0:
					perto += 1
					print("FAIL: NPC ", npc.name, " dentro de recurso ", c.name)
	if perto > 0:
		falhas += 1
	else:
		print("PASS: nenhum NPC dentro de pedra/arvore")
	# Clareira sem inimigos: tempo simulado + invasao + spawn direto
	var inimigos = cena.get_node("InimigosSystem")
	var player = cena.get_node("Player")
	player.global_position = Vector2(1920, 1920)
	for i in 5:
		inimigos.surgir()
	cena.get_node("EventosSystem").disparar("invasao_noturna")
	var direto = inimigos.spawn_inimigo(Vector2(1957, 1920))
	await create_timer(0.5).timeout
	var na_vila = 0
	for e in get_nodes_in_group("inimigos"):
		if e.global_position.x < 1280.0:
			na_vila += 1
	if direto != null or na_vila > 0:
		print("FAIL: inimigo surgiu na Clareira: ", na_vila)
		falhas += 1
	else:
		print("PASS: Clareira sem inimigos (surgir, invasao e spawn direto barrados)")
	# Ilha do Ferro continua com inimigo e drop
	var ferro_antes = inv.consultar("ferro") + inv.consultar("essencia")
	var inimigo = inimigos.spawn_da_ilha(1, Vector2(3200, 1860))
	if not inimigo:
		print("FAIL: inimigo nao surgiu no Bosque do Ferro")
		falhas += 1
	else:
		# Perto do drop e com slot livre na mochila de 5, como jogador.
		player.global_position = Vector2(3175, 1866)
		while not inv.pode_pegar("ferro") and not inv.pode_pegar("essencia"):
			var liberou = false
			for tipo in inv.tipos_na_mochila():
				if tipo not in ["ferro", "essencia"]:
					inv.jogar_fora(tipo, inv.consultar(tipo), player.global_position)
					liberou = true
					break
			if not liberou:
				break
		inimigo.receber_dano(9999)
		await create_timer(0.4).timeout
		var drop_no_chao = get_nodes_in_group("itens_chao").size() > 0
		await create_timer(2.0).timeout
		if not drop_no_chao or inv.consultar("ferro") + inv.consultar("essencia") <= ferro_antes:
			print("FAIL: inimigo do Ferro nao dropou item")
			falhas += 1
		else:
			print("PASS: Bosque do Ferro tem inimigo e dropa item")
	if falhas == 0:
		print("=== TODOS OS TESTES HUD NOVA LANDS PASSARAM ===")
		quit(0)
	else:
		print("=== FALHAS: ", falhas, " ===")
		quit(1)
