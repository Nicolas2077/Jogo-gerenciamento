#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario
var _construcao_sys
var _main: Node
var _test_stage: int = 0
var _awaiting_frame: bool = false
var _tempo_acumulado: float = 0.0
var fazenda = null
var fazenda2 = null
var _falhou: bool = false
var _msg_erro: String = ""

func _initialize():
	print("=== Testes de Fazenda e Comida ===")

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena")
		quit(1)

	_main = scene.instantiate()
	if not _main:
		push_error("Falha ao instanciar cena principal")
		quit(1)

	get_root().add_child(_main)

	_inventario = _main.get_node("InventarioSystem")
	_construcao_sys = _main.get_node("ConstrucaoSystem")

	if not _inventario or not _construcao_sys:
		push_error("FAIL: Sistemas nao encontrados")
		quit(1)

	_test_stage = 1
	_awaiting_frame = true

func _falhou_com(msg: String):
	_falhou = true
	_msg_erro = msg
	print("FAIL: " + msg)

func _process(delta: float) -> bool:
	if _falhou:
		quit(1)
		return false

	if _awaiting_frame:
		_awaiting_frame = false
		if _test_stage == 1:
			# Teste 1: Fazenda existe nos building_definitions com dados corretos
			if not _construcao_sys.building_definitions.has("fazenda"):
				_falhou_com("Fazenda nao esta em building_definitions")
				return false
			var def = _construcao_sys.building_definitions["fazenda"]
			if def.nome != "Horta da Clareira":
				_falhou_com("Nome da fazenda eh: " + def.nome)
				return false
			if def.descricao == "":
				_falhou_com("Descricao da fazenda esta vazia")
				return false
			if def.efeito == "":
				_falhou_com("Efeito da fazenda esta vazio")
				return false
			if def.custo.has("wood") == false or def.custo["wood"] != 8:
				_falhou_com("Custo de madeira da fazenda incorreto: " + str(def.custo))
				return false
			if def.custo.has("stone") == false or def.custo["stone"] != 4:
				_falhou_com("Custo de pedra da fazenda incorreto: " + str(def.custo))
				return false
			print("PASS: Teste 1 - Fazenda tem dados corretos (nome, descricao, efeito, custo)")

			# Teste 2: Painel de info mostra nome, descricao, custo e efeito da Fazenda
			var hud = _main.get_node("HUD")
			if not hud:
				_falhou_com("HUD nao encontrado")
				return false
			hud._mostrar_info_panel("fazenda")
			var info_panel = hud.get_node_or_null("InfoPanel")
			if not info_panel or not info_panel.visible:
				_falhou_com("Painel de info nao foi exibido")
				return false
			var nome_label = hud.get_node_or_null("InfoPanel/NomeLabel")
			var desc_label = hud.get_node_or_null("InfoPanel/DescricaoLabel")
			var custo_label = hud.get_node_or_null("InfoPanel/CustoLabel")
			var efeito_label = hud.get_node_or_null("InfoPanel/EfeitoLabel")
			if not nome_label or nome_label.text != "Horta da Clareira":
				_falhou_com("NomeLabel nao mostra Horta: " + (nome_label.text if nome_label else "null"))
				return false
			if not desc_label or desc_label.text == "":
				_falhou_com("DescricaoLabel esta vazia")
				return false
			if not custo_label or custo_label.text == "":
				_falhou_com("CustoLabel esta vazio")
				return false
			if not efeito_label or efeito_label.text == "":
				_falhou_com("EfeitoLabel esta vazio")
				return false
			print("PASS: Teste 2 - Painel de info mostra nome, descricao, custo e efeito da Fazenda")
			hud._esconder_info_panel()

			# Teste 3: Criar fazenda e verificar estagio inicial
			var fazenda_script = preload("res://scripts/core/fazenda.gd")
			fazenda = fazenda_script.new()
			fazenda.building_id = "fazenda"
			fazenda.tempo_crescimento = 0.5
			fazenda.comida_por_colheita = 1
			_main.add_child(fazenda)
			fazenda.global_position = Vector2(1833, 2046)

			_test_stage = 3
			_awaiting_frame = true
			_tempo_acumulado = 0.0
			return false

	if _test_stage == 3:
		if not is_instance_valid(fazenda):
			_falhou_com("Fazenda nao e mais valida")
			return false
		if fazenda._estagio != 0:
			_falhou_com("Fazenda deveria comecar no estagio 0, esta em: " + str(fazenda._estagio))
			return false
		print("PASS: Teste 3 - Fazenda comeca no estagio 0 (terra)")
		_test_stage = 4
		_tempo_acumulado = 0.0
		return false

	if _test_stage == 4:
		_tempo_acumulado += delta
		if _tempo_acumulado >= 1.6:  # 3 estagios * 0.5s cada
			_tempo_acumulado = 0.0
			if fazenda._estagio != 3:
				_falhou_com("Fazenda nao chegou ao estagio 3 (pronta), esta em: " + str(fazenda._estagio))
				return false
			if not fazenda.esta_pronta():
				_falhou_com("Fazenda deveria estar pronta")
				return false
			print("PASS: Teste 4 - Fazenda cresceu pelos estagios ate ficar pronta")
			_test_stage = 5
			return false
		return false

	if _test_stage == 5:
		# Teste 5: Colher fazenda pronta retorna comida
		var comida_qtd = fazenda.colher()
		if comida_qtd != 1:
			_falhou_com("Colheita da fazenda retornou " + str(comida_qtd) + " (esperado 1)")
			return false
		if fazenda._estagio != 0:
			_falhou_com("Fazenda nao voltou ao estagio 0 apos colheita, esta em: " + str(fazenda._estagio))
			return false
		print("PASS: Teste 5 - Colher fazenda pronta retorna comida e volta ao estagio 0")

		# Teste 6: Colher fazenda que nao esta pronta retorna 0
		comida_qtd = fazenda.colher()
		if comida_qtd != 0:
			_falhou_com("Colheita de fazenda nao pronta retornou " + str(comida_qtd) + " (esperado 0)")
			return false
		print("PASS: Teste 6 - Colher fazenda nao pronta retorna 0")

		# Teste 7: Comida eh armazenada no inventario
		_inventario.limpar()
		_inventario.adicionar("comida", 5)
		if _inventario.consultar("comida") != 5:
			_falhou_com("Comida no inventario nao eh 5: " + str(_inventario.consultar("comida")))
			return false
		print("PASS: Teste 7 - Comida eh armazenada no inventario")

		# Teste 8: Worker encontra fazenda pronta como alvo de coleta
		var fazenda_script = preload("res://scripts/core/fazenda.gd")
		fazenda2 = fazenda_script.new()
		fazenda2.building_id = "fazenda"
		fazenda2.tempo_crescimento = 0.1
		fazenda2.comida_por_colheita = 1
		_main.add_child(fazenda2)
		fazenda2.global_position = Vector2(1895, 1920)  # ao lado do Guardiao de teste

		_test_stage = 8
		_awaiting_frame = true
		_tempo_acumulado = 0.0
		return false

	if _test_stage == 8:
		_tempo_acumulado += delta
		if _tempo_acumulado >= 0.5:
			_tempo_acumulado = 0.0
			if not fazenda2.esta_pronta():
				_falhou_com("Fazenda2 deveria estar pronta para o teste do worker")
				return false

			# Guardiao procura recurso e deveria encontrar a Horta
			var w1 = preload("res://scripts/core/worker.gd").new()
			w1.name = "GuardiaoTeste"
			w1.global_position = Vector2(1883, 1920)
			_main.add_child(w1)
			w1._procurar_recurso()
			if w1._alvo_recurso == null:
				_falhou_com("Worker nao encontrou fazenda como alvo")
				return false
			if not w1._alvo_eh_fazenda:
				_falhou_com("Worker._alvo_eh_fazenda deveria ser true")
				return false
			print("PASS: Teste 8 - Guardiao considera Horta pronta como alvo de coleta")

			w1._alvo_recurso = null
			w1._alvo_eh_fazenda = false

			fazenda2.queue_free()
			fazenda.queue_free()

			# Teste 9: Fazenda construida pelo caminho real do jogo (modo de
			# construcao + posicionar) nasce com o script da Fazenda, nao o
			# generico. Sem isto ela nunca cresce/colhe e worker/save quebram.
			_inventario.limpar()
			_inventario.adicionar("wood", 20)
			_inventario.adicionar("stone", 20)
			_construcao_sys.iniciar_modo_construcao("fazenda")
			for x in range(128, 1152, 64):
				for y in range(128, 640, 64):
					if _construcao_sys.modo_construcao_ativo == "":
						break
					_construcao_sys._fantasma.global_position = Vector2(x, y)
					_construcao_sys._tentar_construir()
				if _construcao_sys.modo_construcao_ativo == "":
					break
			var fazenda_real = null
			for c in _main.get_children():
				if (c.get("building_id") != null) and c.building_id == "fazenda" and not c.is_queued_for_deletion():
					fazenda_real = c
			if fazenda_real == null:
				_falhou_com("Fazenda nao foi construida pelo caminho real")
				return false
			if not fazenda_real.has_method("esta_pronta") or not fazenda_real.has_method("colher"):
				_falhou_com("Fazenda construida sem esta_pronta/colher (script generico?)")
				return false
			if fazenda_real.get_node_or_null("BuildingVisual") == null:
				_falhou_com("Fazenda construida sem visual nomeado BuildingVisual")
				return false
			print("PASS: Teste 9 - Fazenda construida pelo jogo cresce e colhe")

			# Teste 10: Fazenda pronta tem prioridade sobre arvore/pedra
			# mais perto. Sem isto comida nunca gera: recurso renasce e
			# o trabalhador sempre escolhe o mais perto.
			fazenda_real._estagio = 3
			var w1b = _main.get_node("GuardiaoTeste")
			w1b._alvo_recurso = null
			w1b._alvo_eh_fazenda = false
			w1b._procurar_recurso()
			if not w1b._alvo_eh_fazenda:
				_falhou_com("Worker deveria priorizar Fazenda pronta sobre recurso mais perto")
				return false
			print("PASS: Teste 10 - Guardiao prioriza Horta pronta e colhe Comida")
			fazenda_real.queue_free()
			_inventario.limpar()

			print("\n=== TODOS OS TESTES DE FAZENDA E COMIDA PASSARAM ===")
			quit(0)
			return false
		return false

	return false
