#!/usr/bin/env -S godot --headless --script
@tool
extends SceneTree
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

## Jogo completo pelo caminho real: comeco so com o Espirito,
## Ninho/Horta/Fogueira, Atelie/Guardiao/ordens/encomenda/arvore/
## equipamentos/5 bosques/save/Novo jogo zerando sem Guardiao.
## Recursos de meio/fim de jogo sao concedidos para simular horas de
## partida; cada sistema e exercido pela interface e pelo mundo.

var _main
var _inv
var _construcao
var _player
var _hud
var _stage: int = 0
var _timer: float = 0.0
var _falhou: bool = false
var _robo = null
var _inimigo = null
var _vida_antes: int = 0
var _essencia_antes: int = 0
var _ilha_atual: int = 3

func _initialize():
	print("=== Testes do Jogo Completo Cabo a Rabo ===")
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

func _construir(building_id: String, centro: Vector2 = Vector2(1761, 2057)):
	_construcao.iniciar_modo_construcao(building_id)
	if _construcao.modo_construcao_ativo == "":
		return null
	if building_id in IlhaSystemScript.PONTES:
		_construcao._fantasma.global_position = IlhaSystemScript.centro_ponte(building_id)
		_construcao._tentar_construir()
	else:
		var def = _construcao.building_definitions[building_id]
		var achou = false
		for raio in [0, 96, 192, 288, 384]:
			for dx in range(-raio, raio + 1, 64):
				for dy in range(-raio, raio + 1, 64):
					var pos = centro + Vector2(dx, dy)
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

func _recurso(id_recurso: String):
	for c in _main.get_children():
		if (c.get("resource_id") != null) and c.resource_id == id_recurso and c.quantidade_restante > 0:
			return c
	return null

