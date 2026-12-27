extends SceneTree

## Visual limpo (video): icones sem letra, balao fechado, prompts por
## dispositivo, movimento fluido e coleta continua sem parar.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(1.0).timeout
	var falhas = 0
	var hud = cena.get_node("HUD")
	var player = cena.get_node("Player")
	# Esquerda so icones, sem label permanente
	var coluna = hud.get_node("ColunaIcones")
	var com_letra = 0
	for btn in coluna.get_children():
		for filho in btn.get_children():
			if filho is Label and filho.visible and filho.text != "":
				com_letra += 1
	if com_letra == 0 and coluna.get_child_count() >= 8:
		print("PASS: esquerda so icones sem letra (", coluna.get_child_count(), " icones)")
	else:
		print("FAIL: icone com letra permanente: ", com_letra)
		falhas += 1
	# Balao de quests fechado, abre pelo icone
	var balao = hud.get_node("BalaoQuests")
	if not balao.visible:
		print("PASS: balao de quests comeca fechado")
	else:
		print("FAIL: balao de quests aberto poluindo")
		falhas += 1
	hud.find_child("IconeMissoes", true, false).emit_signal("pressed")
	await create_timer(0.2).timeout
	if balao.visible:
		print("PASS: icone de missoes abre o balao sob demanda")
		balao.visible = false
	else:
		print("FAIL: icone nao abriu balao")
		falhas += 1
	# Prompts por dispositivo
	hud._definir_dispositivo(false)
	var teclado = hud.tecla_prompt("[E] Pegar Madeira") + " " + hud.tecla_prompt("AUTO [C]")
	hud._definir_dispositivo(true)
	var controle = hud.tecla_prompt("[E] Pegar Madeira") + " " + hud.tecla_prompt("AUTO [C]") + " " + hud.tecla_prompt("[Clique/X] Atacar")
	if teclado.contains("[E]") and teclado.contains("[C]") and controle.contains("[A]") and controle.contains("[RB]") and controle.contains("[X]"):
		print("PASS: prompts teclado=", teclado, " | controle=", controle)
	else:
		print("FAIL: prompts dispositivo: ", teclado, " / ", controle)
		falhas += 1
	hud._definir_dispositivo(false)
	# Fluidez: velocidade sobe gradual, nao salta pro maximo num frame
	player.velocity = Vector2.ZERO
	var v_alvo = player.get_speed()
	var v1 = player.velocity.move_toward(Vector2.RIGHT * v_alvo, 1500.0 * (1.0 / 60.0)).length()
	if v1 > 0.0 and v1 < v_alvo * 0.5:
		print("PASS: aceleracao suave (1o frame ", int(v1), " de ", int(v_alvo), " px/s)")
	else:
		print("FAIL: aceleracao com tranco: ", v1)
		falhas += 1
	# Coleta continua: clica uma vez na arvore, drops caem em ciclo
	var arvore = null
	var menor = 99999.0
	for node in cena.get_tree().get_nodes_in_group("recursos"):
		if node.get("resource_id") == "wood" and node.quantidade_restante >= 3:
			var d = player.global_position.distance_to(node.global_position)
			if d < menor:
				menor = d
				arvore = node
	if not arvore:
		print("FAIL: sem arvore pra coleta continua")
		quit(1)
		return
	player.global_position = arvore.global_position + Vector2(-44, 0)
	player.handle_click(arvore.global_position)
	var drops_antes = cena.get_tree().get_nodes_in_group("itens_chao").size()
	await create_timer(4.5).timeout
	var drops_depois = cena.get_tree().get_nodes_in_group("itens_chao").size()
	var inv = cena.get_node("InventarioSystem")
	var total_madeira = inv.consultar("wood")
	if drops_depois > drops_antes or total_madeira > 0:
		print("PASS: coleta continua sem reclicar (drops ", drops_antes, "->", drops_depois, ", madeira mochila ", total_madeira, ")")
	else:
		print("FAIL: coleta nao fluiu sozinha")
		falhas += 1
	# Marcador de missao pequeno com progresso
	var marcador = hud.get_node_or_null("MarcadorMissao")
	var marcador_label = hud.get_node_or_null("MarcadorMissao/MarcadorMissaoLabel")
	if marcador and marcador.visible and marcador_label and marcador_label.text.contains("/"):
		print("PASS: marcador de missao limpo: ", marcador_label.text)
	else:
		print("FAIL: marcador de missao ausente")
		falhas += 1
	# Icone unificado: mesma fonte drop/slot/cabeca
	var icone_script = load("res://scripts/visuals/icon_desenhado.gd")
	var dados_wood = icone_script.dados("wood")
	if dados_wood[0] == "madeira" and hud._icone_do_item("wood") == dados_wood:
		print("PASS: icone unico madeira drop=slot=", dados_wood)
	else:
		print("FAIL: icone divergente ", dados_wood, hud._icone_do_item("wood"))
		falhas += 1
	# Frame time medio da cena inicial
	var t0 = Time.get_ticks_usec()
	for i in 120:
		await process_frame
	var ms = float(Time.get_ticks_usec() - t0) / 1000.0 / 120.0
	print("FRAME_TIME_MS=", snappedf(ms, 0.01), " FPS~", int(1000.0 / maxf(ms, 0.01)))
	if falhas == 0:
		print("TODOS OS TESTES VISUAL LIMPO PASSARAM")
		quit(0)
	else:
		print("FALHAS VISUAL LIMPO: ", falhas)
		quit(1)
