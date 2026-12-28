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

## FONTE UNICA de icone por item: drop no chao, slot da mochila,
## Celeiro, painel, item na cabeca e barrinha usam ESTE desenho.
static func dados(item_id: String) -> Array:
	match item_id:
		"wood": return ["madeira", Color(0.55, 0.38, 0.2)]
		"stone": return ["pedra", Color(0.6, 0.6, 0.65)]
		"ferro": return ["pedra", Color(0.85, 0.62, 0.45)]
		"obsidiana": return ["pedra", Color(0.35, 0.25, 0.5)]
		"carvao": return ["pedra", Color(0.22, 0.22, 0.26)]
		"argila": return ["pedra", Color(0.8, 0.5, 0.38)]
		"ouro": return ["pedra", Color(1.0, 0.8, 0.25)]
		"comida": return ["comida", Color(0.9, 0.45, 0.3)]
		"mel": return ["comida", Color(1.0, 0.75, 0.2)]
		"cogumelo": return ["comida", Color(0.85, 0.35, 0.45)]
		"adubo": return ["comida", Color(0.5, 0.38, 0.25)]
		"fibra", "erva", "semente": return ["comida", Color(0.45, 0.85, 0.4)]
		"couro_casca": return ["madeira", Color(0.65, 0.45, 0.3)]
		"essencia", "essencia_concentrada", "flor_luminosa": return ["essencia", Color(0.55, 0.9, 0.75)]
		"orvalho_dourado": return ["essencia", Color(1.0, 0.82, 0.3)]
		"lingote_coracao": return ["pedra", Color(0.95, 0.55, 0.35)]
		"cristal", "gelo_eterno", "perola", "vidro", "ambar": return ["cristal", Color(0.65, 0.8, 1.0)]
		"tabua", "ferramenta", "peca_robo": return ["tabua", Color(0.8, 0.62, 0.38)]
		_: return ["resina", Color(0.95, 0.7, 0.3)]

static func desenhar_item(ci: CanvasItem, item_id: String, centro: Vector2, escala: float = 1.0) -> void:
	var d = dados(item_id)
	var tipo_item: String = d[0]
	var cor_item: Color = d[1]
	var contorno = Color(0.25, 0.18, 0.1, 1)
	var c = centro
	var e = escala
	match tipo_item:
		"madeira", "tabua":
			ci.draw_rect(Rect2(c + Vector2(-14, -6) * e, Vector2(28, 12) * e), contorno)
			ci.draw_rect(Rect2(c + Vector2(-12, -4) * e, Vector2(24, 8) * e), cor_item)
			ci.draw_circle(c + Vector2(12, 0) * e, 6 * e, Color(0.9, 0.75, 0.5, 1))
			ci.draw_arc(c + Vector2(12, 0) * e, 3.5 * e, 0, TAU, 12, cor_item.darkened(0.25), 1.6 * e)
		"pedra":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 7) * e, c + Vector2(-8, -8) * e, c + Vector2(4, -12) * e, c + Vector2(13, -2) * e, c + Vector2(10, 8) * e]), contorno)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 5) * e, c + Vector2(-6, -6) * e, c + Vector2(3, -9) * e, c + Vector2(10, -2) * e, c + Vector2(7, 6) * e]), cor_item)
			ci.draw_line(c + Vector2(-6, -6) * e, c + Vector2(3, -9) * e, cor_item.lightened(0.5), 2.5 * e)
		"comida":
			ci.draw_circle(c, 11 * e, contorno)
			ci.draw_circle(c, 9 * e, cor_item)
			ci.draw_circle(c + Vector2(-3, -3) * e, 3.5 * e, cor_item.lightened(0.55))
			ci.draw_line(c + Vector2(0, -9) * e, c + Vector2(2, -15) * e, Color(0.35, 0.25, 0.12, 1), 2.5 * e)
			ci.draw_circle(c + Vector2(6, -13) * e, 4 * e, Color(0.45, 0.8, 0.4, 1))
		"essencia":
			ci.draw_circle(c, 12 * e, Color(cor_item.r, cor_item.g, cor_item.b, 0.3))
			ci.draw_circle(c, 8 * e, cor_item)
			ci.draw_circle(c + Vector2(-2, -3) * e, 3 * e, Color(1, 1, 1, 0.9))
		"cristal":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15) * e, c + Vector2(8, -3) * e, c + Vector2(4, 11) * e, c + Vector2(-4, 11) * e, c + Vector2(-8, -3) * e]), contorno)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12) * e, c + Vector2(6, -3) * e, c + Vector2(3, 8) * e, c + Vector2(-3, 8) * e, c + Vector2(-6, -3) * e]), cor_item)
			ci.draw_line(c + Vector2(0, -12) * e, c + Vector2(0, 8) * e, cor_item.lightened(0.6), 2.0 * e)
		_:
			ci.draw_circle(c, 11 * e, contorno)
			ci.draw_circle(c, 9 * e, cor_item)
			ci.draw_circle(c + Vector2(-3, -3) * e, 3.5 * e, cor_item.lightened(0.55))

func _draw() -> void:
	var c = size / 2.0
	if tipo in ["madeira", "tabua", "pedra", "comida", "essencia", "cristal", "resina"]:
		# Mesmo desenho do drop: tipo volta pro item canonico.
		var item_canonico = {"madeira": "wood", "tabua": "tabua", "pedra": "stone", "comida": "comida", "essencia": "essencia", "cristal": "cristal", "resina": "resina"}[tipo]
		desenhar_item(self, item_canonico, c, minf(size.x, size.y) / 34.0)
		return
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
