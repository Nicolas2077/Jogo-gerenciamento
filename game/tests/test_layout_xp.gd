extends SceneTree

## Layout inspirado na referencia: XP no topo subindo e liberando ponto,
## selo de dia, coluna de icones, itens rapidos, slot de arma, prompt.

func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var falhas = 0
	var hud = cena.get_node("HUD")
	var inv = cena.get_node("InventarioSystem")
	var xp_sys = cena.get_node_or_null("XpSystem")
	if not xp_sys:
		print("FAIL: XpSystem nao existe")
		quit(1)
		return
	# XP sobe coletando e libera ponto ao subir de nivel
	var nivel_antes = xp_sys.nivel
	inv.adicionar("wood", 25)
	await create_timer(0.3).timeout
	if xp_sys.nivel <= nivel_antes or xp_sys.pontos < 1:
		print("FAIL: coletar 25 madeira nao subiu nivel/ponto: nv ", xp_sys.nivel, " pontos ", xp_sys.pontos)
		falhas += 1
	else:
		print("PASS: XP coletando subiu para nivel ", xp_sys.nivel, " com ", xp_sys.pontos, " ponto(s)")
	# Ponto libera no da arvore e e consumido
	inv.adicionar("essencia", 60)
	var hab = cena.get_node("HabilidadesSystem")
	var pontos_antes = xp_sys.pontos
	if not hab.pode_comprar("raiz1") or not hab.comprar("raiz1") or xp_sys.pontos != pontos_antes - 1:
		print("FAIL: ponto nao liberou/consumiu na arvore")
		falhas += 1
	else:
		print("PASS: ponto de nivel liberou e foi consumido na Arvore do Espirito")
	# HUD dentro da tela 1280x720
	for nome in ["XpBarra", "XpLabel", "SeloDia", "VidaBarra", "FolegoBarra", "ColunaIcones", "ItensRapidos", "SlotArma", "BalaoQuests"]:
		var no = hud.get_node_or_null(nome)
		if not no or not no.visible:
			print("FAIL: ", nome, " nao aparece")
			falhas += 1
			continue
		var rect = no.get_global_rect()
		if rect.position.x < 0 or rect.position.y < 0 or rect.position.x + rect.size.x > 1281 or rect.position.y + rect.size.y > 721:
			print("FAIL: ", nome, " fora da tela: ", rect)
			falhas += 1
		else:
			print("PASS: ", nome, " dentro da tela ", rect)
	if hud.get_node("XpLabel").text.contains("XP"):
		print("PASS: barra de XP com numeros: ", hud.get_node("XpLabel").text)
	else:
		print("FAIL: XpLabel sem numeros")
		falhas += 1
	# Itens rapidos mostram quantidade real
	var slot = hud.find_child("Slot_wood", true, false)
	var qtd_ok = false
	if slot:
		for filho in slot.find_children("*", "Label", true, false):
			if filho.text == str(inv.consultar("wood")):
				qtd_ok = true
	if qtd_ok:
		print("PASS: item rapido Madeira mostra ", inv.consultar("wood"))
	else:
		print("FAIL: item rapido Madeira nao mostra quantidade")
		falhas += 1
	# Paineis abrem pelos icones
	for par in [["IconeArvore", "HabilidadesPanel"], ["IconeEquipamentos", "EquipamentosPanel"],
			["IconeSaberes", "SaberesPanel"], ["IconeIlhas", "IlhasPanel"], ["IconeAjuda", "AjudaPanel"]]:
		var icone = hud.find_child(par[0], true, false)
		var painel = hud.find_child(par[1], true, false)
		if not icone or not painel:
			print("FAIL: icone/painel ", par)
			falhas += 1
			continue
		icone.emit_signal("pressed")
		await create_timer(0.2).timeout
		if painel.visible:
			print("PASS: ", par[0], " abre ", par[1])
			painel.visible = false
		else:
			print("FAIL: ", par[0], " nao abriu ", par[1])
			falhas += 1
	# Prompt de interacao perto de NPC
	var player = cena.get_node("Player")
	var ancia = cena.get_node("Anciao")
	player.global_position = ancia.global_position + Vector2(-60, 0)
	await create_timer(0.4).timeout
	var prompt = hud.get_node_or_null("PromptInteragir")
	if prompt and prompt.visible:
		print("PASS: prompt de interacao aparece perto da Arvore Ancia")
	else:
		print("FAIL: prompt nao apareceu perto de NPC")
		falhas += 1
	# Save guarda XP sem duplicar e Novo jogo zera
	var save = cena.get_node("SaveSystem")
	save.salvar()
	var nivel_salvo = xp_sys.nivel
	var pontos_salvos = xp_sys.pontos
	xp_sys.zerar()
	save.carregar()
	await create_timer(0.3).timeout
	if xp_sys.nivel != nivel_salvo or xp_sys.pontos != pontos_salvos:
		print("FAIL: save nao restaurou XP: nv ", xp_sys.nivel, " pontos ", xp_sys.pontos)
		falhas += 1
	else:
		print("PASS: save restaurou nivel/pontos sem duplicar")
	save.novo_jogo()
	await create_timer(0.3).timeout
	if xp_sys.nivel != 1 or xp_sys.xp != 0 or xp_sys.pontos != 0:
		print("FAIL: Novo jogo nao zerou XP")
		falhas += 1
	else:
		print("PASS: Novo jogo zerou XP")
	if falhas == 0:
		print("=== TODOS OS TESTES DE LAYOUT/XP PASSARAM ===")
		quit(0)
	else:
		print("FALHAS: ", falhas)
		quit(1)
