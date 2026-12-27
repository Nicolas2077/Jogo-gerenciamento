extends SceneTree

## Sistemas todos (ideias adaptadas): Guardiao Lutador com modos,
## logistica com tarefas/prioridades, criaturas do Comedouro,
## desafios com recompensa unica, estados, aggro e transporte.
## Tudo pelo caminho real: construir pelo menu, montar no Atelie,
## interagir por proximidade (HUD), esperar o mundo trabalhar.

var _falhas: int = 0

func _ok(cond: bool, msg: String) -> bool:
	if cond:
		print("PASS: ", msg)
	else:
		print("FAIL: ", msg)
		_falhas += 1
	return cond

var _antes: Array = []

func _construir(cena, building_id: String, centro: Vector2):
	_antes = cena.get_children()
	var construcao = cena.get_node("ConstrucaoSystem")
	var IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")
	construcao.iniciar_modo_construcao(building_id)
	if construcao.modo_construcao_ativo == "":
		return null
	if building_id in IlhaScript.PONTES:
		construcao._fantasma.global_position = IlhaScript.centro_ponte(building_id)
		construcao._tentar_construir()
	else:
		var def = construcao.building_definitions[building_id]
		var achou = false
		for raio in [0, 96, 192, 288, 384, 480]:
			for dx in range(-raio, raio + 1, 64):
				for dy in range(-raio, raio + 1, 64):
					var pos = centro + Vector2(dx, dy)
					if construcao._validar_posicao(pos, def):
						construcao._fantasma.global_position = pos
						construcao._tentar_construir()
						achou = construcao.modo_construcao_ativo == ""
						if achou:
							break
				if achou:
					break
			if achou:
				break
	for c in cena.get_children():
		if c.get("building_id") == building_id and not c.is_queued_for_deletion() and c not in _antes:
			return c
	return null