func _process(delta: float) -> bool:
	if _falhou:
		quit(1)
		return true
	_timer += delta
	match _stage:
		1:
			if _timer < 0.6:
				return false
			if not _ok(_hud.get_node_or_null("TituloPanel") != null and _hud.get_node_or_null("HabilidadesPanel") != null and _hud.get_node_or_null("EquipamentosPanel") != null, "Teste 1 - HUD completa: titulo, habilidades e equipamentos"):
				return false
			# Partida do zero: so o Espirito, nenhum Guardiao.
			if not _ok(get_nodes_in_group("workers").size() == 0, "Teste 2 - Comeco so com o Espirito, zero Guardioes"):
				return false
			var arvore = _recurso("wood")
			_player.handle_click(arvore.global_position)
			_stage = 2
			_timer = 0.0
		2:
			if _inv.consultar("wood") > 0:
				print("PASS: Teste 2b - Espirito coletando sozinho pelo clique")
				# Ninho + Horta + Fogueira: Comida vira Essencia/Folego.
				_inv.adicionar("wood", 40)
				_inv.adicionar("stone", 30)
				_inv.adicionar("resina", 2)
				if not _ok(_construir("casa", Vector2(1761, 2057)) != null, "Teste 2c - Ninho dos Guardioes construido"):
					return false
				if not _ok(_construir("fazenda", Vector2(1682, 1740)) != null, "Teste 2d - Horta da Clareira construida"):
					return false
				if not _ok(_construir("fogueira", Vector2(1920, 2057)) != null, "Teste 2e - Fogueira da Essencia construida"):
					return false
				_inv.adicionar("comida", 3)
				_player.global_position = Vector2(1920, 1974)  # perto da Fogueira
				_player.folego = 15.0
				_hud.executar_contextual(false)  # queima na Fogueira, por proximidade
				var orbe = false
				for item in get_nodes_in_group("itens_chao"):
					if str(item.item_id) == "essencia":
						orbe = true
				if not _ok((_inv.consultar("essencia") >= 1 or orbe) and _player.folego > 15.0, "Teste 2f - Comida virou Essencia e Folego na Fogueira"):
					return false
				_stage = 3
				_timer = 0.0
				return false
			if _timer > 25.0:
				_falha("Espirito nao coletou madeira do zero")
			return false
		3:
			# Progressao: Ponte de Raizes -> Ferro -> Serra -> Atelie.
			_inv.adicionar("wood", 80)
			_inv.adicionar("stone", 60)
			_hud.get_node("BuildPanel/BuildButtons/PonteButton").emit_signal("pressed")
			if not _ok(_hud.get_node("InfoPanel").visible, "Teste 3 - Painel de info da Ponte"):
				return false
			_hud.get_node("InfoPanel/PosicionarButton").emit_signal("pressed")
			_construcao._tentar_construir()
			if not _ok(IlhaSystemScript.tem_ponte(_main), "Teste 4 - Ponte de Raizes pelo menu"):
				return false
			_player.global_position = Vector2(2890, 1920)
			# Mochila inicial tem 5 slots: libera espaco jogando fora um
			# tipo dispensavel, como o jogador faria, antes de pegar Ferro.
			while not _inv.pode_pegar("ferro"):
				var liberou = false
				for tipo in _inv.tipos_na_mochila():
					if tipo not in ["wood", "stone", "essencia"]:
						_inv.jogar_fora(tipo, _inv.consultar(tipo), _player.global_position)
						liberou = true
						break
				if not liberou:
					break
			if not _ok(_inv.pode_pegar("ferro"), "Teste 4b - Slot da mochila liberado para o Ferro"):
				return false
			var ferro = _recurso("ferro")
			_player.global_position = ferro.global_position + Vector2(-70, 0)
			_player.handle_click(ferro.global_position)
			_stage = 4
			_timer = 0.0
		4:
			var ferro_no_chao = false
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "ferro":
					ferro_no_chao = true
					_player.global_position = item.global_position + Vector2(40, 0)
			if _inv.consultar("ferro") > 0 or _inv.consultar_celeiro("ferro") > 0 or ferro_no_chao:
				print("PASS: Teste 5 - Coletou Ferro no Bosque do Ferro")
				_stage = 5
				_timer = 0.0
				return false
			if _timer > 12.0:
				_falha("Nao coletou Ferro")
			return false
		5:
			_inv.adicionar("tabua", 40)
			_inv.adicionar("ferro", 40)
			_inv.adicionar("essencia", 60)
			if not _ok(_construir("serraria", Vector2(1682, 2057)) != null, "Teste 6 - Serra do Tronco construida"):
				return false
			_player.global_position = Vector2(1920, 1920)
			if not _ok(_construir("oficina", Vector2(896.0, 512.0)) != null, "Teste 7 - Atelie dos Guardioes construido (conquista)"):
				return false
			# Cadeia: Ferramenta e Coracao de Madeira pela HUD do Atelie.
			_inv.adicionar("tabua", 20)
			_hud.find_child("ProduzirFerramentaButton", true, false).emit_signal("pressed")
			_main.get_node("OficinaSystem").avancar_producao(9.0)
			_hud.find_child("ProduzirPecaButton", true, false).emit_signal("pressed")
			_main.get_node("OficinaSystem").avancar_producao(13.0)
			for tipo in _inv.tipos_na_mochila():
				_inv.remover(str(tipo), _inv.consultar(str(tipo)))
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) in ["ferramenta", "peca_robo"]:
					_inv.pegar(str(item.item_id), int(item.quantidade))
					item.queue_free()
			if not _ok(_inv.consultar("ferramenta") >= 1 and _inv.consultar("peca_robo") >= 1, "Teste 8 - Atelie produziu Ferramenta e Coracao de Madeira"):
				return false
			_inv.adicionar("essencia", 60)
			_inv.adicionar("wood", 40)
			_inv.adicionar("tabua", 20)
			_inv.adicionar("ferro", 20)
			_inv.adicionar("resina", 10)
			_inv.adicionar("comida", 10)
			_hud.find_child("MontarRoboButton", true, false).emit_signal("pressed")
			_robo = _main.get_node("OficinaSystem").robos()[0] if _main.get_node("OficinaSystem").robos().size() > 0 else null
			if not _ok(_robo != null and _inv.consultar("robo_montado") >= 1, "Teste 9 - Primeiro Guardiao montado no Atelie"):
				return false
			# Guardiao desliga sem Essencia e reabastece.
			_inv.remover("essencia", _inv.consultar("essencia"))
			_robo._atualizar_energia(46.0)
			var desligou = _robo.desligado
			_inv.adicionar("essencia", 5)
			_robo._atualizar_energia(0.1)
			if not _ok(desligou and not _robo.desligado, "Teste 10 - Guardiao desliga sem Essencia e reabastece"):
				return false
			_stage = 6
			_timer = 0.0
		6:
			# Ordens rapidas clicando no Guardiao.
			var trabalhador = _robo
			_player.global_position = trabalhador.global_position + Vector2(80, 0)
			_player.handle_click(trabalhador.global_position)
			if not _ok(_hud.get_node("OrdensPanel").visible, "Teste 11 - Clique no Guardiao abre ordens rapidas"):
				return false
			_hud.find_child("Ordem_transportar", true, false).emit_signal("pressed")
			if not _ok(trabalhador.ordem == "transportar", "Teste 12 - Ordem Transportar aplicada na hora"):
				return false
			trabalhador.definir_ordem("defender")
			for outro in get_nodes_in_group("inimigos"):
				outro.remove_from_group("inimigos")
				outro.queue_free()
			trabalhador.global_position = Vector2(3200, 1920)
			_inimigo = _main.get_node("InimigosSystem").spawn_da_ilha(1, trabalhador.global_position + Vector2(60, 0))
			_vida_antes = _inimigo.vida
			trabalhador._cooldown_defesa = 0.0
			trabalhador._executar_guarda()
			if not _ok(_inimigo.vida < _vida_antes and trabalhador.nivel_especializacao("defender") > 0, "Teste 13 - Defender ataca e especializa"):
				return false
			_inimigo.queue_free()
			# Encomenda com prazo: aceita, entrega, paga; proxima vence sem punicao.
			_inv.adicionar("ferramenta", 2)
			_essencia_antes = _inv.consultar("essencia")
			_hud.find_child("EncomendaButton", true, false).emit_signal("pressed")
			_hud.find_child("EncomendaButton", true, false).emit_signal("pressed")
			var essencia_total = _inv.consultar("essencia")
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "essencia":
					essencia_total += int(item.quantidade)
			if not _ok(essencia_total > _essencia_antes, "Teste 14 - Encomenda entregue no prazo pagou Essencia"):
				return false
			_main.get_node("EncomendasSystem").interagir()
			var indice_antes = _main.get_node("EncomendasSystem").indice()
			_main.get_node("EncomendasSystem").avancar_prazo(9999)
			if not _ok(_main.get_node("EncomendasSystem").indice() > indice_antes and not _main.get_node("EncomendasSystem").ativa(), "Teste 15 - Encomenda vencida so troca, sem punicao"):
				return false
			_stage = 7
			_timer = 0.0
		7:
			# Arvore do Espirito com bifurcacao que fecha o outro lado.
			_inv.adicionar("essencia", 60)
			_inv.adicionar("cristal", 10)
			_inv.adicionar("gelo_eterno", 10)
			_inv.adicionar("obsidiana", 10)
			_inv.adicionar("essencia_concentrada", 5)
			var hab = _main.get_node("HabilidadesSystem")
			var velocidade_antes = _robo.get_speed()
			_hud.find_child("Hab_raiz1", true, false).emit_signal("pressed")
			_hud.find_child("Hab_raiz2a", true, false).emit_signal("pressed")
			if not _ok(hab.tem("raiz1") and hab.tem("raiz2a") and not hab.pode_comprar("raiz2b") and _robo.get_speed() > velocidade_antes, "Teste 16 - Arvore: Raiz acelera e bifurcacao fecha o outro lado"):
				return false
			_stage = 8
			_timer = 0.0
		8:
			# Equipamentos: craft Arco + Armadura de Ferro, equipar, efeitos reais.
			_inv.adicionar("tabua", 30)
			_inv.adicionar("ferro", 30)
			_inv.adicionar("gelo_eterno", 10)
			_inv.adicionar("essencia", 30)
			_hud.find_child("Equip_arco", true, false).emit_signal("pressed")
			_main.get_node("OficinaSystem").avancar_producao(11.0)
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "arco":
					_inv.pegar("arco", int(item.quantidade))
					item.queue_free()
			_hud.find_child("Equip_arco", true, false).emit_signal("pressed")
			_hud.find_child("Equip_armadura_ferro", true, false).emit_signal("pressed")
			_main.get_node("OficinaSystem").avancar_producao(15.0)
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "armadura_ferro":
					_inv.pegar("armadura_ferro", int(item.quantidade))
					item.queue_free()
			_hud.find_child("Equip_armadura_ferro", true, false).emit_signal("pressed")
			var equip = _main.get_node("EquipamentosSystem")
			if not _ok(equip.equipado_id("arma") == "arco" and equip.equipado_id("armadura") == "armadura_ferro", "Teste 17 - Arco e Armadura craftados e equipados"):
				return false
			_player.vida = 100
			_player.receber_dano(10)
			if not _ok(_player.vida == 95, "Teste 18 - Armadura reduz dano recebido de verdade"):
				return false
			_player.global_position = Vector2(3200, 1920)
			_inimigo = _main.get_node("InimigosSystem").spawn_da_ilha(1, _player.global_position + Vector2(300, 0))
			_vida_antes = _inimigo.vida
			_player.atacar_inimigo(_inimigo)
			if not _ok(_inimigo.vida < _vida_antes, "Teste 19 - Arco acerta inimigo de longe"):
				return false
			_inimigo.queue_free()
			_stage = 9
			_timer = 0.0
			_ilha_atual = 2
		9:
			# Ilhas 2 a 5 em sequencia: ponte pelo menu, recurso e inimigo proprios.
			var pontes = ["", "", "ponte2", "ponte3", "ponte4", "ponte5"]
			var recursos = ["", "", "cristal", "gelo_eterno", "obsidiana", "essencia_concentrada"]
			var tipos = ["", "", "guardiao_cristal", "lobo_gelo", "golem_vulcao", "sombra_coracao"]
			_inv.adicionar("tabua", 80)
			_inv.adicionar("ferro", 60)
			_inv.adicionar("cristal", 30)
			_inv.adicionar("gelo_eterno", 30)
			_inv.adicionar("obsidiana", 30)
			_inv.adicionar("essencia", 80)
			var ponte_id = pontes[_ilha_atual]
			if not _ok(_construir(ponte_id) != null and IlhaSystemScript.tem_ponte(_main, ponte_id), "Teste bosque %d - %s construida" % [_ilha_atual, ponte_id]):
				return false
			var recurso = _recurso(recursos[_ilha_atual])
			if not _ok(recurso != null and IlhaSystemScript.lado(recurso.global_position) == _ilha_atual, "Teste bosque %d - recurso proprio %s" % [_ilha_atual, recursos[_ilha_atual]]):
				return false
			var antes = _inv.consultar(recursos[_ilha_atual])
			_player.global_position = recurso.global_position + Vector2(-70, 0)
			_player.folego = _player.folego_maximo()
			_player.handle_click(recurso.global_position)
			_stage = 10
			_timer = 0.0
			_essencia_antes = antes
		10:
			var recursos = ["", "", "cristal", "gelo_eterno", "obsidiana", "essencia_concentrada"]
			var tipos = ["", "", "guardiao_cristal", "lobo_gelo", "golem_vulcao", "sombra_coracao"]
			if _inv.consultar(recursos[_ilha_atual]) > _essencia_antes:
				print("PASS: Teste bosque %d - coletou %s atravessando a ponte" % [_ilha_atual, recursos[_ilha_atual]])
				_inimigo = _main.get_node("InimigosSystem").spawn_da_ilha(_ilha_atual, _player.global_position + Vector2(90, 0))
				if not _ok(_inimigo != null and _inimigo.tipo_id == tipos[_ilha_atual], "Teste bosque %d - inimigo proprio %s" % [_ilha_atual, tipos[_ilha_atual]]):
					return false
				_vida_antes = _player.vida
				_stage = 11
				_timer = 0.0
				return false
			if _timer > 15.0:
				_falha("Nao coletou recurso da ilha %d" % _ilha_atual)
			return false
		11:
			# Inimigo persegue/ataca (golem cospe de longe); matar dropa.
			if _player.vida < _vida_antes or _timer > 6.0:
				if not _ok(_player.vida < _vida_antes, "Teste bosque %d - inimigo persegue e ataca" % _ilha_atual):
					return false
				var drop_id = _inimigo.definicao.drop.keys()[0]
				# Mochila de 5 slots: libera espaco pro drop, como jogador.
				while not _inv.pode_pegar(drop_id):
					var liberou = false
					for tipo in _inv.tipos_na_mochila():
						if tipo != drop_id and tipo != "essencia":
							_inv.jogar_fora(tipo, _inv.consultar(tipo), _player.global_position)
							liberou = true
							break
					if not liberou:
						break
				var drop_antes = _inv.consultar(drop_id)
				_inimigo.receber_dano(9999)
				_stage = 12
				_timer = 0.0
				_essencia_antes = drop_antes
				_vida_antes = 0
				# guarda drop_id no nome do estagio via meta do main
				_main.set_meta("drop_id", drop_id)
				return false
			return false
		12:
			var drop_id = str(_main.get_meta("drop_id"))
			# Drop cai no chao: anda ate ele e a auto-coleta pega (ate 6s).
			if _inv.consultar(drop_id) <= _essencia_antes and _timer < 6.0:
				for item in get_nodes_in_group("itens_chao"):
					if item.get("item_id") == drop_id:
						_player.global_position = item.global_position
						break
				return false
			if not _ok(_inv.consultar(drop_id) > _essencia_antes, "Teste bosque %d - inimigo dropou %s" % [_ilha_atual, drop_id]):
				return false
			_player.vida = _player.vida_maxima
			_ilha_atual += 1
			if _ilha_atual <= 5:
				_stage = 9
				_timer = 0.0
			else:
				_stage = 13
				_timer = 0.0
		13:
			# Save/reabrir sem duplicar + Novo jogo zera tudo.
			var save = _main.get_node("SaveSystem")
			save.salvar()
			var madeira = _inv.consultar("wood")
			var robos_antes = _main.get_node("OficinaSystem").guardioes().size()
			_inv.limpar()
			if not _ok(save.carregar(), "Teste final - save carrega"):
				return false
			_stage = 14
			_timer = 0.0
			_essencia_antes = madeira
			_vida_antes = robos_antes
		14:
			if _timer < 0.8:
				return false
			var equip = _main.get_node("EquipamentosSystem")
			if not _ok(_inv.consultar("wood") == _essencia_antes and _main.get_node("OficinaSystem").guardioes().size() == _vida_antes and equip.equipado_id("arma") == "arco" and _main.get_node("HabilidadesSystem").tem("raiz1"), "Teste final - reabrir mantem inventario, Guardiao, equipamento e habilidade sem duplicar"):
				return false
			_main.get_node("SaveSystem").novo_jogo()
			_stage = 15
			_timer = 0.0
		15:
			if _timer < 0.8:
				return false
			var guardioes_restantes = get_nodes_in_group("workers").filter(func(w): return not w.is_queued_for_deletion()).size()
			var construcoes = _main.get_children().filter(func(c): return (c.get("building_id") != null) and not c.is_queued_for_deletion()).size()
			if not _ok(_inv.consultar("wood") <= 2 and guardioes_restantes == 0 and construcoes == 0 and _main.get_node("EquipamentosSystem").equipado_id("arma") == "", "Teste final - Novo jogo zera tudo e volta so com o Espirito"):
				return false
			print("=== TODOS OS TESTES DO JOGO COMPLETO PASSARAM ===")
			quit(0)
			return true
	return false
