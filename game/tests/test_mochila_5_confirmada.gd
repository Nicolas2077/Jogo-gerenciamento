extends SceneTree

## Regressao: "ainda tem 10 inventario". Save antigo (era 10 slots)
## com tipos ocupados acima da capacidade nova nao perde item;
## Novo jogo comeca com exatamente 5; upgrade soma a partir de 5.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.6).timeout
	var falhas = 0
	var inv = cena.get_node("InventarioSystem")
	var hud = cena.get_node("HUD")
	var save = cena.get_node("SaveSystem")

	# Save antigo simulado: 8 tipos ocupados, nenhum upgrade real.
	for tipo in ["wood", "stone", "comida", "fibra", "resina", "perola", "ambar", "argila"]:
		inv.adicionar(tipo, 3)
	save.salvar()
	inv.limpar()
	save.carregar()
	await create_timer(0.5).timeout
	var detalhe = inv.detalhe_slots_mochila()
	print("SAVE ANTIGO: ", detalhe)
	if inv.tipos_na_mochila().size() != 8 or inv.consultar("perola") != 3:
		print("FAIL: save antigo perdeu item")
		falhas += 1
	elif inv.slots_mochila() != 5 or inv.slots_mochila_exibidos() != 8:
		print("FAIL: capacidade nao recalculou p/ 5 exibindo 8 ocupados")
		falhas += 1
	elif inv.pode_pegar("ouro"):
		print("FAIL: acima da capacidade aceitou tipo novo")
		falhas += 1
	else:
		print("PASS: save antigo preservou 8 tipos, capacidade real 5, tipo novo bloqueado")
	var rotulo = hud.get_node_or_null("AutoColetaLabel")
	print("BARRA SAVE ANTIGO: ", rotulo.text if rotulo else "sem rotulo")
	if not rotulo or not rotulo.text.contains("8/5 tipos") or not rotulo.text.contains("save antigo"):
		print("FAIL: barra nao explica 8/5 do save antigo")
		falhas += 1

	# Novo jogo: exatamente 5, sem upgrade herdado do save.
	save.novo_jogo()
	await create_timer(0.5).timeout
	detalhe = inv.detalhe_slots_mochila()
	print("NOVO JOGO: ", inv.tipos_na_mochila(), " ", detalhe, " barra=", rotulo.text if rotulo else "")
	# Luma pode coletar 1 Madeira nos primeiros instantes; capacidade e 5.
	if inv.slots_mochila() != 5 or inv.tipos_na_mochila().size() > 1:
		print("FAIL: Novo jogo nao comecou com 5 slots vazios")
		falhas += 1
	elif not rotulo or not rotulo.text.contains("/5 tipos (base 5 = 5)"):
		print("FAIL: barra do Novo jogo nao mostra /5 base 5")
		falhas += 1
	else:
		print("PASS: Novo jogo com exatamente 5 slots na barra")

	# Upgrade a partir de 5: Fibra +2 = 7.
	inv.adicionar("fibra", 6)
	inv.adicionar("wood", 4)
	if not inv.comprar_upgrade_mochila("mochila_fibra") or inv.slots_mochila() != 7:
		print("FAIL: upgrade nao somou a partir de 5: ", inv.slots_mochila())
		falhas += 1
	else:
		print("PASS: Mochila de Fibra levou 5 -> 7 slots")

	# Celeiro nao infla a mochila.
	var construcao = cena.get_node("ConstrucaoSystem")
	var def = construcao.building_definitions.get("deposito")
	if def:
		var nodo = construcao.criar_no_construcao(def, Vector2(1833, 1866))
		cena.add_child(nodo)
		await create_timer(0.3).timeout
		if inv.slots_mochila() != 7:
			print("FAIL: Celeiro inflou a mochila: ", inv.slots_mochila())
			falhas += 1
		else:
			print("PASS: Celeiro nao soma slot na mochila")

	if falhas == 0:
		print("=== MOCHILA 5 CONFIRMADA: TODOS PASSARAM ===")
		quit(0)
	else:
		print("FALHAS: ", falhas)
		quit(1)
