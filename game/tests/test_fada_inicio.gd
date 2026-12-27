extends SceneTree

## Inicio coerente + Luma, a fadinha: comeca com o Espirito, coleta
## pertinho direto para a HUD, Ninho/Celeiro bloqueados no nivel 1 e
## liberando depois da Ponte, capacidade so para renda automatica,
## Guardiao entregando no Celeiro, save da fada.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.5).timeout
	var falhas = 0
	var player = cena.get_node("Player")
	var fada = cena.get_node_or_null("Fada")
	var inv = cena.get_node("InventarioSystem")
	var hud = cena.get_node("HUD")
	var construcao = cena.get_node("ConstrucaoSystem")
	if not fada or not fada.visible:
		print("FAIL: Luma nao existe no inicio")
		falhas += 1
	else:
		print("PASS: Luma existe desde o inicio, nome ", fada.nome_fada)
	# Fada segue o Espirito flutuando perto
	player.global_position = Vector2(1833, 1920)
	await create_timer(1.5).timeout
	if fada.global_position.distance_to(player.global_position) > 160.0:
		print("FAIL: Luma nao seguiu o Espirito: ", fada.global_position)
		falhas += 1
	else:
		print("PASS: Luma flutua ao lado do Espirito")
	# Fada coleta de verdade recurso perto e derruba o drop no chao;
	# a auto-coleta do Espirito pega ao encostar.
	var arvore = null
	for c in cena.get_children():
		if c.get("resource_id") != null and c.resource_id == "wood" and c.quantidade_restante > 0:
			arvore = c
			break
	for item in get_nodes_in_group("itens_chao"):
		item.queue_free()
	await create_timer(0.2).timeout
	player.global_position = arvore.global_position + Vector2(70, 30)
	fada.global_position = player.global_position + Vector2(40, -40)
	var madeira_antes = inv.consultar("wood")
	var total_antes = inv.consultar("wood") + inv.consultar("stone")
	var coletas_antes = fada.coletas
	var viu_drop_luma = false
	for i in range(80):
		await create_timer(0.1).timeout
		for item in get_nodes_in_group("itens_chao"):
			if str(item.origem) == "luma":
				viu_drop_luma = true
				player.global_position = item.global_position + Vector2(40, 0)
		if viu_drop_luma and inv.consultar("wood") + inv.consultar("stone") > total_antes:
			break
	if not viu_drop_luma or fada.coletas <= coletas_antes or inv.consultar("wood") + inv.consultar("stone") <= total_antes:
		print("FAIL: Luma nao derrubou/pegou drop: coletas ", coletas_antes, " -> ", fada.coletas)
		falhas += 1
	else:
		print("PASS: Luma derrubou drop no chao e a auto-coleta pegou")
	# Espirito coleta derrubando drop, sem Celeiro nenhum construido
	var tem_celeiro = false
	for c in cena.get_children():
		if c.get("building_id") == "deposito":
			tem_celeiro = true
	var madeira_antes_espirito = inv.consultar("wood")
	player.ir_para_recurso(arvore)
	var viu_drop_espirito = false
	for i in range(80):
		await create_timer(0.1).timeout
		for item in get_nodes_in_group("itens_chao"):
			if str(item.origem) == "espirito" and str(item.item_id) == "wood":
				viu_drop_espirito = true
		if viu_drop_espirito and inv.consultar("wood") > madeira_antes_espirito:
			break
	if tem_celeiro or not viu_drop_espirito or inv.consultar("wood") <= madeira_antes_espirito:
		print("FAIL: coleta do Espirito nao derrubou drop/pegou sem Celeiro")
		falhas += 1
	else:
		print("PASS: Espirito derruba Madeira no chao e pega, sem entregar no Celeiro")
	# Ninho e Celeiro bloqueados no nivel 1, com explicacao no painel
	hud._alternar_painel_lateral()
	await create_timer(0.3).timeout
	var casa = cena.get_node("HUD/BuildPanel/BuildButtons/CasaButton")
	var deposito = cena.get_node("HUD/BuildPanel/BuildButtons/DepositoButton")
	if not casa.text.contains("Bloqueado Nv 2") or not deposito.text.contains("Bloqueado Nv 2"):
		print("FAIL: Ninho/Celeiro nao bloqueados no inicio: ", casa.text, " | ", deposito.text)
		falhas += 1
	else:
		print("PASS: Ninho e Celeiro bloqueados no inicio (Nv 2)")
	hud._mostrar_info_panel("deposito")
	var efeito = cena.get_node("HUD/InfoPanel/EfeitoLabel").text
	var posicionar = cena.get_node("HUD/InfoPanel/PosicionarButton")
	if not posicionar.disabled or not efeito.contains("capacidade"):
		print("FAIL: painel do Celeiro nao explica/bloqueia: ", efeito)
		falhas += 1
	else:
		print("PASS: painel explica Celeiro = entrega dos Guardioes + capacidade")
	# Capacidade: base 200, automatico respeita, manual nao
	inv.limpar()
	inv.adicionar("wood", 195)
	var entrou = inv.adicionar_automatico("stone", 20)
	if entrou != 5 or inv.capacidade() != 200:
		print("FAIL: capacidade base/automatico: entrou ", entrou, " cap ", inv.capacidade())
		falhas += 1
	else:
		print("PASS: renda automatica respeita capacidade 200")
	inv.adicionar("wood", 50)
	if inv.consultar("wood") != 245:
		print("FAIL: coleta manual foi limitada pela capacidade")
		falhas += 1
	else:
		print("PASS: coleta do Espirito/Luma nao e limitada pelo Celeiro")
	# Ponte construida libera nivel 2: Ninho e Celeiro clareiam
	inv.adicionar("stone", 50)
	construcao.iniciar_modo_construcao("ponte")
	construcao._tentar_construir()
	await create_timer(0.5).timeout
	hud._atualizar_estado_botoes()
	if hud.nivel_clareira() < 2 or casa.text.contains("Bloqueado"):
		print("FAIL: Ninho nao liberou apos a Ponte: nivel ", hud.nivel_clareira(), " ", casa.text)
		falhas += 1
	else:
		print("PASS: apos a Ponte, Ninho e Celeiro liberam (nivel ", hud.nivel_clareira(), ")")
	# Celeiro construido aumenta capacidade e Guardiao entrega nele
	inv.limpar()
	inv.adicionar("wood", 10)
	inv.adicionar("stone", 10)
	construcao.iniciar_modo_construcao("deposito")
	if construcao.modo_construcao_ativo == "":
		print("FAIL: nao entrou em modo construcao do Celeiro")
		falhas += 1
	else:
		var def_dep = construcao.building_definitions["deposito"]
		for raio in [0, 96, 192, 288]:
			var achou = false
			for dx in range(-raio, raio + 1, 64):
				for dy in range(-raio, raio + 1, 64):
					var pos = Vector2(1761, 2057) + Vector2(dx, dy)
					if construcao._validar_posicao(pos, def_dep):
						construcao._fantasma.global_position = pos
						construcao._tentar_construir()
						achou = construcao.modo_construcao_ativo == ""
						break
				if achou:
					break
			if achou:
				break
		await create_timer(0.5).timeout
		if inv.capacidade() != 300:
			print("FAIL: Celeiro nao aumentou capacidade: ", inv.capacidade())
			falhas += 1
		else:
			print("PASS: Celeiro aumenta capacidade para 300")
	# Guardiao entrega no Celeiro (ponto oficial) e inventario sobe
	var guardiao = preload("res://scripts/core/worker.gd").new()
	guardiao.name = "GuardiaoTeste"
	guardiao.set("eh_robo", true)
	guardiao.global_position = Vector2(1709, 1866)
	cena.add_child(guardiao)
	await create_timer(6.0).timeout
	if inv.consultar("wood") + inv.consultar("stone") <= 0:
		print("FAIL: Guardiao nao entregou nada no Celeiro")
		falhas += 1
	else:
		print("PASS: Guardiao coletou e entregou (Celeiro): madeira ", inv.consultar("wood"), " pedra ", inv.consultar("stone"))
	# Save da fada: coletas e falas voltam
	var save = cena.get_node("SaveSystem")
	fada.coletas = 7
	save.salvar()
	fada.coletas = 0
	fada.falas_vistas.clear()
	if not save.carregar() or fada.coletas != 7 or fada.falas_vistas.is_empty():
		print("FAIL: save da Luma nao voltou: coletas ", fada.coletas)
		falhas += 1
	else:
		print("PASS: save guarda coletas e falas da Luma")
	# Objetivos iniciais na ordem coerente
	var objetivo = cena.get_node("ObjetivoSystem")
	objetivo.zerar()
	var obj = objetivo.obter_objetivo_atual()
	if not obj["descricao"].contains("Árvore Anciã"):
		print("FAIL: primeiro objetivo nao e falar com a Ancia: ", obj["descricao"])
		falhas += 1
	else:
		print("PASS: objetivos comecam falando com a Ancia, Luma ao lado")
	if falhas == 0:
		print("=== TODOS OS TESTES FADA/INICIO PASSARAM ===")
		quit(0)
	else:
		print("=== FALHAS: ", falhas, " ===")
		quit(1)
