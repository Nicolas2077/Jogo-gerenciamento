extends SceneTree

## Ilhas em volta da principal: Clareira no centro, bosques em
## anel, pontes radiais, desbloqueio em ordem, atravessar de
## verdade e rota de automacao entre bosques via Clareira.
const IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")
const MapaVisual = preload("res://scripts/visuals/mapa_ilhas_visual.gd")

func _initialize() -> void:
	var falhas = 0
	# Geometria do anel
	if IlhaScript.centro_ilha(0) == Vector2(1920, 1920) and IlhaScript.lado(IlhaScript.CENTRO) == 0:
		print("PASS: Clareira principal no centro do mundo")
	else:
		print("FAIL: principal fora do centro"); falhas += 1
	var em_volta = true
	for i in range(1, 6):
		var d = IlhaScript.centro_ilha(i).distance_to(IlhaScript.CENTRO)
		if absf(d - 1280.0) > 2.0 or IlhaScript.lado(IlhaScript.centro_ilha(i)) != i:
			em_volta = false
	if em_volta and IlhaScript.lado(IlhaScript.CENTRO_FUTURA) == 6:
		print("PASS: 5 bosques em anel a 1280px da principal + Amanhecer a nordeste")
	else:
		print("FAIL: anel torto"); falhas += 1
	if IlhaScript.lado(IlhaScript.centro_ponte("ponte")) == -1:
		print("PASS: ponte fica sobre a agua entre principal e bosque")
	else:
		print("FAIL: centro da ponte nao esta na agua"); falhas += 1
	# Mapa hexagonal reflete o anel
	var mapa_centro: Vector2 = MapaVisual.ILHAS[0][0]
	var mapa_anel = mapa_centro == Vector2(640, 360)
	for i in range(1, 6):
		if absf(Vector2(MapaVisual.ILHAS[i][0]).distance_to(mapa_centro) - 240.0) > 2.0:
			mapa_anel = false
	if mapa_anel:
		print("PASS: mapa hexagonal com principal no centro e bosques em volta")
	else:
		print("FAIL: mapa nao reflete o anel"); falhas += 1
	# Save antigo em faixa cai na ilha certa
	if IlhaScript.lado(IlhaScript.converter_posicao_antiga(Vector2(640, 360))) == 0 \
			and IlhaScript.lado(IlhaScript.converter_posicao_antiga(Vector2(2000, 360))) == 1 \
			and IlhaScript.lado(IlhaScript.converter_posicao_antiga(Vector2(7136, 360))) == 5:
		print("PASS: posicao de save antigo converte pra ilha certa do anel")
	else:
		print("FAIL: conversao de save antigo"); falhas += 1

	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var player = cena.get_node("Player")
	var inv = cena.get_node("InventarioSystem")
	var construcao = cena.get_node("ConstrucaoSystem")
	var hud = cena.get_node("HUD")
	if IlhaScript.lado(player.global_position) == 0:
		print("PASS: Espirito nasce na Clareira central")
	else:
		print("FAIL: nascimento fora da principal: ", player.global_position); falhas += 1
	# Recursos proprios em cada bosque do anel
	var proprios = {"ferro": 1, "cristal": 2, "gelo_eterno": 3, "obsidiana": 4, "essencia_concentrada": 5}
	var ok_recursos = true
	for res_id in proprios.keys():
		var achou = false
		for c in cena.get_children():
			if str(c.get("resource_id")) == res_id and IlhaScript.lado(c.global_position) == proprios[res_id]:
				achou = true
		if not achou:
			ok_recursos = false
			print("FAIL: recurso ", res_id, " fora do seu bosque")
	if ok_recursos:
		print("PASS: cada bosque do anel tem seu recurso proprio")
	else:
		falhas += 1
	# Desbloqueio em ordem: Cristal antes do Ferro nao pode
	inv.adicionar("wood", 200); inv.adicionar("stone", 200)
	inv.adicionar("ferro", 100); inv.adicionar("tabua", 100)
	if not construcao.desbloquear_ponte("ponte2"):
		print("PASS: desbloqueio em ordem (Cristal exige Ferro antes)")
	else:
		print("FAIL: pulou a ordem de desbloqueio"); falhas += 1
	if construcao.desbloquear_ponte("ponte") and hud.ilha_desbloqueada(1):
		print("PASS: Ponte de Raizes radial desbloqueia o Bosque do Ferro")
	else:
		print("FAIL: nao desbloqueou Ferro"); falhas += 1
	# Rota de automacao Ferro -> Cristal passa pela Clareira
	construcao.desbloquear_ponte("ponte2")
	var rota = IlhaScript.rota_com_pontes(IlhaScript.centro_ilha(1), IlhaScript.centro_ilha(2), IlhaScript.pontes_estado(cena))
	var passa_centro = false
	for ponto in rota:
		if IlhaScript.lado(ponto) == 0:
			passa_centro = true
	if passa_centro and IlhaScript.alcancavel(IlhaScript.centro_ilha(1), IlhaScript.centro_ilha(2), cena):
		print("PASS: rota entre bosques passa pela Clareira central (automacao/transporte)")
	else:
		print("FAIL: rota entre bosques: ", rota); falhas += 1
	# Atravessar de verdade: clicar no Ferro e chegar la pela ponte
	player.global_position = IlhaScript.CENTRO
	player.handle_click(IlhaScript.centro_ilha(1))
	var chegou = false
	for i in 40:
		await create_timer(0.5).timeout
		if IlhaScript.lado(player.global_position) == 1:
			chegou = true
			break
	if chegou:
		print("PASS: Espirito atravessou a ponte radial e chegou no Bosque do Ferro")
	else:
		print("FAIL: nao atravessou, parou em ", player.global_position); falhas += 1
	# Sem Anel nao viaja; com Anel nas duas pontas volta pra principal
	if not hud.viajar_ilha(0):
		print("PASS: sem Anel de Viagem nao ha viagem rapida")
	else:
		print("FAIL: viajou sem portal"); falhas += 1
	var anel_ferro2 = construcao.criar_no_construcao(construcao.building_definitions["portal_viagem"], player.global_position + Vector2(64, 0))
	cena.add_child(anel_ferro2)
	var anel_casa2 = construcao.criar_no_construcao(construcao.building_definitions["portal_viagem"], IlhaScript.CENTRO + Vector2(128, 0))
	cena.add_child(anel_casa2)
	if hud.viajar_ilha(0) and IlhaScript.lado(player.global_position) == 0:
		print("PASS: Anel de Viagem leva de volta pra Clareira central")
	else:
		print("FAIL: viajar pra principal"); falhas += 1
	if falhas == 0:
		print("TODOS OS TESTES DO ANEL PASSARAM")
		quit(0)
	else:
		print("FALHAS: ", falhas)
		quit(1)
