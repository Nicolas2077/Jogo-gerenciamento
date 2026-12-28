extends SceneTree

## Anel de Viagem: sem equipamento no chao nao ha viagem rapida.
## Com um Anel em cada ilha, pisar nele e viajar funciona; mapa
## so mostra destino onde ha Anel construido.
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

	# Definicao do equipamento: custo e progressao reais
	var def = construcao.building_definitions.get("portal_viagem")
	ok(def != null and def.nome == "Anel de Viagem" and int(def.custo.get("tabua", 0)) == 10
		and int(def.custo.get("cristal", 0)) == 4 and int(def.custo.get("essencia", 0)) == 15
		and def.categoria == "especial" and def.nivel_clareira == 3,
		"Anel de Viagem no catalogo: 10 Tabua + 4 Cristal + 15 Essencia, Especial nivel 3")

	# Desbloqueia o Ferro pela ponte (caminho real)
	inv.adicionar("wood", 40)
	inv.adicionar("stone", 40)
	ok(hud.desbloquear_ilha(1) and hud.ilha_desbloqueada(1), "Bosque do Ferro desbloqueado pela ponte")

	# Sem Anel nenhum: nao viaja
	var pos_antes = player.global_position
	ok(not hud.viajar_ilha(1) and player.global_position == pos_antes,
		"sem Anel de Viagem nao ha viagem rapida")

	# So um Anel (na Clareira): ainda nao viaja, destino sem Anel
	var anel_casa = construcao.criar_no_construcao(def, player.global_position + Vector2(64, 0))
	cena.add_child(anel_casa)
	ok(hud.portal_na_ilha(0) == anel_casa and hud.portal_na_ilha(1) == null,
		"mapa sabe onde ha Anel: Clareira sim, Ferro nao")
	ok(not hud.viajar_ilha(1), "um Anel so nao viaja: falta o equipamento no destino")

	# Mapa: destino sem Anel nao mostra botao Viajar
	hud._atualizar_painel_ilhas()
	ok(hud.find_child("ViajarIlha1", true, false) == null,
		"mapa nao mostra Viajar pra ilha sem Anel")

	# Segundo Anel no Ferro: agora viaja pisando no de casa
	var anel_ferro = construcao.criar_no_construcao(def, IlhaScript.centro_ilha(1))
	cena.add_child(anel_ferro)
	hud._atualizar_painel_ilhas()
	ok(hud.find_child("ViajarIlha1", true, false) != null,
		"mapa mostra Viajar pelo Anel onde ha equipamento")
	ok(hud.viajar_ilha(1) and IlhaScript.lado(player.global_position) == 1,
		"dois Aneis: viajou e chegou no Bosque do Ferro")

	# Longe do Anel de destino, nao volta de graca
	player.global_position = IlhaScript.centro_ilha(1) + Vector2(420, 0)
	ok(not hud.viajar_ilha(0), "longe do Anel nao viaja: tem que pisar no equipamento")
	player.global_position = anel_ferro.global_position
	ok(hud.viajar_ilha(0) and IlhaScript.lado(player.global_position) == 0,
		"pisando no Anel do Ferro, voltou pra Clareira")

	# Um Anel por ilha: validar posicao recusa o segundo na mesma ilha
	ok(not construcao._validar_posicao(IlhaScript.CENTRO + Vector2(-256, 128), def),
		"segundo Anel na mesma ilha e recusado")

	# Prompt contextual no Anel oferece viajar
	player.global_position = anel_casa.global_position + Vector2(40, 0)
	await create_timer(0.3).timeout
	var opcoes = hud.opcoes_contextuais()
	ok(not opcoes.is_empty() and str(opcoes[0]["acao"]) == "viajar_portal" and opcoes[0]["habilitado"],
		"perto do Anel o prompt [E] oferece viajar pelo Anel")

	if falhas == 0:
		print("TODOS OS TESTES DO PORTAL PASSARAM")
		quit(0)
	else:
		print("FALHAS: ", falhas)
		quit(1)
