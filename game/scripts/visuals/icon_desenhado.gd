extends Control

## Icone desenhado no projeto (sem emoji, sem arte copiada):
## formas simples por tipo, na tematica da floresta.

var tipo: String = "madeira"
var cor: Color = Color(0.55, 0.38, 0.2)

func _init(p_tipo: String = "madeira", p_cor: Color = Color(0.55, 0.38, 0.2)) -> void:
	tipo = p_tipo
	cor = p_cor
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(30, 30)

func _draw() -> void:
	var c = size / 2.0
	match tipo:
		"madeira", "tabua":
			draw_rect(Rect2(c + Vector2(-11, -4), Vector2(22, 8)), cor)
			draw_circle(c + Vector2(-11, 0), 4, cor.lightened(0.35))
			draw_circle(c + Vector2(-11, 0), 2, cor.darkened(0.25))
		"pedra", "ferro":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 8), c + Vector2(-7, -7), c + Vector2(4, -11), c + Vector2(12, -2), c + Vector2(10, 8)]), cor)
			draw_circle(c + Vector2(2, -3), 2.5, cor.lightened(0.5))
		"comida":
			draw_circle(c + Vector2(0, 3), 9, cor)
			draw_line(c + Vector2(0, -5), c + Vector2(3, -12), Color(0.3, 0.5, 0.25), 3)
			draw_circle(c + Vector2(7, -10), 4, Color(0.35, 0.65, 0.3))
		"essencia":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(7, 4), c + Vector2(3, 11), c + Vector2(-3, 11), c + Vector2(-7, 4)]), cor)
			draw_circle(c + Vector2(0, 4), 3.5, Color(1, 0.9, 0.55))
		"cristal":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(8, 2), c + Vector2(0, 12), c + Vector2(-8, 2)]), cor)
			draw_line(c + Vector2(0, -13), c + Vector2(0, 12), cor.lightened(0.5), 2)
		"resina":
			draw_circle(c + Vector2(0, 2), 8, cor)
			draw_circle(c + Vector2(-3, -2), 3, cor.lightened(0.55))
		"missoes":
			draw_rect(Rect2(c + Vector2(-10, -11), Vector2(20, 22)), Color(0.95, 0.9, 0.75))
			draw_line(c + Vector2(0, -11), c + Vector2(0, 11), cor, 2)
			for i in 3:
				draw_line(c + Vector2(-7, -5 + i * 6), c + Vector2(-2, -5 + i * 6), cor, 2)
				draw_line(c + Vector2(3, -5 + i * 6), c + Vector2(8, -5 + i * 6), cor, 2)
		"construir":
			draw_line(c + Vector2(-9, 11), c + Vector2(6, -6), Color(0.55, 0.38, 0.2), 5)
			draw_rect(Rect2(c + Vector2(0, -13), Vector2(13, 8)), cor)
		"arvore":
			draw_rect(Rect2(c + Vector2(-2, 2), Vector2(5, 11)), Color(0.45, 0.3, 0.18))
			draw_circle(c + Vector2(0, -5), 10, cor)
			draw_circle(c + Vector2(-7, 1), 6, cor.lightened(0.15))
			draw_circle(c + Vector2(7, 1), 6, cor.darkened(0.1))
		"equipamentos", "arma":
			draw_line(c + Vector2(-9, 11), c + Vector2(8, -9), Color(0.85, 0.88, 0.92), 5)
			draw_line(c + Vector2(-11, 5), c + Vector2(-4, 12), Color(0.55, 0.38, 0.2), 4)
			draw_circle(c + Vector2(9, -10), 3, cor)
		"saberes":
			draw_circle(c, 10, cor)
			draw_circle(c, 6, cor.darkened(0.35))
			for ang in [0.0, 1.57, 3.14, 4.71]:
				draw_line(c + Vector2(cos(ang), sin(ang)) * 9, c + Vector2(cos(ang), sin(ang)) * 13, cor, 4)
		"ilhas":
			draw_circle(c + Vector2(-4, 4), 8, Color(0.35, 0.65, 0.3))
			draw_circle(c + Vector2(7, -5), 6, Color(0.45, 0.75, 0.35))
			draw_arc(c, 13, 0.4, 2.4, 16, Color(0.4, 0.7, 0.95), 3)
		"ajuda":
			draw_arc(c + Vector2(0, -3), 6, PI, TAU, 16, cor, 4)
			draw_line(c + Vector2(6, -3), c + Vector2(0, 3), cor, 4)
			draw_circle(c + Vector2(0, 9), 2.5, cor)
		_:
			draw_circle(c, 9, cor)
