extends SceneTree

## Prova visual: mundo desenhado e HUD cabendo em 1280x720.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.8).timeout
	var falhas = 0
	var ground = cena.get_node_or_null("GroundVisual")
	if not ground or not ground.visible or ground.z_index >= 0:
		print("FAIL: GroundVisual invisivel ou sem z_index negativo")
		falhas += 1
	else:
		print("PASS: GroundVisual visivel atras do mundo")
	var arvores = 0
	for c in cena.get_children():
		if c.get("resource_id") == "wood":
			arvores += 1
			var vis = c.get_node_or_null("ResourceVisual")
			if not vis or not vis.visible:
				print("FAIL: arvore sem visual")
				falhas += 1
	if arvores < 5:
		print("FAIL: poucas arvores no mundo: ", arvores)
		falhas += 1
	else:
		print("PASS: arvores visiveis no mundo: ", arvores)
	var grade = cena.get_node_or_null("HUD/BuildPanel/BuildButtons")
	if not grade or not (grade is GridContainer) or grade.columns != 2:
		print("FAIL: botoes fora da grade lateral 2 colunas")
		falhas += 1
	else:
		var fora = 0
		for btn in grade.get_children():
			if btn is Button:
				var r = btn.get_global_rect()
				if r.position.x < 0 or r.position.y < 0 or r.end.x > root.get_visible_rect().size.x + 1 or r.end.y > root.get_visible_rect().size.y + 1:
					fora += 1
		if fora > 0:
			print("FAIL: botoes fora da tela: ", fora)
			falhas += 1
		else:
			print("PASS: todos os botoes dentro de 1280x720: ", grade.get_child_count())
	for nome in ["WoodText", "CristalLabel", "PeriodoLabel", "FolegoLabel"]:
		var rot = cena.get_node_or_null("HUD/" + nome)
		if not rot or rot.get_global_rect().end.x > root.get_visible_rect().size.x + 1:
			print("FAIL: rotulo cortado: ", nome)
			falhas += 1
	print("PASS: rotulos de recurso dentro da tela")
	if falhas == 0:
		print("=== TODOS OS TESTES VISUAIS PASSARAM ===")
		quit(0)
	else:
		quit(1)
