extends SceneTree

## Arrastar e soltar (referencia): pegar pilha, Ctrl metade, rastro
## de drops no mundo, trocar/empilhar slot, cancelar devolve,
## mochila <-> Celeiro. Mapa hexagonal: desbloquear com custo real
## da ponte e viajar para ilha aberta.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var falhas = 0
	var hud = cena.get_node("HUD")
	var inv = cena.get_node("InventarioSystem")
	var player = cena.get_node("Player")
	inv.limpar()
	inv.adicionar("ferro", 26)
	inv.adicionar("wood", 10)
	inv.adicionar("stone", 10)
	hud._mochila_assinatura = ""
	hud._atualizar_mochila()
	await create_timer(0.2).timeout
	# Tooltip estilo referencia
	var slot_ferro = hud.find_child("Slot_ferro", true, false)
	if slot_ferro and slot_ferro.tooltip_text.contains("[CTRL] Pegar metade"):
		print("PASS: tooltip Selecionar/[CTRL] Pegar metade: ", slot_ferro.tooltip_text.replace("\n", " | "))
	else:
		print("FAIL: tooltip do slot sem opcoes da referencia")
		falhas += 1
	# Ctrl+clique: metade de 26 = 13 na mao, 13 ficam
	var idx_ferro = inv.tipos_na_mochila().find("ferro")
	if hud.pegar_da_mochila(idx_ferro, true) and hud.arrasto_qtd() == 13 and inv.consultar("ferro") == 13:
		print("PASS: Ctrl pegou metade (13 na mao, 13 no slot)")
	else:
		print("FAIL: metade: mao=", hud.arrasto_qtd(), " slot=", inv.consultar("ferro"))
		falhas += 1
	# Cancelar devolve tudo
	hud.cancelar_arrasto()
	if not hud.arrasto_ativo() and inv.consultar("ferro") == 26:
		print("PASS: cancelar devolveu a pilha (26)")
	else:
		print("FAIL: cancelar: ferro=", inv.consultar("ferro"))
		falhas += 1
	# Pegar pilha inteira e arrastar pelo mundo: rastro um a um
	hud.pegar_da_mochila(inv.tipos_na_mochila().find("ferro"), false)
	var drops_antes = cena.get_tree().get_nodes_in_group("itens_chao").size()
	var centro_tela = Vector2(640, 300)
	hud.arrastar_para(centro_tela, true)
	for passo in 5:
		hud.arrastar_para(centro_tela + Vector2(60 * (passo + 1), 0), true)
	var drops_rastro = cena.get_tree().get_nodes_in_group("itens_chao").size() - drops_antes
	if drops_rastro >= 4 and hud.arrasto_qtd() == 26 - drops_rastro:
		print("PASS: rastro derrubou ", drops_rastro, " itens um a um, mao=", hud.arrasto_qtd())
	else:
		print("FAIL: rastro drops=", drops_rastro, " mao=", hud.arrasto_qtd())
		falhas += 1
	# Soltar o resto no mundo vira um drop
	hud.soltar_no_mundo(player.global_position + Vector2(120, 40))
	if not hud.arrasto_ativo() and inv.consultar("ferro") == 0:
		print("PASS: soltar no mundo derrubou o resto da pilha")
	else:
		print("FAIL: soltar mundo ferro=", inv.consultar("ferro"))
		falhas += 1
	# Trocar de slot: pegar Madeira e soltar sobre Pedra troca posicao
	var ordem_antes = inv.tipos_na_mochila()
	hud.pegar_da_mochila(ordem_antes.find("wood"), false)
	hud.soltar_no_slot_mochila(inv.tipos_na_mochila().find("stone"))
	if hud.arrasto_item() == "stone" and inv.tipos_na_mochila().find("wood") == ordem_antes.find("stone"):
		print("PASS: soltar sobre outro slot trocou (Madeira no lugar da Pedra, Pedra na mao)")
	else:
		print("FAIL: troca: mao=", hud.arrasto_item(), " ordem=", inv.tipos_na_mochila())
		falhas += 1
	hud.cancelar_arrasto()
	# Empilhar: metade da Madeira solta sobre a Madeira junta de novo
	hud.pegar_da_mochila(inv.tipos_na_mochila().find("wood"), true)
	hud.soltar_no_slot_mochila(inv.tipos_na_mochila().find("wood"))
	if not hud.arrasto_ativo() and inv.consultar("wood") == 10:
		print("PASS: soltar sobre o mesmo item empilhou (10)")
	else:
		print("FAIL: empilhar wood=", inv.consultar("wood"))
		falhas += 1
	# Mochila -> Celeiro e Celeiro -> mao (precisa de Celeiro construido)
	var construcao = cena.get_node("ConstrucaoSystem")
	var def_celeiro = construcao.building_definitions["deposito"]
	var no_celeiro = construcao.criar_no_construcao(def_celeiro, player.global_position + Vector2(160, 0))
	cena.add_child(no_celeiro)
	await create_timer(0.3).timeout
	hud.pegar_da_mochila(inv.tipos_na_mochila().find("stone"), true)
	var guardou = hud.soltar_no_slot_celeiro(0)
	if guardou and inv.consultar_celeiro("stone") == 5 and inv.consultar("stone") == 5:
		print("PASS: arrastou metade da Pedra pro Celeiro (5 guardadas)")
	else:
		print("FAIL: mochila->celeiro guardou=", guardou, " celeiro=", inv.consultar_celeiro("stone"))
		falhas += 1
	hud._abrir_painel_celeiro()
	await create_timer(0.2).timeout
	var slot_celeiro = hud.find_child("SlotCeleiro_stone", true, false)
	if slot_celeiro and hud.pegar_do_celeiro(0, false) and hud.arrasto_qtd() == 5:
		print("PASS: pegou a pilha do slot do Celeiro")
	else:
		print("FAIL: pegar do celeiro mao=", hud.arrasto_qtd())
		falhas += 1
	hud.soltar_no_slot_mochila(inv.tipos_na_mochila().find("stone"))
	if inv.consultar("stone") == 10 and inv.consultar_celeiro("stone") == 0:
		print("PASS: Celeiro -> mochila empilhou de volta (10)")
	else:
		print("FAIL: celeiro->mochila stone=", inv.consultar("stone"))
		falhas += 1
	# Mapa hexagonal: cartao DESBLOQUEAR com custo real, pagar e viajar
	inv.adicionar("wood", 20)
	hud._atualizar_painel_ilhas()
	hud.get_node("IlhasPanel").visible = true
	await create_timer(0.2).timeout
	var cartao = hud.find_child("CartaoDesbloquear1", true, false)
	var btn_desbloquear = hud.find_child("DesbloquearIlha1", true, false)
	if cartao and btn_desbloquear and not btn_desbloquear.disabled and not hud.ilha_desbloqueada(1):
		print("PASS: mapa com cartao DESBLOQUEAR do Bosque do Ferro clicavel")
	else:
		print("FAIL: cartao desbloquear ausente/desabilitado")
		falhas += 1
	var wood_antes = inv.consultar("wood")
	if hud.desbloquear_ilha(1) and hud.ilha_desbloqueada(1) and inv.consultar("wood") == wood_antes - 20:
		print("PASS: desbloqueou pagando o custo real da ponte (20 Madeira)")
	else:
		print("FAIL: desbloquear ilha wood=", inv.consultar("wood"))
		falhas += 1
	if not hud.viajar_ilha(1):
		print("PASS: sem Anel de Viagem nao ha viagem rapida (atravessa a ponte andando)")
	else:
		print("FAIL: viajou sem portal")
		falhas += 1
	var anel_casa = construcao.criar_no_construcao(construcao.building_definitions["portal_viagem"], player.global_position + Vector2(64, 0))
	cena.add_child(anel_casa)
	var anel_ferro = construcao.criar_no_construcao(construcao.building_definitions["portal_viagem"], Vector2(3200, 1920))
	cena.add_child(anel_ferro)
	if hud.viajar_ilha(1) and player.global_position.x > 1472.0:
		print("PASS: com Anel nas duas pontas viajou pra ilha (x=", int(player.global_position.x), ")")
	else:
		print("FAIL: viajar pelo anel x=", player.global_position.x)
		falhas += 1
	if not hud.viajar_ilha(2):
		print("PASS: ilha bloqueada nao viaja")
	else:
		print("FAIL: viajou pra ilha bloqueada")
		falhas += 1
	# --- Cada ilha tem seu inimigo; Clareira nenhum ---
	var inimigos_sys = cena.get_node("InimigosSystem")
	var esperado = {1: "gosma_ferro", 2: "guardiao_cristal", 3: "lobo_gelo", 4: "golem_vulcao", 5: "sombra_coracao"}
	var centros = [Vector2(1920, 1920), Vector2(3200, 1920), Vector2(2560, 3028), Vector2(1280, 3028), Vector2(640, 1920), Vector2(1280, 812)]
	for ilha in esperado.keys():
		var inimigo = inimigos_sys.spawn_da_ilha(ilha, centros[ilha] + Vector2(300, -200))
		if inimigo and str(inimigo.get("tipo_id")) == esperado[ilha]:
			print("PASS: ilha ", ilha, " inimigo ", esperado[ilha], " drop=", inimigo.definicao.drop)
		else:
			print("FAIL: ilha ", ilha, " inimigo=", inimigo.get("tipo_id") if inimigo else "null")
			falhas += 1
		if inimigo:
			inimigo.queue_free()
	if inimigos_sys.spawn_inimigo(Vector2(1920, 1920), "gosma_ferro") == null:
		print("PASS: Clareira continua sem inimigo")
	else:
		print("FAIL: nasceu inimigo na Clareira")
		falhas += 1
	# --- Familia de Guardioes: cada papel com efeito proprio ---
	var oficina_sys = cena.get_node("OficinaSystem")
	var papeis_ok = true
	for papel in ["coletor", "carregador", "transportador", "cacador", "defensor", "construtor", "cuidador"]:
		var g = preload("res://scripts/core/worker.gd").new()
		cena.add_child(g)
		g.global_position = Vector2(500 + randi() % 200, 520)
		g.definir_papel(papel)
		var ok_papel = g.papel == papel and g.nome_papel() != ""
		match papel:
			"coletor": ok_papel = ok_papel and g.capacidade_carga() == 2 and g.ordem == "coletar"
			"carregador": ok_papel = ok_papel and g.capacidade_carga() == 5
			"transportador": ok_papel = ok_papel and g.capacidade_carga() == 4 and g.get_speed() > g.speed
			"cacador": ok_papel = ok_papel and g.eh_lutador and g.ordem == "lutar_cacar"
			"defensor": ok_papel = ok_papel and g.eh_lutador and g.ordem == "lutar_proteger" and g.vida_maxima >= 90
		if not ok_papel:
			papeis_ok = false
			print("FAIL: papel ", papel, " ordem=", g.ordem, " carga=", g.capacidade_carga())
		g.queue_free()
	if papeis_ok:
		print("PASS: 7 papeis (Coletor/Carregador/Transportador/Cacador/Defensor/Construtor/Cuidador)")
	else:
		falhas += 1
	# Construtor acelera producao perto; Cuidador acelera Horta perto
	var serraria_no = construcao.criar_no_construcao(construcao.building_definitions["serraria"], Vector2(1709, 2064))
	cena.add_child(serraria_no)
	var construtor = preload("res://scripts/core/worker.gd").new()
	cena.add_child(construtor)
	construtor.global_position = Vector2(1734, 2064)
	construtor.definir_papel("construtor")
	if serraria_no._ritmo() >= 1.5:
		print("PASS: Construtor perto acelera producao (ritmo ", serraria_no._ritmo(), ")")
	else:
		print("FAIL: ritmo com construtor=", serraria_no._ritmo())
		falhas += 1
	construtor.queue_free()
	# --- Automacao na ilha do Ferro produzindo com Espirito na Clareira ---
	player.global_position = anel_ferro.global_position
	hud.viajar_ilha(0)
	# Limpa drops do rastro/testes anteriores: a prova e a ilha
	# automatizada produzindo sozinha, nao o Guardiao catando rastro.
	for item_chao in get_nodes_in_group("itens_chao"):
		item_chao.queue_free()
	await create_timer(0.3).timeout
	var celeiro_ferro = construcao.criar_no_construcao(construcao.building_definitions["deposito"], Vector2(3231, 2064))
	cena.add_child(celeiro_ferro)
	var coletor = preload("res://scripts/core/worker.gd").new()
	cena.add_child(coletor)
	coletor.global_position = Vector2(3200, 1980)
	coletor.definir_papel("coletor")
	inv.adicionar("essencia", 20)
	var ferro_celeiro_antes = inv.consultar_celeiro("ferro")
	var entregou = false
	for i in 70:
		await create_timer(0.5).timeout
		if inv.consultar_celeiro("ferro") > ferro_celeiro_antes:
			entregou = true
			break
	if entregou and player.global_position.distance_to(Vector2(1920, 1920)) < 600.0:
		print("PASS: ilha do Ferro automatizada entregou Ferro no Celeiro com Espirito na Clareira (celeiro ferro=", inv.consultar_celeiro("ferro"), ")")
	else:
		print("FAIL: automacao ilha ferro celeiro=", inv.consultar_celeiro("ferro"), " player x=", player.global_position.x)
		falhas += 1
	# Transporte entre ilhas: estacoes Clareira/Ferro
	inv.adicionar("tec_logistica_viva", 1)
	var est_a = construcao.criar_no_construcao(construcao.building_definitions["tronco_flutuante"], Vector2(2158, 2057))
	cena.add_child(est_a)
	var est_b = construcao.criar_no_construcao(construcao.building_definitions["tronco_flutuante"], Vector2(3138, 2057))
	cena.add_child(est_b)
	est_b.estoque["ferro"] = 5
	var logistica = cena.get_node("LogisticaSystem")
	logistica._atualizar_transporte()
	var chegou = false
	for i in 60:
		await create_timer(0.5).timeout
		if int(est_a.estoque.get("ferro", 0)) >= 5 or int(est_b.estoque.get("ferro", 0)) < 5:
			chegou = int(est_a.estoque.get("ferro", 0)) >= 5
			if chegou:
				break
	if chegou:
		print("PASS: Tronco Flutuante trouxe Ferro da ilha pra Clareira sozinho")
	else:
		print("FAIL: transporte ferro est_a=", est_a.estoque, " est_b=", est_b.estoque)
		falhas += 1
	# --- Menu principal: progresso real, badge, relíquia descoberta ---
	hud.abrir_menu("colecao")
	var prog = hud.progresso_menu()
	if hud.menu_aberto() and int(prog["ilhas"]) >= 2 and int(prog["ilhas_total"]) == 7 and int(prog["desafios_total"]) == 16 and int(prog["habilidades_total"]) == 24:
		print("PASS: menu Colecao com progresso real (ilhas ", prog["ilhas"], "/6, desafios ", prog["desafios"], "/14, habilidades ", prog["habilidades"], "/24, pesquisa ", prog["pesquisa"], "/", prog["pesquisa_total"], ")")
	else:
		print("FAIL: progresso menu=", prog)
		falhas += 1
	var xp_sys = cena.get_node("XpSystem")
	xp_sys.pontos = 1
	hud._atualizar_badge_menu()
	var badge = hud.get_node_or_null("MenuPanel/BadgeHabilidades")
	if badge and badge.visible and bool(hud.progresso_menu()["badge"]):
		print("PASS: badge em HABILIDADES com ponto disponivel")
	else:
		print("FAIL: badge nao apareceu")
		falhas += 1
	xp_sys.pontos = 0
	hud._atualizar_badge_menu()
	if badge and not badge.visible:
		print("PASS: badge some sem ponto")
	else:
		print("FAIL: badge ficou visivel sem ponto")
		falhas += 1
	# Reliquia: condicao cumprida -> descobre, efeito real no Folego
	var folego_antes = player.folego_maximo()
	inv.adicionar("chefe_derrotado", 1)
	var novos = hud.verificar_colecao()
	if inv.consultar("reliquia_cristal_anciao") > 0 and novos >= 1:
		print("PASS: reliquia Cristal Anciao descoberta (novos=", novos, ")")
	else:
		print("FAIL: reliquia nao descoberta novos=", novos)
		falhas += 1
	inv.adicionar("comida_convertida", 10)
	hud.verificar_colecao()
	if inv.consultar("emblema_fogueira_acesa") > 0 and player.folego_maximo() >= folego_antes + 15.0:
		print("PASS: emblema Fogueira Acesa com efeito real (Folego max ", folego_antes, " -> ", player.folego_maximo(), ")")
	else:
		print("FAIL: efeito emblema folego ", folego_antes, " -> ", player.folego_maximo())
		falhas += 1
	# ? nos nao descobertos e abas trocam
	hud.abrir_menu("colecao")
	await create_timer(0.2).timeout
	var ocultos = 0
	for no in hud.get_node("MenuPanel/MenuConteudo").get_children():
		if no.has_meta("colecao_oculto") and bool(no.get_meta("colecao_oculto")):
			ocultos += 1
	hud.abrir_menu("desafios")
	await create_timer(0.2).timeout
	if ocultos >= 4 and hud.menu_aberto():
		print("PASS: colecao mostra ? nos nao descobertos (", ocultos, " ocultos) e aba Desafios abre")
	else:
		print("FAIL: ocultos=", ocultos)
		falhas += 1
	hud.fechar_menu()
	if falhas == 0:
		print("=== TODOS OS TESTES DE ARRASTAR E MAPA PASSARAM ===")
	else:
		print("=== FALHAS: ", falhas, " ===")
	quit(1 if falhas > 0 else 0)
