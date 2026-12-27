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
	# Teste 1: Objetivo inicial eh coletar 20 madeira, progresso 0
	var obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T1: Nenhum objetivo ativo")
		return
	if obj["descricao"] != "Colete madeira":
		push_error("FAIL T1: Descricao inesperada: " + obj["descricao"])
		return
	if obj["progresso"] != 0:
		push_error("FAIL T1: Progresso inicial deveria ser 0, esta: " + str(obj["progresso"]))
		return
	if obj["necessario"] != 20:
		push_error("FAIL T1: Necessario deveria ser 20, esta: " + str(obj["necessario"]))
		return
	print("PASS: Teste 1 - Objetivo inicial: Colete madeira 0/20")

	# Teste 2: Simula coleta de madeira (adiciona ao inventario)
	_inventario.adicionar("wood", 7)
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj["progresso"] != 7:
		push_error("FAIL T2: Progresso deveria ser 7 apos adicionar madeira, esta: " + str(obj["progresso"]))
		return
	print("PASS: Teste 2 - Progresso sobe para 7/20 apos adicionar madeira")

	# Teste 3: Adiciona mais madeira ate completar (13 a mais = 20 total).
	# Dispara auto-complecao e avanca para o proximo objetivo (Casa).
	var madeira_antes = _inventario.consultar("wood")
	_inventario.adicionar("wood", 13)
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T3: Nao avancou para proximo objetivo")
		return
	if obj["descricao"] != "Construa uma Casa":
		push_error("FAIL T3: Proximo objetivo deveria ser Casa, esta: " + obj["descricao"])
		return
	print("PASS: Teste 3 - Objetivo madeira completou e avancou para: Construa uma Casa")

	# Teste 4: Recompensa da madeira paga (5 madeira). 20 coletados + 5 recompensa.
	var madeira_depois_madeira = _inventario.consultar("wood")
	if madeira_depois_madeira < madeira_antes + 5:
		push_error("FAIL T4: Recompensa de madeira nao paga. Antes: " + str(madeira_antes) + ", agora: " + str(madeira_depois_madeira))
		return
	print("PASS: Teste 4 - Recompensa da madeira paga (+5). Madeira: " + str(madeira_depois_madeira))

	# Teste 5: Constroi uma Casa. Como ja existem 2 trabalhadores iniciais,
	# o objetivo "Contrate um trabalhador" ja esta completo e e pulado:
	# avanca direto para "Construa uma Fazenda". As recompensas de Casa (+3 wood)
	# e de Contratado (+5 wood) sao pagas automaticamente.
	madeira_antes = _inventario.consultar("wood")
	_construcao_sys.emit_signal("construcao_criada", "casa", Vector2(500, 500))
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T5: Nao avancou apos construir casa")
		return
	if obj["descricao"] != "Construa uma Fazenda":
		push_error("FAIL T5: Proximo objetivo deveria ser Fazenda (Contrate ja concluido), esta: " + obj["descricao"])
		return
	var madeira_depois_casa = _inventario.consultar("wood")
	if madeira_depois_casa != madeira_antes + 8:
		push_error("FAIL T5: Recompensas de Casa e Contratado nao pagas. Esperado +8, antes: " + str(madeira_antes) + ", depois: " + str(madeira_depois_casa))
		return
	print("PASS: Teste 5 - Casa construida, Contratado ja concluido (2 workers), avancou para: Construa uma Fazenda. Madeira: " + str(madeira_depois_casa))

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

	# Teste 7: Objetivo atual continua o mesmo apos load (Fazenda).
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T7: Nenhum objetivo apos load")
		return
	if obj["descricao"] != "Construa uma Fazenda":
		push_error("FAIL T7: Objetivo deveria continuar Fazenda, esta: " + obj["descricao"])
		return
	print("PASS: Teste 7 - Objetivo apos load: " + obj["descricao"] + " (" + str(obj["progresso"]) + "/" + str(obj["necessario"]) + ")")

	# Teste 8: Novo jogo zera objetivos junto com o resto.
	_inventario.limpar()
	_objetivo_sys.zerar()
	obj = _objetivo_sys.obter_objetivo_atual()
	if obj.is_empty():
		push_error("FAIL T8: Nenhum objetivo apos zerar")
		return
	if obj["descricao"] != "Colete madeira":
		push_error("FAIL T8: Após zerar, objetivo deveria ser Colete madeira, esta: " + obj["descricao"])
		return
	if obj["progresso"] != 0:
		push_error("FAIL T8: Progresso apos zerar deveria ser 0, esta: " + str(obj["progresso"]))
		return
	print("PASS: Teste 8 - Novo jogo zera objetivos: Colete madeira 0/20")

	print("\n=== TODOS OS TESTES DE OBJETIVOS PASSARAM ===")
