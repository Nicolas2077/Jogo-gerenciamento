#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario = null
var _objetivo_sys = null
var _construcao_sys = null
var _save_sys = null
var _main = null
var _awaiting_frame = false

func _initialize():
	print("=== Testes de Objetivos ===")

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("FAIL: Falha ao carregar main.tscn")
		quit(1)

	_main = scene.instantiate()
	if not _main:
		push_error("FAIL: Falha ao instanciar cena principal")
		quit(1)

	get_root().add_child(_main)

	_inventario = _main.get_node("InventarioSystem")
	_objetivo_sys = _main.get_node("ObjetivoSystem")
	_construcao_sys = _main.get_node("ConstrucaoSystem")
	_save_sys = _main.get_node("SaveSystem")

	if not _inventario or not _objetivo_sys or not _construcao_sys or not _save_sys:
		push_error("FAIL: Sistemas nao encontrados")
		quit(1)

	_awaiting_frame = true

func _process(delta: float) -> bool:
	if _awaiting_frame:
		_awaiting_frame = false
		_rodar_todos_os_testes()
		quit(0)
		return false
	return false

func _rodar_todos_os_testes() -> void:
	# Teste 1: Objetivo inicial eh falar com a Ancia (Luma ao lado), depois madeira
	var obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T1: Nenhum objetivo ativo")
		return
	if not obj["descricao"].contains("Árvore Anciã"):
		push_error("FAIL T1: Descricao inesperada: " + obj["descricao"])
		return
	_inventario.adicionar("falou_ancia", 1)
	obj = _objetivo_sys.obter_objetivo_atual()
	if not obj["descricao"].contains("Colete madeira"):
		push_error("FAIL T1: Apos falar, objetivo deveria ser madeira: " + obj["descricao"])
		return
	if obj["progresso"] != 0 or obj["necessario"] != 20:
		push_error("FAIL T1: Madeira deveria comecar 0/20")
		return
	print("PASS: Teste 1 - Falar com a Ancia, depois Colete madeira 0/20")

	# Teste 2: Simula coleta de madeira (adiciona ao inventario)
	_inventario.adicionar("wood", 7)
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj["progresso"] != 7:
		push_error("FAIL T2: Progresso deveria ser 7 apos adicionar madeira, esta: " + str(obj["progresso"]))
		return
	print("PASS: Teste 2 - Progresso sobe para 7/20 apos adicionar madeira")

	# Teste 3: Adiciona mais madeira ate completar (13 a mais = 20 total).
	# Dispara auto-complecao e avanca para a Horta (Ninho so bem depois).
	var madeira_antes = _inventario.consultar("wood")
	_inventario.adicionar("wood", 13)
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T3: Nao avancou para proximo objetivo")
		return
	if obj["descricao"] != "Construa uma Horta da Clareira":
		push_error("FAIL T3: Proximo objetivo deveria ser Horta (sem Ninho/Celeiro no inicio), esta: " + obj["descricao"])
		return
	print("PASS: Teste 3 - Madeira completou e avancou para Horta, sem Ninho no inicio")

	# Teste 4: Recompensa da madeira paga (5 madeira). 20 coletados + 5 recompensa.
	var madeira_depois_madeira = _inventario.consultar("wood")
	if madeira_depois_madeira < madeira_antes + 5:
		push_error("FAIL T4: Recompensa de madeira nao paga. Antes: " + str(madeira_antes) + ", agora: " + str(madeira_depois_madeira))
		return
	print("PASS: Teste 4 - Recompensa da madeira paga (+5). Madeira: " + str(madeira_depois_madeira))

	# Teste 5: Objetivo atual e a Horta; Ninho e Celeiro nao sao
	# pedidos no inicio (Guardiao ainda nem existe).
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty() or obj["descricao"] != "Construa uma Horta da Clareira":
		push_error("FAIL T5: Objetivo deveria ser Horta no inicio")
		return
	print("PASS: Teste 5 - Inicio pede Horta, nao Ninho nem Celeiro")

	# Teste 5b: Horta -> juntar Comida -> queimar na Fogueira.
	_construcao_sys.emit_signal("construcao_criada", "fazenda", Vector2(1771, 2046))
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj["descricao"] != "Junte Comida da Horta ou da pesca":
		push_error("FAIL T5b: Objetivo deveria ser juntar Comida, esta: " + obj["descricao"])
		return
	_inventario.adicionar("comida", 5)
	obj = _objetivo_sys.obter_objetivo_atual()
	if not obj["descricao"].contains("Fogueira"):
		push_error("FAIL T5b: Objetivo deveria ser queimar Comida na Fogueira, esta: " + obj["descricao"])
		return
	_inventario.adicionar("comida_convertida", 3)
	obj = _objetivo_sys.obter_objetivo_atual()
	if not obj["descricao"].contains("Ponte de Raízes"):
		push_error("FAIL T5b: Apos converter, objetivo deveria ser a Ponte, esta: " + obj["descricao"])
		return
	print("PASS: Teste 5b - Horta, Comida e Fogueira guiam ate a Ponte de Raizes")

	# Teste 6: Save apos recompensas, limpa inventario, carrega. A recompensa
	# nao pode entrar de novo e o indice nao pode retroceder.
	var madeira_antes_save = _inventario.consultar("wood")
	_save_sys.salvar()
	_inventario.limpar()
	if not _save_sys.carregar():
		push_error("FAIL T6: Falha ao carregar save")
		return
	var madeira_depois_load = _inventario.consultar("wood")
	print(" Madeira antes do save: " + str(madeira_antes_save) + ", depois do load: " + str(madeira_depois_load))
	if madeira_depois_load != madeira_antes_save:
		push_error("FAIL T6: Load alterou a madeira (recompensa paga duas vezes?). Antes: " + str(madeira_antes_save) + ", depois: " + str(madeira_depois_load))
		return
	print("PASS: Teste 6 - Save/load nao paga recompensa de novo. Madeira mantida: " + str(madeira_depois_load))

	# Teste 7: Objetivo atual continua o mesmo apos load (Ponte).
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T7: Nenhum objetivo apos load")
		return
	if not obj["descricao"].contains("Ponte de Raízes"):
		push_error("FAIL T7: Objetivo deveria continuar Ponte, esta: " + obj["descricao"])
		return
	print("PASS: Teste 7 - Objetivo apos load: " + obj["descricao"] + " (" + str(obj["progresso"]) + "/" + str(obj["necessario"]) + ")")

	# Teste 8: Novo jogo zera objetivos junto com o resto.
	_inventario.limpar()
	_objetivo_sys.zerar()
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T8: Nenhum objetivo apos zerar")
		return
	if not obj["descricao"].contains("Árvore Anciã"):
		push_error("FAIL T8: Apos zerar, objetivo deveria ser falar com a Ancia, esta: " + obj["descricao"])
		return
	if obj["progresso"] != 0:
		push_error("FAIL T8: Progresso apos zerar deveria ser 0, esta: " + str(obj["progresso"]))
		return
	print("PASS: Teste 8 - Novo jogo zera objetivos: falar com a Ancia")

	# Teste 9: Reabrir o jogo do zero com save que ja passou do objetivo
	# da madeira e tem 25 de madeira NAO pode pagar a recompensa de novo.
	# (O Teste 6 nao pegava isto: na mesma sessao o estado ja estava
	# avancado; ao reabrir, o objetivo comeca no indice 0 e o inventario
	# do save disparava a conclusao antes de restaurar os objetivos.)
	_inventario.limpar()
	_objetivo_sys.carregar_estado({
		"indice_atual": 2,
		"progresso": 0,
		"recompensas_pagas": ["falar_ancia", "coletar_madeira"],
	})
	_inventario.adicionar("wood", 25)
	_save_sys.salvar()
	# Simula reabrir: objetivo volta ao estado inicial, inventario vazio.
	_inventario.limpar()
	_objetivo_sys.carregar_estado({
		"indice_atual": 0,
		"progresso": 0,
		"recompensas_pagas": [],
	})
	if not _save_sys.carregar():
		push_error("FAIL T9: Falha ao carregar save ao reabrir")
		return
	var madeira_reabrir = _inventario.consultar("wood")
	if madeira_reabrir != 25:
		push_error("FAIL T9: Reabrir repagou a recompensa. Esperado 25, esta: " + str(madeira_reabrir))
		return
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty() or obj["descricao"] != "Construa uma Horta da Clareira":
		push_error("FAIL T9: Objetivo apos reabrir deveria ser Horta")
		return
	print("PASS: Teste 9 - Reabrir com save nao repaga recompensa. Madeira: 25")

	print("\n=== TODOS OS TESTES DE OBJETIVOS PASSARAM ===")
