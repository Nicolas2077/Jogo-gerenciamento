extends Node2D

## Visual da sombra: corpo escuro, olhos roxos e barra de vida.
## Variantes ganham asas, pernas ou chapeu de cogumelo.


var _timer_redesenho: float = 0.0

## Performance: redesenhar so na tela e em ritmo de animacao (12 fps),
## nao todo frame. Fora da tela o visual fica congelado sem custo.
func _redesenhar_se_visivel(delta: float, intervalo: float = 0.083) -> void:
	_timer_redesenho -= delta
	if _timer_redesenho > 0.0:
		return
	_timer_redesenho = intervalo
	var tela = get_viewport_rect().grow(160.0)
	if tela.has_point(get_canvas_transform() * global_position):
		queue_redraw()

func _process(delta: float) -> void:
	_redesenhar_se_visivel(delta)

func _draw() -> void:
	var inimigo = get_parent()
	# Sombra
	draw_circle(Vector2(0, 16), 16, Color(0, 0, 0, 0.3))
	# Corpo de sombra com fumaca
	var cor_corpo = inimigo.definicao.cor if inimigo and inimigo.definicao else Color(0.3, 0.22, 0.4, 1)
	var tipo = inimigo.tipo_id if inimigo else ""
	if tipo in ["morcego_sombra", "corvo_sombra"]:
		draw_colored_polygon(PackedVector2Array([Vector2(-14, -4), Vector2(-38, -20), Vector2(-30, 6)]), cor_corpo.darkened(0.25))
		draw_colored_polygon(PackedVector2Array([Vector2(14, -4), Vector2(38, -20), Vector2(30, 6)]), cor_corpo.darkened(0.25))
	if tipo == "aranha_sombra":
		for lado in [-1, 1]:
			for i in range(3):
				draw_line(Vector2(14 * lado, -4 + i * 7), Vector2(30 * lado, -12 + i * 12), cor_corpo.darkened(0.3), 3.5)
	# Fumaca subindo do corpo
	var t = Time.get_ticks_msec() / 300.0
	for i in range(3):
		var fase = fmod(t + i * 0.7, 2.1) / 2.1
		draw_circle(Vector2(sin(t + i * 2.0) * 8.0, -16 - fase * 18.0), 4.0 + fase * 5.0, Color(cor_corpo, 0.35 * (1.0 - fase)))
	draw_circle(Vector2(0, 0), 20, cor_corpo)
	draw_arc(Vector2(0, 0), 20, 0, TAU, 28, Color(0.08, 0.05, 0.14, 1), 2.5)
	draw_circle(Vector2(-7, -7), 7, cor_corpo.lightened(0.35))
	if tipo == "cogumelo_ambulante":
		draw_arc(Vector2(0, -10), 20, PI, TAU, 16, Color(0.85, 0.45, 0.35, 1), 12.0)
		draw_circle(Vector2(-8, -22), 3.5, Color(1, 0.95, 0.85, 1))
		draw_circle(Vector2(7, -26), 3, Color(1, 0.95, 0.85, 1))
	# Chifres
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -14), Vector2(-20, -28), Vector2(-6, -18)]), Color(0.35, 0.1, 0.1, 1))
	draw_colored_polygon(PackedVector2Array([Vector2(14, -14), Vector2(20, -28), Vector2(6, -18)]), Color(0.35, 0.1, 0.1, 1))
	# Olhos bravos
	draw_circle(Vector2(-7, -3), 4.5, Color(0.75, 0.55, 1.0, 1))
	draw_circle(Vector2(7, -3), 4.5, Color(0.75, 0.55, 1.0, 1))
	draw_circle(Vector2(-7, -2), 2.2, Color.BLACK)
	draw_circle(Vector2(7, -2), 2.2, Color.BLACK)
	draw_line(Vector2(-12, -10), Vector2(-3, -6), Color.BLACK, 2.5)
	draw_line(Vector2(12, -10), Vector2(3, -6), Color.BLACK, 2.5)
	# Boca com presas
	draw_arc(Vector2(0, 6), 8, 0.15 * PI, 0.85 * PI, 12, Color.BLACK, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, 10), Vector2(-4, 16), Vector2(-2, 10)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(7, 10), Vector2(4, 16), Vector2(2, 10)]), Color.WHITE)
	# Barra de vida
	if inimigo and "vida" in inimigo and "vida_maxima" in inimigo:
		var frac = clampf(float(inimigo.vida) / float(maxi(inimigo.vida_maxima, 1)), 0.0, 1.0)
		draw_rect(Rect2(-20, -38, 40, 6), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-19, -37, 38 * frac, 4), Color(0.9, 0.2, 0.2, 1))
