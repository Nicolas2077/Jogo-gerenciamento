extends Node2D

## Legado sem uso: a Arvore Ancia usa npc_visual.gd.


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
	draw_circle(Vector2(0, 16), 15, Color(0, 0, 0, 0.3))
	# Tunica roxa e cabeca
	draw_rect(Rect2(-11, -6, 22, 26), Color(0.42, 0.3, 0.62, 1))
	draw_circle(Vector2(0, -16), 10, Color(0.95, 0.8, 0.62, 1))
	# Barba branca
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -12), Vector2(8, -12), Vector2(0, 8)]), Color(0.95, 0.95, 0.95, 1))
	# Chapeu
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -22), Vector2(14, -22), Vector2(2, -42)]), Color(0.32, 0.22, 0.5, 1))
	# Cajado com cristal
	draw_line(Vector2(16, 18), Vector2(20, -24), Color(0.4, 0.26, 0.14, 1), 4.0)
	draw_circle(Vector2(20, -28), 6, Color(0.65, 0.45, 1.0, 1))
	# "!" de missao
	var fonte = ThemeDB.fallback_font
	draw_string(fonte, Vector2(-4, -48), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 28, Color(1, 0.85, 0.2, 1))
