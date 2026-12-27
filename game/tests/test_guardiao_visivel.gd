extends SceneTree

## Regressao: Guardiao montado (entidade criada em codigo, como no
## Atelie e no save) nasce VISIVEL, com sprite animado proprio.
func _initialize() -> void:
	var cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await create_timer(0.8).timeout
	var inv = cena.get_node_or_null("InventarioSystem")
	if inv:
		inv.adicionar("essencia", 5)
	var player = cena.get_node_or_null("Player")
	var g = preload("res://scripts/core/worker.gd").new()
	g.name = "Guardiao1"
	g.global_position = player.global_position + Vector2(-300, 190)
	cena.add_child(g)
	await create_timer(0.5).timeout
	var falhas = 0
	var visual = g.get_node_or_null("CharacterVisual")
	if not visual is AnimatedSprite2D:
		print("FAIL: CharacterVisual nao e AnimatedSprite2D: ", visual)
		falhas += 1
	elif not visual.visible or visual.get_script() == null:
		print("FAIL: Guardiao sem visual desenhado/visibilidade")
		falhas += 1
	else:
		print("PASS: Guardiao visivel com visual proprio anexado")
	if not g.get_node_or_null("CollisionShape2D"):
		print("FAIL: Guardiao sem colisao")
		falhas += 1
	# Anda/coletar: posicao muda ou entrega recurso em ate 25s.
	var pos_inicial = g.global_position
	var andou = false
	for i in range(50):
		await create_timer(0.5).timeout
		if g.global_position.distance_to(pos_inicial) > 30.0:
			andou = true
			break
	if not andou:
		print("FAIL: Guardiao visivel mas nao andou para coletar")
		falhas += 1
	else:
		print("PASS: Guardiao andando para coletar, pos=", g.global_position)
	if falhas == 0:
		print("TODOS OS TESTES DO GUARDIAO VISIVEL PASSARAM")
	quit(1 if falhas > 0 else 0)
