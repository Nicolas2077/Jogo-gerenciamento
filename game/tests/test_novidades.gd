extends SceneTree

## Pacote de novidades: ilha do Amanhecer, estacoes, chefe em
## fases, cadeia avancada, skins/emblemas/reliquias e sons —
## tudo pelo caminho real da cena principal.
const IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")

var falhas := 0

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		print("FAIL: ", nome)
		falhas += 1

func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.2).timeout
	var inv = cena.get_node("InventarioSystem")
	var construcao = cena.get_node("ConstrucaoSystem")
	var hud = cena.get_node("HUD")
	var player = cena.get_node("Player")
	var clima = cena.get_node("ClimaSystem")
	var dia_noite = cena.get_node("DiaNoiteSystem")
	var inimigos = cena.get_node("InimigosSystem")
	var sons = cena.get_node_or_null("SonsSystem")
	var fada = cena.get_node("Fada")

	# 1) Ilha do Amanhecer no nordeste, recurso e inimigo proprios
	ok(IlhaScript.lado(Vector2(2560, 812)) == 6 and IlhaScript.nome_ilha(6) == "Bosque do Amanhecer",
		"ilha do Amanhecer no lugar nordeste do anel")
	var tem_orvalho = false
	for c in cena.get_children():
		if str(c.get("resource_id")) == "orvalho_dourado" and IlhaScript.lado(c.global_position) == 6:
			tem_orvalho = true
	ok(tem_orvalho, "Orvalho Dourado nasce no Bosque do Amanhecer")
	ok(inimigos.TIPOS_POR_ILHA[6] == "coruja_amanhecer", "inimigo proprio: Coruja do Amanhecer")
	# Desbloqueio em ordem: ponte6 exige ponte5 antes
	inv.adicionar("essencia_concentrada", 20)
	inv.adicionar("cristal", 30)
	inv.adicionar("essencia", 100)
	ok(not construcao.desbloquear_ponte("ponte6"), "Ponte do Amanhecer exige o Coracao antes")
	for ponte in ["ponte", "ponte2", "ponte3", "ponte4", "ponte5"]:
		inv.adicionar("wood", 200); inv.adicionar("stone", 200)
		inv.adicionar("ferro", 100); inv.adicionar("tabua", 100)
		inv.adicionar("obsidiana", 50)
		inv.adicionar("gelo_eterno", 50)
		construcao.desbloquear_ponte(ponte)
	ok(construcao.desbloquear_ponte("ponte6") and hud.ilha_desbloqueada(6),
		"cartao DESBLOQUEAR abre o Amanhecer pagando o custo real")
	ok(hud.nivel_clareira() == 6, "Arvore Ancia nivel 6 com o anel completo")
	ok(not hud.viajar_ilha(6), "sem Anel de Viagem nao ha viagem rapida pro Amanhecer")
	var anel_casa3 = construcao.criar_no_construcao(construcao.building_definitions["portal_viagem"], player.global_position + Vector2(64, 0))
	cena.add_child(anel_casa3)
	var anel_amanhecer = construcao.criar_no_construcao(construcao.building_definitions["portal_viagem"], IlhaScript.centro_ilha(6))
	cena.add_child(anel_amanhecer)
	ok(hud.viajar_ilha(6) and IlhaScript.lado(player.global_position) == 6,
		"Anel de Viagem nas duas pontas chega no Amanhecer")
	await create_timer(0.6).timeout
	var coruja_chefe = null
	for e in get_nodes_in_group("inimigos"):
		if e.has_meta("chefe_amanhecer"):
			coruja_chefe = e
	ok(coruja_chefe != null and coruja_chefe.eh_chefe, "Coruja chefe desperta ao pisar no Amanhecer")

	# Coleta real de Orvalho: drop no chao + contador + som
	var orvalho = null
	for c in cena.get_children():
		if str(c.get("resource_id")) == "orvalho_dourado":
			orvalho = c
			break
	var antes_coletado = inv.consultar("orvalho_coletado")
	var colhido = orvalho.coletar(2)
	ok(colhido == 2 and inv.consultar("orvalho_coletado") == antes_coletado + 2,
		"coletar Orvalho conta pra missao/desafio")
	ok(sons != null and int(sons.toques.get("coleta", 0)) > 0, "som de coleta tocou")

	# 2) Estacoes mudam coleta/Horta/Folego de verdade
	dia_noite.dia = 1
	var primavera = [clima.nome_estacao(), clima.mult_coleta(), clima.mult_horta(), clima.mult_folego()]
	dia_noite.dia = 10
	var inverno = [clima.nome_estacao(), clima.mult_coleta(), clima.mult_horta(), clima.mult_folego()]
	ok(primavera[0] == "Primavera" and inverno[0] == "Inverno"
		and float(primavera[1]) > float(inverno[1])
		and float(primavera[2]) > float(inverno[2])
		and float(inverno[3]) > float(primavera[3]),
		"estacoes: primavera coleta/Horta rapidas, inverno Folego aperta")
	dia_noite.dia = 4
	ok(clima.nome_estacao() == "Verão" and clima.mult_folego() < 1.0, "verao: Folego rende mais")
	dia_noite.dia = 1

	# 3) Chefe final em fases
	var chefe = inimigos.spawn_da_ilha(5, IlhaScript.centro_ilha(5))
	chefe.eh_chefe = true
	chefe.vida_maxima = 320
	chefe.vida = 320
	chefe.dano = 18
	chefe.speed = 95.0
	chefe.set_meta("chefe_final", true)
	var velocidade1 = chefe.speed
	chefe.receber_dano(130)  # 190/320 = 59% -> fase 2
	ok(chefe.fase_atual == 2 and chefe.speed > velocidade1, "chefe final fase 2: acelera e chama sombras")
	var dano2 = chefe.dano
	chefe.receber_dano(100)  # 90/320 = 28% -> fase 3
	ok(chefe.fase_atual == 3 and chefe.dano > dano2 and chefe.definicao.cospe,
		"chefe final fase 3: cospe e bate mais forte")
	ok(int(sons.toques.get("chefe", 0)) > 0, "som de chefe tocou na virada de fase")

	# 4) Cadeia avancada: Fundicao -> Oficina Celeste, Destilaria
	inv.adicionar("ferro", 10)
	var def_fund = construcao.building_definitions["fundicao_viva"]
	var fundicao = construcao.criar_no_construcao(def_fund, IlhaScript.CENTRO + Vector2(-300, 300))
	cena.add_child(fundicao)
	await create_timer(0.3).timeout
	var gerou = fundicao.produzir_ciclo()
	ok(gerou == "lingote_coracao" and inv.consultar("producao_fundicao_viva") >= 1,
		"Fundicao Viva: Ferro vira Lingote do Coracao (drop)")
	inv.adicionar("lingote_coracao", 2)
	var def_ofi = construcao.building_definitions["oficina_celeste"]
	var oficina = construcao.criar_no_construcao(def_ofi, IlhaScript.CENTRO + Vector2(-300, 420))
	cena.add_child(oficina)
	await create_timer(0.3).timeout
	ok(oficina.produzir_ciclo() == "peca_robo", "Oficina Celeste: Lingote vira Coracoes de Madeira")
	inv.adicionar("orvalho_dourado", 4)
	var def_dest = construcao.building_definitions["destilaria_amanhecer"]
	var destilaria = construcao.criar_no_construcao(def_dest, IlhaScript.CENTRO + Vector2(300, 300))
	cena.add_child(destilaria)
	await create_timer(0.3).timeout
	ok(destilaria.produzir_ciclo() == "essencia_concentrada",
		"Destilaria: Orvalho vira Essencia Concentrada")
	for id_novo in ["estufa_amanhecer", "torre_amanhecer", "altar_amanhecer"]:
		ok(construcao.building_definitions.has(id_novo), "construcao de fim de jogo existe: " + id_novo)
	ok(int(sons.toques.get("producao", 0)) > 0, "som de producao pronta tocou")

	# 5) Skins, emblemas e reliquias novos por missao dificil
	ok(fada.SKINS.size() == 10, "10 skins da Luma (3 novas)")
	fada.verificar_skins()
	ok(fada.skin_desbloqueada("amanhecer"), "skin do Amanhecer desbloqueia abrindo a ilha")
	ok(fada.equipar_skin("amanhecer") and fada.skin_equipada == "amanhecer",
		"equipar skin nova troca a roupa da Luma")
	inv.adicionar("chefe_amanhecer_derrotado", 1)
	inv.adicionar("orvalho_coletado", 20)
	inv.adicionar("producao_destilaria_amanhecer", 5)
	inv.adicionar("producao_fundicao_viva", 5)
	hud.verificar_colecao()
	var prog = hud.progresso_menu()
	ok(int(prog["emblemas_total"]) == 9 and int(prog["reliquias_total"]) == 9,
		"9 emblemas e 9 reliquias (3+3 novos)")
	ok(inv.consultar("emblema_amanhecer") > 0 and inv.consultar("emblema_coruja") > 0
		and inv.consultar("reliquia_orvalho_primordial") > 0
		and inv.consultar("reliquia_anel_ancestral") > 0,
		"emblemas/reliquias novos descobertos pela missao cumprida")

	# 6) Sons gerados no jogo
	ok(sons != null and sons._streams.size() >= 7, "7 sons sintetizados no proprio jogo")
	var sons_ok = true
	for tipo_som in ["construir", "pegar", "drop"]:
		var tocou = false
		for tentativa in 6:
			await create_timer(0.15).timeout
			if sons.tocar(tipo_som):
				tocou = true
				break
		sons_ok = sons_ok and tocou
	ok(sons_ok, "sons de construir/pegar/drop tocam")
	ok(sons._ambiente != null and sons._ambiente.stream != null, "ambiente da floresta em loop")

	if falhas == 0:
		print("TODOS OS TESTES DE NOVIDADES PASSARAM")
	else:
		print("FALHAS: ", falhas)
	quit(1 if falhas > 0 else 0)
