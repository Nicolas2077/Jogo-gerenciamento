#!/usr/bin/env -S godot --headless --script
@tool
extends SceneTree

## Expansao + NPCs pelo caminho real: recursos novos coletados,
## construcoes novas funcionando, consumivel usado, criatura nova
## perseguindo/dropando, evento disparando, tecnologia nova e os
## 5 NPCs com dialogo (aceitar/entregar missao pela conversa).

var _main
var _inv
var _construcao
var _player
var _hud
var _stage: int = 0
var _timer: float = 0.0
var _falhou: bool = false
var _inimigo = null
var _vida_antes: int = 0

func _initialize():
	print("=== Testes Expansao e NPCs com Fala ===")
	_main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(_main)
	_inv = _main.get_node("InventarioSystem")
	_construcao = _main.get_node("ConstrucaoSystem")
	_player = _main.get_node("Player")
	_hud = _main.get_node("HUD")
	_stage = 1

func _falha(msg: String):
	_falhou = true
	print("FAIL: " + msg)

func _ok(cond: bool, msg: String) -> bool:
	if cond:
		print("PASS: " + msg)
	else:
		_falha(msg)
	return cond

func _construir(building_id: String, centro: Vector2) -> Node2D:
	_construcao.iniciar_modo_construcao(building_id)
	if _construcao.modo_construcao_ativo == "":
		return null
	var def = _construcao.building_definitions[building_id]
	for raio in [0, 96, 192, 288, 384]:
		for dx in range(-raio, raio + 1, 64):
			for dy in range(-raio, raio + 1, 64):
				var pos = centro + Vector2(dx, dy)
				if _construcao._validar_posicao(pos, def):
					_construcao._fantasma.global_position = pos
					_construcao._tentar_construir()
					if _construcao.modo_construcao_ativo == "":
						for c in _main.get_children():
							if (c.get("building_id") != null) and c.building_id == building_id and not c.is_queued_for_deletion():
								return c
						return null
	return null

func _recurso(id_recurso: String):
	for c in _main.get_children():
		if (c.get("resource_id") != null) and c.resource_id == id_recurso and c.quantidade_restante > 0:
			return c
	return null

func _conversar(npc_id: String) -> Array:
	# Fala com o NPC pelo clique, avanca ate o fim, devolve as falas.
	var npc = null
	for n in get_nodes_in_group("npcs"):
		if n.npc_id == npc_id:
			npc = n
			break
	if not npc:
		return []
	_player.global_position = npc.global_position + Vector2(-70, 0)
	_player.handle_click(npc.global_position)
	var dialogo = _main.get_node("DialogoSystem")
	var falas = []
	var guarda = 0
	while dialogo.aberto() and guarda < 30:
		falas.append(dialogo.texto_atual())
		dialogo.avancar()
		guarda += 1
	return falas

