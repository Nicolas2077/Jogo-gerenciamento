#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

var _inventario: InventarioSystem
var _ferramenta_sys = null
var _construcao_sys: ConstrucaoSystem
var _main: Node
var _test_stage: int = 0
var _awaiting_frame: bool = false
var _falhou: bool = false
var _msg_erro: String = ""

func _initialize():
	print("=== Testes de Ferramentas ===")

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

	if not _inventario or not _ferramenta_sys or not _construcao_sys:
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
			if mach.nome != "Machadinha":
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

			# Teste 3: Comprar machadinha (precisa de 5 wood + 2 stone)
			_inventario.limpar()
			_inventario.adicionar("wood", 10)
			_inventario.adicionar("stone", 10)
			if not _ferramenta_sys.pode_comprar("machadinha"):
				_falhou_com("Deveria poder comprar machadinha")
				return false
			if not _ferramenta_sys.comprar("machadinha"):
				_falhou_com("Falha ao comprar machadinha")
				return false
			if not _ferramenta_sys.tem("machadinha"):
				_falhou_com("Deveria ter machadinha apos comprar")
				return false
			# Verifica desconto de recursos
			if _inventario.consultar("wood") != 5:
				_falhou_com("Wood deveria ser 5 apos comprar machadinha, esta: " + str(_inventario.consultar("wood")))
				return false
			if _inventario.consultar("stone") != 8:
				_falhou_com("Stone deveria ser 8 apos comprar machadinha, esta: " + str(_inventario.consultar("stone")))
				return false
			print("PASS: Teste 3 - Comprar machadinha desconta recursos e marca como comprada")

			# Teste 4: Nao pode comprar machadinha duas vezes
			if _ferramenta_sys.pode_comprar("machadinha"):
				_falhou_com("Nao deveria poder comprar machadinha duas vezes")
				return false
			print("PASS: Teste 4 - Nao pode comprar ferramenta ja comprada")

			# Teste 5: Nao pode comprar picareta sem recursos suficientes
			_inventario.limpar()
			_inventario.adicionar("wood", 1)
			_inventario.adicionar("stone", 1)
			if _ferramenta_sys.pode_comprar("picareta"):
				_falhou_com("Nao deveria poder comprar picareta com poucos recursos")
				return false
			if _ferramenta_sys.comprar("picareta"):
				_falhou_com("Falhou: comprou picareta sem recursos")
				return false
			if _ferramenta_sys.tem("picareta"):
				_falhou_com("Nao deveria ter picareta")
				return false
			print("PASS: Teste 5 - Nao pode comprar picareta sem recursos suficientes")

			# Teste 6: Bonus de velocidade da ferramenta
			_inventario.limpar()
			_inventario.adicionar("wood", 10)
			_inventario.adicionar("stone", 10)
			_ferramenta_sys.comprar("machadinha")
			var mult_mach = _ferramenta_sys.bonus_multiplicador("wood")
			if mult_mach != 0.5:
				_falhou_com("Bonus da machadinha para madeira deveria ser 0.5, esta: " + str(mult_mach))
				return false
			var mult_sem = _ferramenta_sys.bonus_multiplicador("stone")
			if mult_sem != 1.0:
				_falhou_com("Bonus para pedra sem picareta deveria ser 1.0, esta: " + str(mult_sem))
				return false
			print("PASS: Teste 6 - Bonus de velocidade da ferramenta aplicado corretamente")

			# Teste 7: Comprar picareta com recursos suficientes
			if not _ferramenta_sys.comprar("picareta"):
				_falhou_com("Falha ao comprar picareta")
				return false
			if not _ferramenta_sys.tem("picareta"):
				_falhou_com("Deveria ter picareta apos comprar")
				return false
			var mult_pic = _ferramenta_sys.bonus_multiplicador("stone")
			if mult_pic != 0.5:
				_falhou_com("Bonus da picareta para pedra deveria ser 0.5, esta: " + str(mult_pic))
				return false
			print("PASS: Teste 7 - Comprar picareta e bonus para pedra")

			# Teste 8: Save carrega ferramenta (inv:machadinha=1)
			var save = _main.get_node("SaveSystem")
			save.salvar()
			# Simula carregamento: limpa e carrega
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
			print("PASS: Teste 8 - Save carrega ferramentas compradas")

			print("\n=== TODOS OS TESTES DE FERRAMENTAS PASSARAM ===")
			quit(0)
			return false

	return false