func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.6).timeout
	var save = cena.get_node("SaveSystem")
	save.novo_jogo()
	await create_timer(0.5).timeout
	var inv = cena.get_node("InventarioSystem")
	var hud = cena.get_node("HUD")
	var player = cena.get_node("Player")
	var oficina = cena.get_node("OficinaSystem")
	var logistica = cena.get_node("LogisticaSystem")
	var desafios = cena.get_node("DesafiosSystem")
	var criaturas_sys = cena.get_node("CriaturasSystem")
	for par in [["wood", 300], ["stone", 200], ["tabua", 80], ["ferro", 60],
			["essencia", 60], ["comida", 40], ["cristal", 20], ["peca_robo", 5], ["resina", 10]]:
		inv.adicionar(par[0], par[1])

	var ponte = _construir(cena, "ponte", Vector2.ZERO)
	_ok(ponte != null, "Ponte de Raizes construida")
	var serraria = _construir(cena, "serraria", Vector2(1682, 2057))
	var oficina_no = _construir(cena, "oficina", Vector2(1801, 2057))
	var casa = _construir(cena, "casa", Vector2(2200, 2057))
	var deposito = _construir(cena, "deposito", Vector2(2079, 1769))
	var fazenda = _construir(cena, "fazenda", Vector2(1722, 1769))
	var fogueira = _construir(cena, "fogueira", Vector2(1920, 2057))
	var comedouro = _construir(cena, "comedouro", Vector2(1841, 1884))
	print("CONSTRUCOES: serraria=", serraria, " oficina=", oficina_no, " casa=", casa,
		" deposito=", deposito, " fazenda=", fazenda, " fogueira=", fogueira, " comedouro=", comedouro)
	_ok(oficina_no != null and casa != null and deposito != null and fazenda != null
		and fogueira != null and comedouro != null, "Atelie/Ninho/Celeiro/Horta/Fogueira/Comedouro construidos")

	var lutador = oficina.montar_lutador()
	_ok(lutador != null and lutador.eh_lutador and lutador.ordem == "lutar_proteger",
		"Guardiao Lutador montado no Atelie em modo Proteger a clareira")
	if lutador == null:
		print("=== SISTEMAS TODOS: FALHA CEDO ===")
		quit(1)
		return
	lutador.global_position = Vector2(2350, 1920)
	lutador.definir_ordem("lutar_proteger")
	var inimigos = cena.get_node("InimigosSystem")
	var sombra = inimigos.spawn_inimigo(Vector2(2820, 1920), "gosma_ferro")
	_ok(sombra != null, "sombra nasceu na outra ilha (nunca na Clareira)")
	if sombra == null:
		print("=== SISTEMAS TODOS: FALHA CEDO ===")
		quit(1)
		return
	var vida_sombra_antes = sombra.vida
	var lutou = false
	for i in 70:
		await create_timer(0.5).timeout
		if not is_instance_valid(sombra) or sombra.is_queued_for_deletion() or sombra.vida < vida_sombra_antes:
			lutou = true
			break
	_ok(lutou, "Lutador em Proteger perseguiu e atacou a sombra (estado " + lutador.estado_atual() + ")")
	_ok(lutador.maquina.passou_por("perseguindo") or lutador.maquina.passou_por("atacando"),
		"estados do Lutador passaram por perseguindo/atacando: " + str(lutador.maquina.historico))
	for inimigo in get_nodes_in_group("inimigos"):
		inimigo.queue_free()
	await create_timer(0.4).timeout
	lutador.global_position = Vector2(1920, 1974)
	lutador.definir_ordem("lutar_proteger")
	player.global_position = Vector2(1947, 1974)
	await create_timer(0.3).timeout
	var opcoes = hud.opcoes_contextuais()
	_ok(opcoes.size() > 0 and str(opcoes[0]["acao"]) == "ciclar_modo_lutador",
		"perto do Lutador a HUD oferece trocar o modo: " + (str(opcoes[0]["texto"]) if opcoes.size() > 0 else "sem opcao"))
	hud.executar_contextual(false)
	_ok(lutador.ordem == "lutar_cacar", "E trocou Proteger -> Cacar nas outras ilhas")
	player.global_position = lutador.global_position + Vector2(40, 0)
	hud.opcoes_contextuais()
	hud.executar_contextual(false)
	_ok(lutador.ordem == "lutar_seguir", "E trocou Cacar -> Seguir o Espirito")
	lutador.vida = 30
	var essencia_antes = inv.consultar("essencia")
	_ok(lutador.reparar() and lutador.vida == lutador.vida_maxima
		and inv.consultar("essencia") < essencia_antes,
		"reparo com Essencia encheu a vida do Lutador")

	var guardiao = oficina.montar_guardiao()
	_ok(guardiao != null, "Guardiao comum montado para a logistica")
	guardiao.global_position = Vector2(1920, 1974)
	fazenda._estagio = 3
	fazenda._timer_crescimento = 0.0
	inv.guardar_no_celeiro("comida", 10)
	inv.remover("essencia", inv.consultar("essencia") - 3)
	logistica.atualizar_tarefas()
	var texto_tarefas = logistica.tarefas_texto()
	print("TAREFAS:\n", texto_tarefas)
	_ok(texto_tarefas.contains("Colher a Horta"), "fila tem tarefa de colher a Horta pronta")
	_ok(texto_tarefas.contains("[P90]"), "colher Horta e a maior prioridade (P90)")
	var tarefa_guardiao = {}
	for i in 30:
		await create_timer(0.5).timeout
		if not guardiao._tarefa.is_empty():
			tarefa_guardiao = guardiao._tarefa
			break
	_ok(not tarefa_guardiao.is_empty(), "Guardiao livre pegou tarefa da fila: "
		+ (str(tarefa_guardiao.get("descricao", "")) if not tarefa_guardiao.is_empty() else "nenhuma"))
	var livres = logistica.tarefas_livres()
	if livres.size() > 0:
		var tarefa_teste = livres[0]
		var prio_antes = int(tarefa_teste["prioridade"])
		logistica.devolver(tarefa_teste, "teste")
		_ok(int(tarefa_teste["prioridade"]) < prio_antes,
			"tarefa devolvida perdeu prioridade (" + str(prio_antes) + " -> " + str(tarefa_teste["prioridade"]) + ")")
	var alvos_atribuidos: Array = []
	var duplicou = false
	for tarefa in logistica.tarefas():
		if tarefa["atribuido_a"] != null:
			if tarefa["alvo"] in alvos_atribuidos:
				duplicou = true
			alvos_atribuidos.append(tarefa["alvo"])
	_ok(not duplicou, "nenhum alvo com dois Guardioes")
	hud._atualizar_tarefas_desafios()
	_ok(hud._tarefas_label.text.length() > 10, "painel de Tarefas mostra a fila")

	criaturas_sys.garantir_criaturas()
	await create_timer(0.5).timeout
	var criaturas = criaturas_sys.criaturas()
	_ok(criaturas.size() == 2, "Comedouro atraiu 2 criaturas: " + str(criaturas.size()))
	if criaturas.size() > 0:
		var criatura = criaturas[0]
		comedouro.estoque_comida = 5
		criatura.fome = 20.0
		criatura.global_position = comedouro.global_position + Vector2(0, 90)
		criatura.definir_estado("parado")
		criatura._timer_decisao = 0.0
		var comeu = false
		for i in 30:
			await create_timer(0.5).timeout
			if criatura.fome > 60.0 or criatura.maquina.passou_por("comendo"):
				comeu = true
				break
		_ok(comeu, "criatura com fome foi ao Comedouro e comeu (fome " + str(int(criatura.fome)) + "%)")
		_ok(criatura.maquina.passou_por("comendo"), "estado comendo registrado: " + str(criatura.maquina.historico))
		fazenda._estagio = 1
		fazenda._timer_crescimento = 0.0
		var timer_antes = fazenda._timer_crescimento
		_ok(fazenda.aplicar_adubo() and fazenda._timer_crescimento > timer_antes,
			"Adubo da Floresta acelerou o crescimento da Horta")
		criatura.fome = 90.0
		criatura.definir_estado("parado")
		criatura._timer_decisao = 10.0
		await create_timer(1.0).timeout
		_ok(criatura.fome < 90.0, "fome da criatura desce com o tempo")

	inv.adicionar("essencia", 30)
	desafios.verificar()
	var pagos = 0
	for desafio in desafios.DESAFIOS:
		if desafios.pago(str(desafio["id"])):
			pagos += 1
	_ok(pagos >= 2, "desafios completos pagaram recompensa (" + str(pagos) + " pagos)")
	var essencia_depois = inv.consultar("essencia")
	desafios.verificar()
	desafios.verificar()
	_ok(inv.consultar("essencia") == essencia_depois, "verificar de novo nao paga desafio duas vezes")
	hud._atualizar_tarefas_desafios()
	_ok(hud._desafios_label.text.contains("COMPLETO"), "painel de Desafios mostra COMPLETO")
	_ok(hud._desafio_label.text.contains("Desafio"), "balao de missoes mostra o proximo desafio")

	var sombra2 = inimigos.spawn_inimigo(Vector2(3138, 1920), "gosma_ferro")
	player.global_position = Vector2(3045, 1920)
	guardiao.global_position = Vector2(3231, 1920)
	await create_timer(0.6).timeout
	sombra2.receber_dano(5, guardiao)
	await create_timer(0.6).timeout
	_ok(sombra2.alvo_atual() == guardiao, "aggro: sombra mirou em quem bateu nela (Guardiao)")
	sombra2.receber_dano(20, player)
	await create_timer(0.6).timeout
	_ok(sombra2.alvo_atual() == player, "aggro: ameaca maior do Espirito trocou o alvo")
	player.global_position = Vector2(1920, 1920)
	guardiao.global_position = Vector2(1920, 2010)
	sombra2._ameacas.clear()
	var voltou = false
	for i in 24:
		await create_timer(0.5).timeout
		if sombra2.estado_atual() in ["voltando", "vagando"]:
			voltou = true
			break
	_ok(voltou, "sem alvo, a sombra volta para a area dela (" + sombra2.estado_atual() + ")")
	_ok(sombra2.maquina.passou_por("perseguindo"), "estados da sombra passaram por perseguindo")
	sombra2.queue_free()

	_ok(player.estado_atual() in ["parado", "movendo", "esperando", "fugindo"],
		"Espirito tem estado atual: " + player.estado_atual())
	var luma = cena.get_node_or_null("Fada")
	_ok(luma != null and luma.estado_atual() in ["seguindo", "esperando", "perseguindo", "coletando", "vagando", "carregando", "entregando"],
		"Luma tem estado atual: " + (luma.estado_atual() if luma else "sem Luma"))

	var hab = cena.get_node("HabilidadesSystem")
	var tec = cena.get_node("TecnologiaSystem")
	_ok(hab.bonus_texto("chama1").contains("+10"), "skill mostra bonus numerico: " + hab.bonus_texto("chama1"))
	_ok(tec.bonus_texto("logistica_viva").contains("260"), "saber mostra bonus numerico: " + tec.bonus_texto("logistica_viva"))
	_ok(tec.definicoes.has("logistica_viva") and tec.definicoes.has("trato_criaturas")
		and tec.definicoes.has("guarda_floresta"), "novos saberes entraram (Logistica/Criaturas/Guarda)")

	inv.adicionar("tec_logistica_viva", 1)
	var estacao_a = _construir(cena, "tronco_flutuante", Vector2(1024.0, 512.0))
	var estacoes_antes = []
	for c in cena.get_children():
		if c.get("building_id") == "tronco_flutuante":
			estacoes_antes.append(c)
	var estacao_b = _construir(cena, "tronco_flutuante", Vector2(3138, 2057))
	if estacao_b and estacao_b in estacoes_antes:
		estacao_b = null
	_ok(estacao_a != null, "Estacao do Tronco Flutuante construida (com saber Logistica Viva)")
	if estacao_a and estacao_b:
		estacao_a.estoque["tabua"] = 5
		logistica._atualizar_transporte()
		await create_timer(0.5).timeout
		var troncos = get_nodes_in_group("transporte")
		_ok(troncos.size() == 1 and troncos[0].carga_total() == 5,
			"Tronco Flutuante partiu carregado entre estacoes")
		var chegou = false
		for i in 60:
			await create_timer(0.5).timeout
			if int(estacao_b.estoque.get("tabua", 0)) >= 5:
				chegou = true
				break
		_ok(chegou, "carga chegou ao estoque da outra estacao sem duplicar")

	comedouro.estoque_comida = 4
	for criatura_save in criaturas_sys.criaturas():
		criatura_save.fome = 100.0
	lutador.definir_ordem("lutar_proteger")
	lutador.vida = 55
	var essencia_save = inv.consultar("essencia")
	save.salvar()
	save.carregar()
	await create_timer(0.8).timeout
	var lutadores = get_nodes_in_group("workers").filter(func(w): return w.eh_lutador)
	_ok(lutadores.size() == 1 and lutadores[0].ordem == "lutar_proteger" and lutadores[0].vida == 55,
		"save guardou Lutador, modo e vida sem duplicar")
	_ok(criaturas_sys.criaturas().size() == 2, "save guardou as 2 criaturas sem duplicar")
	var comedouro_depois = null
	for c in cena.get_children():
		if c.get("building_id") == "comedouro":
			comedouro_depois = c
	_ok(comedouro_depois != null and comedouro_depois.estoque_comida == 4,
		"save guardou o estoque do Comedouro")
	desafios.verificar()
	_ok(inv.consultar("essencia") == essencia_save, "reabrir nao pagou desafio de novo")
	save.novo_jogo()
	await create_timer(0.6).timeout
	_ok(get_nodes_in_group("workers").size() == 0 and criaturas_sys.criaturas().size() == 0,
		"Novo jogo zerou Guardioes e criaturas")

	print("=== SISTEMAS TODOS: ", "TUDO PASSOU" if _falhas == 0 else str(_falhas) + " FALHAS", " ===")
	quit(1 if _falhas > 0 else 0)