func _process(delta: float) -> bool:
	if _falhou:
		quit(1)
		return true
	_timer += delta
	match _stage:
		1:
			if _timer < 0.8:
				return false
			# Contagem das coisas novas nos dados/sistemas
			_inv.adicionar("agua_pura", 2)
			for tipo in _inv.tipos_na_mochila():
				if str(tipo) not in ["cogumelo", "sal", "agua_pura"]:
					_inv.remover(str(tipo), _inv.consultar(str(tipo)))
			var consumiveis = _main.get_node("ConsumiveisSystem")
			var eventos = _main.get_node("EventosSystem")
			var dialogo = _main.get_node("DialogoSystem")
			var tec = _main.get_node("TecnologiaSystem")
			if not _ok(_construcao.building_definitions.size() >= 28, "Expansao - 28 construcoes nos dados"):
				return false
			if not _ok(consumiveis.definicoes.size() == 5 and eventos.definicoes.size() == 5, "Expansao - 5 consumiveis e 5 eventos"):
				return false
			if not _ok(dialogo.definicoes.size() == 5 and get_nodes_in_group("npcs").size() == 5, "NPCs - 5 NPCs com dialogo nos dados"):
				return false
			if not _ok(tec.definicoes.size() == 12, "Expansao - 12 tecnologias/saberes (9 + Logistica Viva, Trato com Criaturas, Guarda da Floresta)"):
				return false
			# Recurso novo coletado pelo clique
			var cogumelo = _recurso("cogumelo")
			if not _ok(cogumelo != null, "Expansao - Cogumelo da Clareira no mapa"):
				return false
			_player.global_position = cogumelo.global_position + Vector2(-70, 0)
			_player.handle_click(cogumelo.global_position)
			_stage = 2
			_timer = 0.0
		2:
			if _inv.consultar("cogumelo") > 0:
				print("PASS: Expansao - recurso novo coletado pelo clique")
				_stage = 3
				_timer = 0.0
				return false
			if _timer > 15.0:
				_falha("Nao coletou cogumelo")
			return false
		3:
			# Construcoes novas funcionando: Fogueira, Apiario, Poco, Torre
			_inv.adicionar("mochila_fibra", 1)
			_inv.adicionar("mochila_couro_casca", 1)
			_inv.adicionar("wood", 120)
			_inv.adicionar("stone", 80)
			_inv.adicionar("resina", 5)
			_inv.adicionar("fibra", 20)
			_inv.adicionar("flor_luminosa", 3)
			_inv.adicionar("osso", 5)
			var fogueira = _construir("fogueira", Vector2(1920, 2057))
			var apiario = _construir("apiario", Vector2(1761, 2057))
			var poco = _construir("poco", Vector2(896.0, 512.0))
			var torre = _construir("torre_vigia", Vector2(1841, 1740))
			if not _ok(fogueira != null and apiario != null and poco != null and torre != null, "Expansao - Fogueira, Apiario, Poco e Torre construidos"):
				return false
			# Producao real acelerando o intervalo dos dados
			_construcao.building_definitions["apiario"].producao_intervalo = 0.4
			_construcao.building_definitions["poco"].producao_intervalo = 0.4
			_stage = 4
			_timer = 0.0
		4:
			if _timer < 1.4:
				return false
			var mel_chao = 0
			var agua_chao = 0
			for item in get_nodes_in_group("itens_chao"):
				if item.item_id == "mel": mel_chao += item.quantidade
				if item.item_id == "agua_pura": agua_chao += item.quantidade
			if not _ok(_inv.consultar("mel") + mel_chao > 0 and _inv.consultar("agua_pura") + agua_chao > 0, "Expansao - Apiario dropa Mel e Poco dropa Agua Pura no chao"):
				return false
			# Pegar os drops do chao (auto-coleta) antes de craftar
			for item in get_nodes_in_group("itens_chao"):
				_inv.pegar(item.item_id, item.quantidade)
				item.queue_free()
			# Consumivel: preparar sopa na Fogueira e usar com efeito
			_inv.adicionar("cogumelo", 3)
			_inv.adicionar("sal", 2)
			_player.vida = 50
			_player.folego = 30.0
			_inv.adicionar("agua_pura", 2)
			for tipo in _inv.tipos_na_mochila():
				if str(tipo) not in ["cogumelo", "sal", "agua_pura"]:
					_inv.remover(str(tipo), _inv.consultar(str(tipo)))
			var consumiveis = _main.get_node("ConsumiveisSystem")
			var craftou_sopa = consumiveis.craftar("sopa_cogumelo")
			var sopa_no_chao = false
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "sopa_cogumelo":
					sopa_no_chao = true
					_inv.pegar("sopa_cogumelo", int(item.quantidade))
					item.queue_free()
			if not _ok(craftou_sopa and sopa_no_chao and consumiveis.quantidade("sopa_cogumelo") >= 1, "Expansao - Sopa de Cogumelo preparada, caiu no chao e foi pega"):
				return false
			if not _ok(consumiveis.usar("sopa_cogumelo") and _player.vida > 50 and _player.folego > 30.0, "Expansao - Consumivel usado com efeito (vida/folego)"):
				return false
			# Tecnologia nova pelo painel Saberes
			_inv.adicionar("fibra", 10)
			_inv.adicionar("mel", 5)
			_hud.find_child("Tec_pesca_avancada", true, false).emit_signal("pressed")
			_main.get_node("TecnologiaSystem").avancar_pesquisa(10.0)  # pesquisa leva tempo (barrinha)
			if not _ok(_main.get_node("TecnologiaSystem").pesquisada("pesca_avancada"), "Expansao - Tecnologia nova pesquisada (Pesca Avancada)"):
				return false
			_stage = 5
			_timer = 0.0
		5:
			# Criatura nova perseguindo e dropando
			_player.global_position = Vector2(3200, 1920)
			_player.vida = _player.vida_maxima
			_vida_antes = _player.vida
			_inimigo = _main.get_node("InimigosSystem").spawn_inimigo(Vector2(3349, 1920), "aranha_sombra")
			if not _ok(_inimigo != null and _inimigo.tipo_id == "aranha_sombra", "Expansao - Aranha da Sombra surgiu"):
				return false
			_stage = 6
			_timer = 0.0
		6:
			if _player.vida < _vida_antes:
				print("PASS: Expansao - criatura nova perseguiu e atacou")
				var fibra_antes = _inv.consultar("fibra")
				_inimigo.receber_dano(9999)
				_stage = 7
				_timer = 0.0
				_main.set_meta("fibra_antes", fibra_antes)
				return false
			if _timer > 10.0:
				_falha("Aranha da Sombra nao atacou")
			return false
		7:
			if _timer < 0.5:
				return false
			var fibra_chao = 0
			for item in get_nodes_in_group("itens_chao"):
				if item.item_id == "fibra": fibra_chao += item.quantidade
			if not _ok(_inv.consultar("fibra") + fibra_chao > int(_main.get_meta("fibra_antes")), "Expansao - criatura nova dropou Fibra"):
				return false
			# Eventos disparando com efeito real
			var eventos = _main.get_node("EventosSystem")
			var essencia_antes = _inv.consultar("essencia")
			eventos.disparar("chuva_essencia")
			var essencia_total = _inv.consultar("essencia")
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "essencia":
					essencia_total += int(item.quantidade)
			if not _ok(eventos.ativo("chuva_essencia") and essencia_total > essencia_antes, "Expansao - evento Chuva de Essencia disparou"):
				return false
			var inimigos_antes = get_nodes_in_group("inimigos").size()
			eventos.disparar("invasao_noturna")
			if not _ok(get_nodes_in_group("inimigos").size() > inimigos_antes, "Expansao - evento Invasao das Sombras disparou"):
				return false
			for inimigo in get_nodes_in_group("inimigos"):
				inimigo.queue_free()
			_stage = 8
			_timer = 0.0
		8:
			if _timer < 0.6:
				return false
			# NPCs: falar com cada um, avancar ate o fim
			var falas_ancia = _conversar("arvore_ancia")
			if not _ok(falas_ancia.size() >= 3 and _main.get_node("MissoesSystem").ativa(), "NPC - Arvore Ancia: dialogo e missao aceita pela conversa"):
				return false
			_inv.adicionar("comida", 6)
			var essencia_antes = _inv.consultar("essencia")
			var falas_entrega = _conversar("arvore_ancia")
			var essencia_total = _inv.consultar("essencia")
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "essencia":
					essencia_total += int(item.quantidade)
			if not _ok(_main.get_node("MissoesSystem").indice() >= 1 and essencia_total > essencia_antes, "NPC - Arvore Ancia: entrega e recompensa pela conversa"):
				return false
			var falas_mercador = _conversar("mercador_errante")
			if not _ok(falas_mercador.size() >= 2, "NPC - Mercador Errante falou (" + str(falas_mercador.size()) + " falas)"):
				return false
			var falas_pescadora = _conversar("pescadora_lago")
			if not _ok(falas_pescadora.size() >= 3 and _main.get_node("DialogoSystem").estado_npc("pescadora_lago") == 1, "NPC - Pescadora do Lago: missao aceita pela conversa"):
				return false
			_inv.adicionar("comida", 4)
			_conversar("pescadora_lago")
			if not _ok(_main.get_node("DialogoSystem").estado_npc("pescadora_lago") == 2, "NPC - Pescadora: entrega feita, fala muda depois"):
				return false
			var falas_depois = _conversar("pescadora_lago")
			if not _ok(falas_depois.size() >= 1 and falas_depois[0] != falas_pescadora[0], "NPC - fala depois da entrega e diferente"):
				return false
			var falas_ferreiro = _conversar("ferreiro_casca")
			_inv.adicionar("ferro", 6)
			_conversar("ferreiro_casca")
			var ferramenta_total = _inv.consultar("ferramenta")
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "ferramenta":
					ferramenta_total += int(item.quantidade)
			if not _ok(falas_ferreiro.size() >= 3 and ferramenta_total >= 1, "NPC - Ferreiro de Casca: missao entregue, Ferramenta recebida"):
				return false
			var falas_curandeira = _conversar("curandeira_flores")
			_inv.adicionar("erva_medicinal", 4)
			_conversar("curandeira_flores")
			var pocao_total = _inv.consultar("pocao_vida")
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "pocao_vida":
					pocao_total += int(item.quantidade)
			if not _ok(falas_curandeira.size() >= 3 and pocao_total >= 2, "NPC - Curandeira das Flores: missao entregue, pocoes recebidas"):
				return false
			# Save/Novo jogo sem duplicar NPC/missao e zero Guardioes
			var save = _main.get_node("SaveSystem")
			save.salvar()
			_inv.limpar()
			if not _ok(save.carregar(), "Expansao - save carrega com NPCs/eventos"):
				return false
			_stage = 9
			_timer = 0.0
		9:
			if _timer < 0.8:
				return false
			if not _ok(_main.get_node("DialogoSystem").estado_npc("pescadora_lago") == 2, "Expansao - estado de missao NPC volta do save sem duplicar"):
				return false
			_main.get_node("SaveSystem").novo_jogo()
			_stage = 10
			_timer = 0.0
		10:
			if _timer < 0.8:
				return false
			var guardioes = get_nodes_in_group("workers").filter(func(w): return not w.is_queued_for_deletion()).size()
			if not _ok(guardioes == 0 and _main.get_node("DialogoSystem").estado_npc("pescadora_lago") == 0, "Expansao - Novo jogo zera Guardioes e missoes NPC"):
				return false
			print("=== TODOS OS TESTES DE EXPANSAO E NPCS PASSARAM ===")
			quit(0)
			return true
	return false
