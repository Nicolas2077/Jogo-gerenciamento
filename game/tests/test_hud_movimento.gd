extends SceneTree

## Regressao: HUD inteira na tela e movimento respondendo mesmo com
## cache de classes antigo (sem depender de class_name) e foco em botao.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.8).timeout
	var falhas = 0
	var vp = root.get_visible_rect().size
	print("Viewport: ", vp)
	# HUD: painel lateral escondido, aba puxa, botoes da categoria na tela
	var painel = cena.get_node_or_null("HUD/BuildPanel")
	var grade = cena.get_node_or_null("HUD/BuildPanel/BuildButtons")
	var aba = cena.get_node_or_null("HUD/AbaConstruirButton")
	if not painel or not grade or not aba:
		print("FAIL: painel lateral/aba nao encontrados")
		falhas += 1
	else:
		if painel.visible:
			print("FAIL: painel lateral comeca aberto jogando botoes na tela")
			falhas += 1
		else:
			print("PASS: painel lateral escondido, aba visivel")
		aba.emit_signal("pressed")
		await create_timer(0.3).timeout
		var r = painel.get_global_rect()
		if not painel.visible or r.position.x < vp.x * 0.5 or r.end.x > vp.x + 1 or r.end.y > vp.y + 1:
			print("FAIL: painel lateral fora do lugar: ", r)
			falhas += 1
		else:
			print("PASS: painel lateral aberto a direita e dentro da tela: ", r)
		var fora = 0
		var total = 0
		for btn in grade.get_children():
			if btn is Button and btn.visible:
				total += 1
				var br = btn.get_global_rect()
				if br.position.x < 0 or br.position.y < 0 or br.end.x > vp.x + 1 or br.end.y > vp.y + 1:
					fora += 1
		if fora > 0 or total == 0:
			print("FAIL: botoes visiveis fora da tela: ", fora, " de ", total)
			falhas += 1
		else:
			print("PASS: botoes da categoria dentro da tela: ", total)
	for nome in ["CristalLabel", "PeriodoLabel", "Background"]:
		var n = cena.get_node_or_null("HUD/" + nome)
		if not n:
			print("FAIL: HUD sem ", nome)
			falhas += 1
		else:
			var nr = n.get_global_rect()
			if nr.end.x > vp.x + 1:
				print("FAIL: ", nome, " cortado a direita: ", nr)
				falhas += 1
			else:
				print("PASS: ", nome, " dentro da tela: ", nr)
	# Input real configurado no project.godot: WASD fisico + setas + analogico
	var esperado = {"move_left": 65, "move_right": 68, "move_up": 87, "move_down": 83}
	for acao in esperado:
		var tem_tecla = false
		var tem_analogico = false
		for ev in InputMap.action_get_events(acao):
			if ev is InputEventKey and ev.physical_keycode == esperado[acao]:
				tem_tecla = true
			if ev is InputEventJoypadMotion:
				tem_analogico = true
		if not tem_tecla or not tem_analogico:
			print("FAIL: ", acao, " sem tecla fisica/analogico")
			falhas += 1
		else:
			print("PASS: ", acao, " com WASD fisico e analogico")
	# Movimento com foco preso num botao da HUD (teclado nao pode ser roubado)
	var player = cena.get_node_or_null("Player")
	if not player or not player.has_method("handle_click"):
		print("FAIL: Player sem script (nao anda)")
		falhas += 1
	else:
		var casa_btn = cena.get_node_or_null("HUD/BuildPanel/BuildButtons/CasaButton")
		if casa_btn:
			casa_btn.grab_focus()
		var inicio = player.global_position
		var tecla = InputEventKey.new()
		tecla.physical_keycode = KEY_D
		tecla.pressed = true
		Input.parse_input_event(tecla)
		await create_timer(0.6).timeout
		var tecla_solta = InputEventKey.new()
		tecla_solta.physical_keycode = KEY_D
		tecla_solta.pressed = false
		Input.parse_input_event(tecla_solta)
		var andou = player.global_position.distance_to(inicio)
		if andou < 40.0:
			print("FAIL: WASD nao moveu com foco em botao, andou ", andou)
			falhas += 1
		else:
			print("PASS: WASD moveu ", andou, "px mesmo com foco em botao")
		# Clique no chao tambem anda
		var inicio2 = player.global_position
		player.handle_click(inicio2 + Vector2(-260, 0))
		await create_timer(1.2).timeout
		var andou2 = player.global_position.distance_to(inicio2)
		if andou2 < 40.0:
			print("FAIL: clique nao moveu, andou ", andou2)
			falhas += 1
		else:
			print("PASS: clique moveu ", andou2, "px")
	if falhas == 0:
		print("=== TODOS OS TESTES DE HUD E MOVIMENTO PASSARAM ===")
	else:
		print("=== FALHAS: ", falhas, " ===")
	quit(1 if falhas > 0 else 0)
