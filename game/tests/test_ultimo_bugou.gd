extends SceneTree

## Regressao da foto "esse ultimo bugo": HUD antiga da cena nunca
## aparece, ponte restaurada de save antigo cai na agua (nao vira
## retangulo marrom na grama) e nome de item nunca sai cru.

func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var falhas = 0
	var hud = cena.get_node("HUD")

	var velhos_visiveis: Array = []
	for nome_velho in ["WoodText", "WoodLabel", "StoneText", "ComidaText", "FerroText",
			"TabuaText", "EssenciaText", "CristalLabel", "PeriodoLabel", "VidaLabel",
			"FolegoLabel", "Background", "BuildPanel", "GuardioesLabel"]:
		var velho = hud.get_node_or_null(nome_velho)
		if velho and velho.visible:
			velhos_visiveis.append(nome_velho)
	if velhos_visiveis.is_empty():
		print("PASS: HUD antiga invisivel (barra de texto e fileiras de botoes)")
	else:
		print("FAIL: HUD antiga visivel: ", velhos_visiveis)
		falhas += 1

	if hud.get_node_or_null("ColunaIcones") and hud.get_node_or_null("XpBarra"):
		print("PASS: HUD limpa montada (coluna de icones + barra de XP)")
	else:
		print("FAIL: HUD limpa nao montou")
		falhas += 1

	# Ponte "restaurada" em posicao de grama de save antigo: encaixa na agua.
	var construcao = cena.get_node("ConstrucaoSystem")
	var def_ponte = construcao.building_definitions["ponte"]
	var no_ponte = construcao.criar_no_construcao(def_ponte, Vector2(1920, 1920))
	cena.add_child(no_ponte)
	var ilha_script = load("res://scripts/systems/ilha_sistema.gd")
	if no_ponte.global_position.distance_to(ilha_script.centro_ponte("ponte")) < 1.0:
		print("PASS: ponte encaixada no meio da agua, sem retangulo na grama")
	else:
		print("FAIL: ponte fora do lugar: ", no_ponte.global_position)
		falhas += 1

	var item = load("res://scripts/core/item_chao.gd").new()
	item.item_id = "erva_medicinal"
	if item.nome_item() == "Erva Medicinal" and hud._nome_item("erva_medicinal") == "Erva Medicinal":
		print("PASS: nome formatado Erva Medicinal no drop e na HUD")
	else:
		print("FAIL: nome cru: ", item.nome_item(), " / ", hud._nome_item("erva_medicinal"))
		falhas += 1
	item.item_id = "item_que_nao_existe"
	if item.nome_item() == "Item Que Nao Existe":
		print("PASS: id desconhecido tambem nao sai cru")
	else:
		print("FAIL: fallback de nome: ", item.nome_item())
		falhas += 1
	item.free()

	if falhas == 0:
		print("TODOS OS TESTES DO ULTIMO BUGOU PASSARAM")
	quit(falhas)
