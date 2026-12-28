#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

## Pacote ilha/automacao/recursos/moinho/inimigos/espirito,
## tudo pelo caminho real: menu de construcao, clique, travessia.

var _main
var _inv
var _construcao
var _player
var _stage: int = 0
var _timer: float = 0.0
var _falhou: bool = false
var _vida_antes: int = 0
var _inimigo = null
var _drop_antes: Dictionary = {}
var _tabua_antes: int = 0
var _pedra_antes: int = 0
var _folego_antes: float = 0.0

func _initialize():
	print("=== Testes do Pacote Ilha/Automacao/Inimigos/Espirito ===")
	var scene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	get_root().add_child(_main)
	_inv = _main.get_node("InventarioSystem")
	_construcao = _main.get_node("ConstrucaoSystem")
	_player = _main.get_node("Player")
	_stage = 1
	_timer = 0.0

func _falha(msg: String):
	_falhou = true
	print("FAIL: " + msg)

func _construir(building_id: String, centro: Vector2 = Vector2.ZERO):
	_construcao.iniciar_modo_construcao(building_id)
	if _construcao.modo_construcao_ativo == "":
		return null
	var def = _construcao.building_definitions[building_id]
	if building_id == "ponte" or building_id == "ponte2":
		_construcao._fantasma.global_position = IlhaSystemScript.PONTE_CENTRO if building_id == "ponte" else IlhaSystemScript.PONTE2_CENTRO
		_construcao._tentar_construir()
	else:
		var achou = false
		for raio in [0, 64, 128, 192, 256]:
			for dx in range(-raio, raio + 1, 64):
				for dy in range(-raio, raio + 1, 64):
					var pos = (centro if centro != Vector2.ZERO else Vector2(1761, 2057)) + Vector2(dx, dy)
					if _construcao._validar_posicao(pos, def):
						_construcao._fantasma.global_position = pos
						_construcao._tentar_construir()
						achou = _construcao.modo_construcao_ativo == ""
						if achou:
							break
				if achou:
					break
			if achou:
				break
	for c in _main.get_children():
		if (c.get("building_id") != null) and c.building_id == building_id and not c.is_queued_for_deletion():
			return c
	return null

