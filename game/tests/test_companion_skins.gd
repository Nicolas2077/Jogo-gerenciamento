extends SceneTree

## Companion: slot da Luma no menu Equipamento, skins desbloqueadas
## por missoes dificeis, equipar troca o visual/efeito e save guarda.

func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var falhas = 0
	var hud = cena.get_node("HUD")
	var inv = cena.get_node("InventarioSystem")
	var fada = cena.get_node("Fada")
	var save = cena.get_node("SaveSystem")

	if fada.SKINS.size() >= 6 and fada.skin_equipada == "folha" and fada.skin_desbloqueada("folha") and not fada.skin_desbloqueada("cristal"):
		print("PASS: catalogo de skins, comeca de Vestido de Folha, cristal bloqueada")
	else:
		print("FAIL: estado inicial das skins ", fada.skin_equipada)
		falhas += 1

	if not fada.equipar_skin("cristal"):
		print("PASS: skin bloqueada nao equipa")
	else:
		print("FAIL: equipou skin bloqueada")
		falhas += 1

	# Missao dificil: derrotar 10 sombras desbloqueia Ferrugem
	inv.adicionar("sombras_derrotadas", 10)
	var novas = fada.verificar_skins()
	if novas >= 1 and fada.skin_desbloqueada("ferrugem"):
		print("PASS: missao dificil (10 sombras) desbloqueou Armadurinha de Ferrugem")
	else:
		print("FAIL: ferrugem nao desbloqueou, novas=", novas)
		falhas += 1

	# Chefe do Cristal desbloqueia Manto de Cristal; equipar vale na hora
	inv.adicionar("chefe_derrotado", 1)
	fada.verificar_skins()
	if fada.skin_desbloqueada("cristal") and fada.equipar_skin("cristal") and fada.skin_equipada == "cristal" and float(fada.skin_def("cristal")["raio_bonus"]) > 0.0:
		print("PASS: chefe derrotado desbloqueou e Luma vestiu Manto de Cristal com bonus de raio")
	else:
		print("FAIL: cristal nao desbloqueou/equipou")
		falhas += 1

	# Slot do companion no menu Equipamento com grade e ? nas bloqueadas
	hud.abrir_menu("equipamento")
	await create_timer(0.3).timeout
	var conteudo = hud.get_node("MenuPanel/MenuConteudo")
	var slot = conteudo.get_node_or_null("SlotCompanionLuma")
	var btn_cristal = conteudo.get_node_or_null("SkinLuma_cristal")
	var btn_coracao = conteudo.get_node_or_null("SkinLuma_coracao")
	if slot and btn_cristal and not btn_cristal.disabled and btn_coracao and btn_coracao.disabled and "Sombra do Coracao" in btn_coracao.tooltip_text:
		print("PASS: slot companion + grade de skins, bloqueada com ? e dica da missao")
	else:
		print("FAIL: slot/grade do companion incompleto")
		falhas += 1

	# Clicar numa skin desbloqueada troca a roupa
	var btn_ferrugem = conteudo.get_node_or_null("SkinLuma_ferrugem")
	if btn_ferrugem:
		btn_ferrugem.pressed.emit()
	await create_timer(0.2).timeout
	if fada.skin_equipada == "ferrugem":
		print("PASS: clicar na grade vestiu a Luma de Ferrugem")
	else:
		print("FAIL: clique nao trocou skin, atual=", fada.skin_equipada)
		falhas += 1

	# Save guarda desbloqueadas e equipada, reabrir nao duplica
	save.salvar()
	var estado = fada.salvar_estado()
	fada.skin_equipada = "folha"
	fada.carregar_estado(estado)
	if fada.skin_equipada == "ferrugem" and inv.consultar("skin_luma_cristal") == 1 and inv.consultar("skin_luma_equipada") == 2:
		print("PASS: save guarda skins desbloqueadas e equipada sem duplicar")
	else:
		print("FAIL: save das skins ", fada.skin_equipada, " ", inv.consultar("skin_luma_equipada"))
		falhas += 1

	# Chefe final desbloqueia a skin lendaria
	inv.adicionar("chefe_final_derrotado", 1)
	fada.verificar_skins()
	if fada.skin_desbloqueada("coracao") and fada.equipar_skin("coracao"):
		print("PASS: Sombra do Coracao desbloqueou Vestido do Coracao")
	else:
		print("FAIL: skin do coracao nao desbloqueou")
		falhas += 1

	# Slot da Luma + mochila cheia: tipo novo nao entra, existente empilha
	inv.limpar()
	for tipo in ["wood", "stone", "comida", "ferro", "tabua"]:
		inv.adicionar(tipo, 3)
	fada.definir_slot_item("cristal")
	if inv.tipos_na_mochila().size() == 5 and not fada.pode_coletar_tipo("cristal") and not fada.pode_coletar_tipo("fibra") and fada.pode_coletar_tipo("wood"):
		print("PASS: mochila cheia de 5 tipos: Luma ignora tipo novo (ate o slot dela) e coleta o que ja tem")
	else:
		print("FAIL: regra mochila cheia ", inv.tipos_na_mochila(), " cristal=", fada.pode_coletar_tipo("cristal"))
		falhas += 1
	# Com vaga, ela foca no slot dela
	inv.remover("tabua", 3)
	if fada.pode_coletar_tipo("cristal") and not fada.pode_coletar_tipo("fibra") and fada.pode_coletar_tipo("stone"):
		print("PASS: com vaga, Luma coleta o item do slot dela e o que ja esta na mochila")
	else:
		print("FAIL: regra slot com vaga")
		falhas += 1
	# Slot configurado salva e volta
	var estado_slot = fada.salvar_estado()
	fada.slot_item = ""
	fada.carregar_estado(estado_slot)
	if fada.slot_item == "cristal" and inv.consultar("luma_slot_indice") > 0:
		print("PASS: slot da Luma configuravel e salvo")
	else:
		print("FAIL: slot nao salvou ", fada.slot_item)
		falhas += 1
	# Skins nao ocupam slot da mochila
	if not inv.eh_item_mochila("skin_luma_cristal") and inv.tipos_na_mochila().size() == 4:
		print("PASS: skin desbloqueada nao rouba slot da mochila")
	else:
		print("FAIL: skin ocupando mochila ", inv.tipos_na_mochila())
		falhas += 1

	# Baloes nao poluem nem bloqueiam clique
	var prompt = hud.get_node_or_null("PromptInteragir")
	var player = cena.get_node("Player")
	var arvore = null
	for r in cena.get_tree().get_nodes_in_group("recursos"):
		if str(r.resource_id) == "wood" and r.quantidade_restante > 0:
			arvore = r
			break
	var drops_antes = cena.get_tree().get_nodes_in_group("itens_chao").size()
	if arvore:
		player.global_position = arvore.global_position + Vector2(60, 30)
		player.handle_click(arvore.global_position)
	await create_timer(2.5).timeout
	var drops_depois = cena.get_tree().get_nodes_in_group("itens_chao").size()
	if prompt and prompt.mouse_filter == Control.MOUSE_FILTER_IGNORE and drops_depois > drops_antes:
		print("PASS: balao/prompt com mouse_filter ignore, clique atravessa e coleta a arvore atras")
	else:
		print("FAIL: prompt bloqueando ou clique nao coletou ", drops_antes, "->", drops_depois)
		falhas += 1
	# Nome de drop so no mais proximo: dois drops perto, um rotulo
	inv.dropar_no_chao("stone", 1, player.global_position + Vector2(40, 0), null, "teste")
	inv.dropar_no_chao("ferro", 1, player.global_position + Vector2(90, 0), null, "teste")
	await create_timer(0.6).timeout
	var rotulos = 0
	for item in cena.get_tree().get_nodes_in_group("itens_chao"):
		if item._perto_do_jogador:
			rotulos += 1
	if rotulos <= 1:
		print("PASS: nome de drop so no mais proximo (rotulos=", rotulos, ")")
	else:
		print("FAIL: rotulos de drop sobrepostos=", rotulos)
		falhas += 1

	if falhas == 0:
		print("TODOS OS TESTES DE COMPANION SKINS PASSARAM")
	quit(falhas)
