#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario
var _ferramenta_sys = null
var _construcao_sys
var _main: Node
var _player: Node
var _test_stage: int = 0
var _awaiting_frame: bool = false
var _falhou: bool = false
var _msg_erro: String = ""

func _initialize():
	print("=== Testes de Ferramentas (com tempo real de coleta) ===")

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
	_ferramenta_sys = _main.get_node("FerramentaSystem")
	_construcao_sys = _main.get_node("ConstrucaoSystem")
	_player = _main.get_node("Player")

	if not _inventario or not _ferramenta_sys or not _construcao_sys or not _player:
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
			# Teste 1: Ferramentas existem nas definicoes com dados corretos
			if not _ferramenta_sys.definicoes.has("machadinha"):
				_falhou_com("Machadinha nao esta nas definicoes")
				return false
			if not _ferramenta_sys.definicoes.has("picareta"):
				_falhou_com("Picareta nao esta nas definicoes")
				return false
			var mach = _ferramenta_sys.definicoes["machadinha"]
			if mach.nome != "Machadinha de Pedra":
				_falhou_com("Nome da machadinha eh: " + mach.nome)
				return false
			if mach.tipo_recurso_afetado != "wood":
				_falhou_com("Machadinha deveria afetar madeira")
				return false
			var custo_mach = mach.custo
			if custo_mach.has("wood") == false or custo_mach["wood"] != 5:
				_falhou_com("Custo de madeira da machadinha incorreto: " + str(custo_mach))
				return false
			if custo_mach.has("stone") == false or custo_mach["stone"] != 2:
				_falhou_com("Custo de pedra da machadinha incorreto: " + str(custo_mach))
				return false
			var pic = _ferramenta_sys.definicoes["picareta"]
			if pic.tipo_recurso_afetado != "stone":
				_falhou_com("Picareta deveria afetar pedra")
				return false
			print("PASS: Teste 1 - Ferramentas tem dados corretos (nome, tipo, custo)")

			# Teste 2: Inicialmente nao tem nenhuma ferramenta
			if _ferramenta_sys.tem("machadinha"):
				_falhou_com("Nao deveria ter machadinha inicialmente")
				return false
			if _ferramenta_sys.tem("picareta"):
				_falhou_com("Nao deveria ter picareta inicialmente")
				return false
			print("PASS: Teste 2 - Nao tem ferramentas inicialmente")

			# Teste 3: Jogador coleta madeira SEM machadinha (tempo base = 1.0)
			_inventario.limpar()
			var tree = _main.get_node("Tree1")
			_player._iniciar_coleta(tree)
			var tempo_jogador_sem = _player._tempo_coleta_total
			var clima_teste = _main.get_node_or_null("ClimaSystem")
			var mult_estacao = clima_teste.mult_coleta() if clima_teste else 1.0
			_player._esta_coletando = false
			_player._alvo_coleta = null
			print("Tempo jogador madeira SEM machadinha: " + str(tempo_jogador_sem))
			if absf(tempo_jogador_sem - 1.0 / mult_estacao) > 0.001:
				_falhou_com("Tempo jogador sem machadinha deveria ser 1.0, esta: " + str(tempo_jogador_sem))
				return false
			print("PASS: Teste 3 - Jogador coleta madeira em 1.0s sem ferramenta")

			# Teste 4: Guardiao Coletor coleta madeira SEM machadinha (papel Coletor: 1.0 x 0.6 = 0.6)
			var w1 = preload("res://scripts/core/worker.gd").new()
			w1.name = "GuardiaoTeste"
			w1.global_position = Vector2(1883, 1920)
			_main.add_child(w1)
			w1._alvo_recurso = tree
			w1._state = 1  # GOING_TO_RESOURCE
			w1._alvo_eh_fazenda = false
			w1._tempo_coleta = 0.0
			w1._on_chegou(w1)  # simula chegada ao recurso
			var tempo_worker_sem = w1._tempo_coleta_total
			print("Tempo worker madeira SEM machadinha: " + str(tempo_worker_sem))
			if absf(tempo_worker_sem - 0.6 / mult_estacao) > 0.001:
				_falhou_com("Tempo worker Coletor sem machadinha deveria ser 0.6, esta: " + str(tempo_worker_sem))
				return false
			print("PASS: Teste 4 - Guardiao Coletor coleta madeira em 0.6s sem ferramenta (papel Coletor)")

			# Teste 5: Comprar machadinha (5 wood + 2 stone)
			_inventario.limpar()
			_inventario.adicionar("wood", 10)
			_inventario.adicionar("stone", 10)
			if not _ferramenta_sys.pode_comprar("machadinha"):
				_falhou_com("Deveria poder comprar machadinha")
				return false
			if not _ferramenta_sys.comprar("machadinha"):
				_falhou_com("Falha ao comprar machadinha")
				return false
			var machadinha_no_chao = false
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "machadinha":
					machadinha_no_chao = true
					_inventario.pegar("machadinha", int(item.quantidade))
					item.queue_free()
			if not machadinha_no_chao or not _ferramenta_sys.tem("machadinha"):
				_falhou_com("Deveria cair no chao e ter machadinha apos pegar")
				return false
			if _inventario.consultar("wood") != 5:
				_falhou_com("Wood deveria ser 5 apos comprar machadinha, esta: " + str(_inventario.consultar("wood")))
				return false
			if _inventario.consultar("stone") != 8:
				_falhou_com("Stone deveria ser 8 apos comprar machadinha, esta: " + str(_inventario.consultar("stone")))
				return false
			print("PASS: Teste 5 - Comprar machadinha desconta recursos e marca como comprada")

			# Teste 6: Jogador coleta madeira COM machadinha (tempo = 0.5)
			_player._iniciar_coleta(tree)
			var tempo_jogador_com = _player._tempo_coleta_total
			_player._esta_coletando = false
			_player._alvo_coleta = null
			print("Tempo jogador madeira COM machadinha: " + str(tempo_jogador_com))
			if tempo_jogador_com >= tempo_jogador_sem:
				_falhou_com("Tempo jogador com machadinha (" + str(tempo_jogador_com) + ") nao e menor que sem (" + str(tempo_jogador_sem) + ")")
				return false
			if absf(tempo_jogador_com - 0.5 / mult_estacao) > 0.001:
				_falhou_com("Tempo jogador com machadinha deveria ser 0.5, esta: " + str(tempo_jogador_com))
				return false
			print("PASS: Teste 6 - Jogador coleta madeira mais rapido com machadinha: " + str(tempo_jogador_sem) + "s -> " + str(tempo_jogador_com) + "s")

			# Teste 7: Trabalhador Coletor coleta madeira COM machadinha (0.6 x 0.5 = 0.3)
			w1._alvo_recurso = tree
			w1._state = 1  # GOING_TO_RESOURCE (resetar apos coletar no teste 4)
			w1._alvo_eh_fazenda = false
			w1._tempo_coleta = 0.0
			w1._on_chegou(w1)  # simula chegada ao recurso
			var tempo_worker_com = w1._tempo_coleta_total
			print("Tempo worker madeira COM machadinha: " + str(tempo_worker_com))
			if tempo_worker_com >= tempo_worker_sem:
				_falhou_com("Tempo worker com machadinha (" + str(tempo_worker_com) + ") nao e menor que sem (" + str(tempo_worker_sem) + ")")
				return false
			if absf(tempo_worker_com - 0.3 / mult_estacao) > 0.001:
				_falhou_com("Tempo worker Coletor com machadinha deveria ser 0.3, esta: " + str(tempo_worker_com))
				return false
			print("PASS: Teste 7 - Trabalhador coleta madeira mais rapido com machadinha: " + str(tempo_worker_sem) + "s -> " + str(tempo_worker_com) + "s")

			# Teste 8: Jogador coleta pedra COM picareta
			# Precisa comprar picareta (2 wood + 5 stone)
			_inventario.limpar()
			_inventario.adicionar("wood", 10)
			_inventario.adicionar("stone", 10)
			if not _ferramenta_sys.comprar("picareta"):
				_falhou_com("Falha ao comprar picareta")
				return false
			for item in get_nodes_in_group("itens_chao"):
				if str(item.item_id) == "picareta":
					_inventario.pegar("picareta", int(item.quantidade))
					item.queue_free()
			if not _ferramenta_sys.tem("picareta"):
				_falhou_com("Deveria ter picareta apos comprar e pegar")
				return false
			var rock = _main.get_node("Rock1")
			_player._iniciar_coleta(rock)
			var tempo_jogador_pedra = _player._tempo_coleta_total
			_player._esta_coletando = false
			_player._alvo_coleta = null
			print("Tempo jogador pedra COM picareta: " + str(tempo_jogador_pedra))
			if absf(tempo_jogador_pedra - 0.75 / mult_estacao) > 0.001:
				_falhou_com("Tempo jogador pedra com picareta deveria ser 0.75, esta: " + str(tempo_jogador_pedra))
				return false
			print("PASS: Teste 8 - Jogador coleta pedra mais rapido com picareta: 1.5s -> " + str(tempo_jogador_pedra) + "s")

			# Teste 9: Trabalhador coleta pedra COM picareta
			w1._alvo_recurso = rock
			w1._state = 1  # GOING_TO_RESOURCE (resetar apos coletar no teste 7)
			w1._alvo_eh_fazenda = false
			w1._tempo_coleta = 0.0
			w1._on_chegou(w1)  # simula chegada ao recurso
			var tempo_worker_pedra = w1._tempo_coleta_total
			print("Tempo worker pedra COM picareta: " + str(tempo_worker_pedra))
			if absf(tempo_worker_pedra - 0.45 / mult_estacao) > 0.001:
				_falhou_com("Tempo worker Coletor pedra com picareta deveria ser 0.45 (0.75 x 0.6), esta: " + str(tempo_worker_pedra))
				return false
			print("PASS: Teste 9 - Trabalhador Coletor coleta pedra mais rapido com picareta: 1.5s -> " + str(tempo_worker_pedra) + "s")

			# Teste 10: Comprar sem recurso continua nao descontando
			_inventario.limpar()  # sem recursos
			var wood_antes = _inventario.consultar("wood")
			var stone_antes = _inventario.consultar("stone")
			if _ferramenta_sys.comprar("machadinha"):
				_falhou_com("Nao deveria conseguir comprar machadinha sem recursos (ja tem)")
				return false
			# ja tem machadinha, nao pode comprar de novo
			if _inventario.consultar("wood") != wood_antes or _inventario.consultar("stone") != stone_antes:
				_falhou_com("Recursos foram descontados indevidamente")
				return false
			print("PASS: Teste 10 - Comprar sem recurso/ja comprado nao desconta")

			# Teste 11: Save carrega ferramentas compradas
			_inventario.adicionar("machadinha", 1)
			_inventario.adicionar("picareta", 1)
			var save = _main.get_node("SaveSystem")
			save.salvar()
			_inventario.limpar()
			if not save.carregar():
				_falhou_com("Falha ao carregar save")
				return false
			if not _ferramenta_sys.tem("machadinha"):
				_falhou_com("Deveria ter machadinha apos carregar save")
				return false
			if not _ferramenta_sys.tem("picareta"):
				_falhou_com("Deveria ter picareta apos carregar save")
				return false
			print("PASS: Teste 11 - Save carrega ferramentas compradas")

			print("\n=== TODOS OS TESTES DE FERRAMENTAS PASSARAM ===")
			quit(0)
			return false

	return false