func _process(delta: float) -> bool:
	if _falhou:
		quit(1)
		return false
	_timer += delta
	match _stage:
		1:
			if _timer < 0.5:
				return false
			# Ilha nova tem recursos proprios, incluindo Ferro
			var ferro_ilha = 0
			var arvores_ilha = 0
			for c in _main.get_children():
				if (c.get("resource_id") != null) and IlhaSystemScript.lado(c.global_position) == 1:
					if c.resource_id == "ferro":
						ferro_ilha += 1
					if c.resource_id == "wood":
						arvores_ilha += 1
			if ferro_ilha < 3 or arvores_ilha < 4:
				_falha("Ilha nova sem recursos: ferro=%d arvores=%d" % [ferro_ilha, arvores_ilha])
				return false
			print("PASS: Teste 1 - Ilha nova com arvores e veios de Ferro")
			# Sem ponte, clicar do outro lado para na margem
			_player.global_position = Vector2(1920, 1920)
			_player.handle_click(Vector2(3200, 1920))
			_stage = 2
			_timer = 0.0
		2:
			if _timer < 3.5:
				return false
			if IlhaSystemScript.lado(_player.global_position) == 1:
				_falha("Sem ponte o jogador atravessou a agua: pos=" + str(_player.global_position))
				return false
			print("PASS: Teste 2 - Sem Ponte ninguem atravessa a agua")
			# Constroi a Ponte pelo menu + painel de info
			_inv.adicionar("wood", 60)
			_inv.adicionar("stone", 60)
			var hud = _main.get_node("HUD")
			hud.get_node("BuildPanel/BuildButtons/PonteButton").emit_signal("pressed")
			if not hud.get_node("InfoPanel").visible or hud.get_node("InfoPanel/NomeLabel").text != "Ponte de Raízes":
				_falha("Painel de info da Ponte nao abriu")
				return false
			hud.get_node("InfoPanel/PosicionarButton").emit_signal("pressed")
			_construcao._tentar_construir()
			if not IlhaSystemScript.tem_ponte(_main):
				_falha("Ponte nao foi construida pelo menu")
				return false
			print("PASS: Teste 3 - Ponte de Raizes construida pelo menu com painel de info")
			_stage = 3
			_timer = 0.0
		3:
			if _timer < 0.8:
				return false
			# Com ponte, clique no Ferro da ilha atravessa e coleta
			var veio = null
			for c in _main.get_children():
				if (c.get("resource_id") != null) and c.resource_id == "ferro":
					veio = c
					break
			_player.handle_click(veio.global_position)
			_stage = 4
			_timer = 0.0
		4:
			if _inv.consultar("ferro") > 0:
				print("PASS: Teste 4 - Atravessou a Ponte e coletou Ferro na ilha")
				_stage = 5
				_timer = 0.0
				return false
			if _timer > 20.0:
				_falha("Nao coletou Ferro na ilha apos a Ponte")
			return false
		5:
			# Automacao + Moinho pelo menu
			_inv.adicionar("wood", 60)
			_inv.adicionar("stone", 60)
			_inv.adicionar("tabua", 10)
			_inv.adicionar("ferro", 10)
			var serraria = _construir("serraria", Vector2(1722, 2057))
			var pedreira = _construir("pedreira", Vector2(1850, 2057))
			var fazenda = _construir("fazenda", Vector2(1722, 1740))
			if not serraria or not pedreira or not fazenda:
				_falha("Serraria/Pedreira/Fazenda nao construiram")
				return false
			var moinho = _construir("moinho", fazenda.global_position + Vector2(128, 0))
			if not moinho:
				_falha("Moinho nao construiu com Tabua+Ferro")
				return false
			print("PASS: Teste 5 - Serra, Pedreira e Moinho de Seiva construidos")
			# Moinho dobra a colheita da Fazenda perto
			fazenda._estagio = 3
			if fazenda.colher() != 2:
				_falha("Moinho de Seiva nao dobrou a Comida da Horta")
				return false
			print("PASS: Teste 6 - Moinho de Seiva dobra a Comida da Horta perto")
			# Producao automatica acelerada pelos dados
			_construcao.building_definitions["serraria"].producao_intervalo = 0.5
			_construcao.building_definitions["pedreira"].producao_intervalo = 0.5
			# Producao respeita a mochila de 5 slots: libera espaco pra Tabua.
			while not _inv.pode_pegar("tabua"):
				var liberou = false
				for tipo in _inv.tipos_na_mochila():
					if tipo not in ["wood", "stone"]:
						_inv.jogar_fora(str(tipo), _inv.consultar(str(tipo)), _player.global_position)
						liberou = true
						break
				if not liberou:
					break
			_tabua_antes = _inv.consultar("tabua")
			_pedra_antes = _inv.consultar("stone")
			_stage = 6
			_timer = 0.0
		6:
			# Producao dropa no chao: fica perto da Serraria pra auto-coleta.
			_player.global_position = Vector2(1722, 2107)
			if _timer < 2.2:
				return false
			if _inv.consultar("tabua") <= _tabua_antes:
				_falha("Serraria nao serrou Tabua sozinha")
				return false
			if _inv.consultar("stone") <= _pedra_antes:
				_falha("Pedreira nao gerou Pedra sozinha")
				return false
			print("PASS: Teste 7 - Serra faz Tabua e Pedreira gera Pedra sozinhas")
			# Inimigo surge, persegue e ataca
			_player.global_position = Vector2(3200, 1920)
			_player.vida = _player.vida_maxima
			for w in get_nodes_in_group("workers"):
				w.global_position = Vector2(1622, 2172)
			_vida_antes = _player.vida
			_inimigo = _main.get_node("InimigosSystem").spawn_inimigo(Vector2(3349, 1920))
			if not _inimigo:
				_falha("Inimigo nao surgiu")
				return false
			_stage = 7
			_timer = 0.0
		7:
			if _player.vida < _vida_antes:
				print("PASS: Teste 8 - Inimigo perseguiu e atacou tirando vida")
				# Compra a Espada pela HUD e mata clicando
				_inv.adicionar("ferro", 5)
				_inv.adicionar("tabua", 5)
				_main.get_node("HUD/BuildPanel/BuildButtons/EspadaButton").emit_signal("pressed")
				for item in get_nodes_in_group("itens_chao"):
					if str(item.item_id) == "espada":
						_inv.pegar("espada", int(item.quantidade))
						item.queue_free()
				if not _main.get_node("FerramentaSystem").tem("espada"):
					_falha("Espada nao foi comprada pela HUD")
					return false
				# Mochila com slot livre pro drop (sem perder a Espada)
				for tipo_mochila in _inv.tipos_na_mochila().duplicate():
					if tipo_mochila not in ["espada", "ferro", "essencia"]:
						_inv.remover(tipo_mochila, _inv.consultar(tipo_mochila))
				_drop_antes = {"ferro": _inv.consultar("ferro"), "comida": _inv.consultar("comida"), "essencia": _inv.consultar("essencia")}
				_stage = 8
				_timer = 0.0
				return false
			if _timer > 8.0:
				_falha("Inimigo nao atacou o jogador")
			return false
		8:
			if not is_instance_valid(_inimigo) or _inimigo.is_queued_for_deletion():
				# Drop cai no chao: anda ate ele pra auto-coleta pegar.
				if (_inv.consultar("ferro") <= _drop_antes["ferro"] or _inv.consultar("essencia") <= _drop_antes["essencia"]) and _timer < 6.0:
					for item in get_nodes_in_group("itens_chao"):
						if item.get("item_id") in ["ferro", "essencia"]:
							_player.global_position = item.global_position
							break
					return false
				if _inv.consultar("ferro") <= _drop_antes["ferro"] or _inv.consultar("essencia") <= _drop_antes["essencia"]:
					_falha("Inimigo morreu sem dropar Ferro/Essencia")
					return false
				print("PASS: Teste 9 - Espada de Espinho mata no clique e a sombra dropa Ferro/Essencia")
				_stage = 9
				_timer = 0.0
				return false
			if _timer >= 0.6:
				_timer = 0.0
				_player.handle_click(_inimigo.global_position)
			return false
		9:
			# Espirito: folego desce longe da base, sem Essencia p/ respirar
			while _inv.consultar("essencia") > 0:
				_inv.remover("essencia", _inv.consultar("essencia"))
			_player.global_position = Vector2(3572, 1920)  # longe do Moinho, que recarrega Folego
			_player.folego = 20.0
			_folego_antes = _player.folego
			_stage = 10
			_timer = 0.0
		10:
			if _timer < 2.0:
				return false
			if _player.folego >= _folego_antes:
				_falha("Folego nao desceu longe da base")
				return false
			print("PASS: Teste 10 - Folego desce longe da base")
			_player.folego = 0.0
			if _player.get_speed() >= _player.speed:
				_falha("Sem folego o personagem nao ficou lento")
				return false
			_vida_antes = _player.vida
			_stage = 11
			_timer = 0.0
		11:
			if _timer < 2.4:
				return false
			if _player.vida >= _vida_antes or _player.vida <= 0:
				_falha("Sem folego deveria perder vida devagar, sem morrer de repente")
				return false
			print("PASS: Teste 11 - Sem folego fica lento e perde vida devagar")
			_player.global_position = Vector2(1920, 1920)
			_folego_antes = _player.folego
			_stage = 12
			_timer = 0.0
		12:
			if _timer < 2.0:
				return false
			if _player.folego <= _folego_antes:
				_falha("Folego nao recarregou na base")
				return false
			print("PASS: Teste 12 - Folego recarrega perto da base")
			# Save guarda ponte, espada, essencia e construcoes novas
			_inv.remover("essencia", _inv.consultar("essencia"))
			_inv.adicionar("essencia", 3)
			var save = _main.get_node("SaveSystem")
			save.salvar()
			_inv.limpar()
			if not save.carregar():
				_falha("Save nao carregou")
				return false
			_stage = 13
			_timer = 0.0
		13:
			if _timer < 0.8:
				return false
			if not IlhaSystemScript.tem_ponte(_main):
				_falha("Ponte nao voltou do save")
				return false
			if _inv.consultar("essencia") != 3:
				_falha("Essencia nao voltou do save: " + str(_inv.consultar("essencia")))
				return false
			if not _main.get_node("FerramentaSystem").tem("espada"):
				_falha("Espada nao voltou do save")
				return false
			var tem_serraria = false
			var tem_moinho = false
			for c in _main.get_children():
				if (c.get("building_id") != null) and not c.is_queued_for_deletion():
					if c.building_id == "serraria":
						tem_serraria = true
					if c.building_id == "moinho":
						tem_moinho = true
			if not tem_serraria or not tem_moinho:
				_falha("Serraria/Moinho nao voltaram do save")
				return false
			print("PASS: Teste 13 - Save guarda Ponte, Serra, Moinho, Espada e Essencia")
			_stage = 14
			_timer = 0.0
		14:
			# Dia/noite: noite escurece e inimigo nasce mais forte
			var dia_noite = _main.get_node("DiaNoiteSystem")
			dia_noite.definir_noite()
			if not dia_noite.eh_noite() or dia_noite.color.r >= 0.9:
				_falha("Noite nao escureceu o mundo")
				return false
			var inimigo_noite = _main.get_node("InimigosSystem").spawn_inimigo(Vector2(3076, 1740))
			if not inimigo_noite or inimigo_noite.vida_maxima != 45:
				_falha("Inimigo da noite nao nasceu mais forte")
				return false
			inimigo_noite.queue_free()
			dia_noite.definir_dia()
			print("PASS: Teste 14 - Noite escurece e a sombra nasce mais forte")
			# Tecnologia pelo botao da HUD (Guardiao de teste p/ medir velocidade)
			_inv.adicionar("comida", 15)
			_inv.adicionar("essencia", 5)
			_main.get_node("HUD/BuildPanel/BuildButtons/TecColetaButton").emit_signal("pressed")
			_main.get_node("TecnologiaSystem").avancar_pesquisa(10.0)
			if not _main.get_node("TecnologiaSystem").pesquisada("coleta_eficiente"):
				_falha("Tecnologia Coleta Eficiente nao pesquisou")
				return false
			var w = preload("res://scripts/core/worker.gd").new()
			w.name = "GuardiaoTeste"
			w.global_position = Vector2(1883, 1920)
			_main.add_child(w)
			if w.get_speed() <= w.speed:
				_falha("Tecnologia nao acelerou o Guardiao")
				return false
			print("PASS: Teste 15 - Tecnologia pesquisada acelera Guardioes")
			# Pesca clicando na agua da margem
			_player.global_position = Vector2(2450, 1920)
			_drop_antes = {"comida": _inv.consultar("comida")}
			_player.handle_click(IlhaSystemScript.centro_ponte("ponte"))
			_stage = 15
			_timer = 0.0
		15:
			if _inv.consultar("comida") > _drop_antes["comida"]:
				print("PASS: Teste 16 - Pescar na agua gera Comida (vira Essencia na Fogueira)")
				_stage = 16
				_timer = 0.0
				return false
			if _timer > 6.0:
				_falha("Pesca nao gerou comida")
			return false
		16:
			# Chuva acelera Fazenda e drena Folego mais rapido
			var fazenda_chuva = null
			for c in _main.get_children():
				if (c.get("building_id") != null) and c.building_id == "fazenda" and not c.is_queued_for_deletion():
					fazenda_chuva = c
			if not fazenda_chuva:
				_falha("Fazenda sumiu para teste de chuva")
				return false
			fazenda_chuva._estagio = 0
			fazenda_chuva._timer_crescimento = 0.0
			_main.get_node("EventosSystem")._ativo_id = ""
			_main.get_node("ClimaSystem").comecar_chuva()
			while _inv.consultar("essencia") > 0:
				_inv.remover("essencia", _inv.consultar("essencia"))
			_player.global_position = Vector2(3572, 1920)  # longe do Moinho, que recarrega Folego
			_player.folego = 50.0
			_folego_antes = 50.0
			_inimigo = fazenda_chuva
			_stage = 17
			_timer = 0.0
		17:
			if _timer < 1.2:
				return false
			if _inimigo._timer_crescimento <= 1.2:
				_falha("Chuva nao acelerou a Horta: " + str(_inimigo._timer_crescimento))
				return false
			if _folego_antes - _player.folego <= 2.2:
				_falha("Chuva nao drenou Folego mais rapido: folego=" + str(_player.folego) + " pos=" + str(_player.global_position) + " chovendo=" + str(_main.get_node("ClimaSystem").chovendo))
				return false
			_main.get_node("ClimaSystem").parar_chuva()
			print("PASS: Teste 17 - Chuva acelera Horta e drena Folego")
			# Missao da Arvore Ancia pela conversa (clique nela + avancar dialogo)
			_player.global_position = Vector2(1957, 1866)
			_inv.adicionar("comida", 5)
			_drop_antes = {"essencia": _inv.consultar("essencia")}
			_player.handle_click(Vector2(1994, 1866))
			var dialogo = _main.get_node("DialogoSystem")
			if not dialogo.aberto():
				_falha("Dialogo com a Arvore Ancia nao abriu")
				return false
			while dialogo.aberto():
				dialogo.avancar()
			if not _main.get_node("MissoesSystem").ativa():
				_falha("Missao nao foi aceita pela conversa")
				return false
			_player.handle_click(Vector2(1994, 1866))
			while dialogo.aberto():
				dialogo.avancar()
			var essencia_recompensa = _inv.consultar("essencia")
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "essencia":
					essencia_recompensa += int(item.quantidade)
			if _main.get_node("MissoesSystem").indice() != 1 or essencia_recompensa <= _drop_antes["essencia"]:
				_falha("Missao nao concluiu com recompensa")
				return false
			print("PASS: Teste 18 - Missao da Arvore Ancia aceita e entregue pela conversa")
			# Ponte do Cristal + chefe + cristal
			_inv.adicionar("tabua", 20)
			_inv.adicionar("ferro", 15)
			var ponte2 = _construir("ponte2")
			if not ponte2:
				_falha("Ponte do Cristal nao construiu")
				return false
			print("PASS: Teste 19 - Ponte de Raizes de Cristal construida")
			_player.global_position = Vector2(2281, 3028)
			_player.vida = _player.vida_maxima
			_stage = 18
			_timer = 0.0
		18:
			var chefe = null
			for i in get_nodes_in_group("inimigos"):
				if is_instance_valid(i) and i.eh_chefe:
					chefe = i
			if chefe:
				print("PASS: Teste 20 - Sentinela Corrompido guardando o Bosque do Cristal surgiu")
				chefe.vida = 15
				chefe.global_position = _player.global_position + Vector2(80, 0)
				while not _inv.pode_pegar("cristal"):
					var liberou = false
					for tipo in _inv.tipos_na_mochila():
						if tipo != "essencia":
							_inv.jogar_fora(str(tipo), _inv.consultar(str(tipo)), _player.global_position)
							liberou = true
							break
					if not liberou:
						break
				_drop_antes = {"cristal": _inv.consultar("cristal")}
				_inimigo = chefe
				_stage = 19
				_timer = 0.0
				return false
			if _timer > 5.0:
				_falha("Chefe nao surgiu na ilha do cristal")
			return false
		19:
			if not is_instance_valid(_inimigo) or _inimigo.is_queued_for_deletion():
				if _inv.consultar("cristal") <= _drop_antes["cristal"] and float(_main.get_meta("espera_drop", 0.0)) < 6.0:
					_main.set_meta("espera_drop", float(_main.get_meta("espera_drop", 0.0)) + delta)
					while not _inv.pode_pegar("cristal"):
						var liberou2 = false
						for tipo in _inv.tipos_na_mochila():
							if tipo != "cristal":
								_inv.jogar_fora(str(tipo), _inv.consultar(str(tipo)), _player.global_position + Vector2(90, 90))
								liberou2 = true
								break
						if not liberou2:
							break
					for item in get_nodes_in_group("itens_chao"):
						if item.get("item_id") == "cristal":
							_player.global_position = item.global_position
							break
					return false
				if _inv.consultar("cristal") <= _drop_antes["cristal"]:
					_falha("Chefe morreu sem dropar Cristal")
					return false
				print("PASS: Teste 21 - Chefe derrotado dropa Cristal")
				# Coleta Cristal do veio clicando
				var veio_cristal = null
				for c in _main.get_children():
					if (c.get("resource_id") != null) and c.resource_id == "cristal" and c.quantidade_restante > 0:
						veio_cristal = c
						break
				_drop_antes = {"cristal": _inv.consultar("cristal")}
				_player.handle_click(veio_cristal.global_position)
				_stage = 20
				_timer = 0.0
				return false
			if _timer >= 0.6:
				_timer = 0.0
				_player.handle_click(_inimigo.global_position)
			return false
		20:
			if _inv.consultar("cristal") > _drop_antes["cristal"]:
				print("PASS: Teste 22 - Coletou Cristal do veio no Bosque do Cristal")
				var save2 = _main.get_node("SaveSystem")
				save2.salvar()
				_inv.limpar()
				save2.carregar()
				_stage = 21
				_timer = 0.0
				return false
			if _timer > 25.0:
				_falha("Nao coletou Cristal")
			return false
		21:
			if _timer < 0.8:
				return false
			if not IlhaSystemScript.tem_ponte(_main, "ponte2"):
				_falha("Ponte do Cristal nao voltou do save")
				return false
			if not _main.get_node("TecnologiaSystem").pesquisada("coleta_eficiente"):
				_falha("Tecnologia nao voltou do save")
				return false
			if _main.get_node("MissoesSystem").indice() != 1:
				_falha("Progresso de missao nao voltou do save")
				return false
			print("PASS: Teste 23 - Save guarda Ponte de Cristal, tecnologia e missao")
			print("\n=== TODOS OS TESTES DO PACOTE PASSARAM ===")
			quit(0)
			return false
	return false
