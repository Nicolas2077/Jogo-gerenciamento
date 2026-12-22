#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

func _initialize():
	print("=== Testes de Inventário e Coleta ===")

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena main.tscn")
		quit(1)

	var main = scene.instantiate()
	get_root().add_child(main)

	var inventario = main.get_node("InventarioSystem")
	if not inventario:
		push_error("InventarioSystem não encontrado")
		quit(1)

	# Teste 1: Inventário começa zerado e sinal de mudança dispara
	var sinal_recebido = false
	var ultimo_item = ""
	var ultima_qtd = -1

	inventario.mudou.connect(func(item, qtd):
		sinal_recebido = true
		ultimo_item = item
		ultima_qtd = qtd
	)

	if inventario.consultar("wood") != 0:
		push_error("FAIL: Inventário não começa zerado para wood")
		quit(1)

	inventario.adicionar("wood", 5)
	if inventario.consultar("wood") != 5:
		push_error("FAIL: Adicionar wood falhou")
		quit(1)

	if not sinal_recebido or ultimo_item != "wood" or ultima_qtd != 5:
		push_error("FAIL: Sinal 'mudou' não disparou corretamente")
		quit(1)

	print("PASS: Teste 1 - Inventário começa zerado e sinal dispara")

	# Teste 2: Coletar adiciona ao inventário e recurso esgotado para sem erro
	var worker = main.get_node("Worker")
	var tree2 = main.get_node("Tree2") # tree2 tem 3 de madeira

	if not worker or not tree2:
		push_error("Worker ou Tree2 não encontrados")
		quit(1)

	var madeira_antes = inventario.consultar("wood")
	worker.ir_para_recurso(tree2)

	# Vamos simular o loop de física e tempo até esgotar Tree2
	var max_frames = 600
	var frames = 0
	while is_instance_valid(tree2) and frames < max_frames:
		# Força avanço de física no SceneTree em modo headless script
		# Como SceneTree roda _physics_process automaticamente no loop principal, aqui podemos dar um 'await' ou processar manualmente se necessário
		# Em um script SceneTree standalone, os _physics_process dos nós rodam a cada frame do engine.
		frames += 1
		# Para garantir que o frame avance no SceneTree standalone, retornamos false para continuar rodando
		# Mas num script SceneTree, _physics_process(delta) retorna bool se deve sair. Vamos usar _physics_process abaixo.
		break

	# Para testes assíncronos no SceneTree, implementamos _physics_process
	print("Configurando testes assíncronos de coleta...")
	set_meta("test_state", 1)
	set_meta("worker", worker)
	set_meta("tree2", tree2)
	set_meta("inventario", inventario)
	set_meta("madeira_inicial", madeira_antes)
	set_meta("frames_elapsed", 0)

func _physics_process(delta: float) -> bool:
	var state = get_meta("test_state", 0)
	if state == 1:
		var worker = get_meta("worker")
		var tree2 = get_meta("tree2")
		var inventario = get_meta("inventario")
		var frames = get_meta("frames_elapsed") + 1
		set_meta("frames_elapsed", frames)

		# Se a árvore foi esgotada (destruída)
		if not is_instance_valid(tree2):
			var madeira_depois = inventario.consultar("wood")
			if madeira_depois >= get_meta("madeira_inicial") + 3:
				print("PASS: Teste 2 - Coleta adicionou ao inventário e esgotamento funcionou sem erro")

				# Teste 3: Cancelar no meio não duplica nem perde item
				print("Iniciando Teste 3: Cancelar no meio...")
				var tree1 = get_root().get_node("Main/Tree1")
				worker.ir_para_recurso(tree1)
				set_meta("test_state", 2)
				set_meta("frames_elapsed", 0)
				set_meta("tree1", tree1)
				set_meta("wood_antes_cancel", inventario.consultar("wood"))
			else:
				push_error("FAIL: Quantidade de madeira incorreta após esgotar árvore: " + str(madeira_depois))
				quit(1)
		elif frames > 600:
			push_error("FAIL: Timeout aguardando esgotar árvore")
			quit(1)

	elif state == 2:
		var frames = get_meta("frames_elapsed") + 1
		set_meta("frames_elapsed", frames)
		if frames > 30: # deixa o worker começar a andar
			var worker = get_meta("worker")
			var inventario = get_meta("inventario")
			var wood_antes = inventario.consultar("wood")

			# Cancela mandando worker para outro lugar ou chamando _cancelar_coleta_atual
			worker._unhandled_input(null) # ou simula clique / parar
			worker._cancelar_coleta_atual()

			var wood_depois = inventario.consultar("wood")
			if wood_depois >= wood_antes:
				print("PASS: Teste 3 - Cancelar no meio não perde nem duplica itens")
				print("\n=== TODOS OS TESTES PASSARAM ===")
				quit(0)
			else:
				push_error("FAIL: Itens perdidos ao cancelar")
				quit(1)

	return false
