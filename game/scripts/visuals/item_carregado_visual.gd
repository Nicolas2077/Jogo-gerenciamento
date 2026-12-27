extends Node2D

## Item visivel sobre a cabeca/maos de quem carrega (Guardiao/Luma):
## icone desenhado do recurso + quantidade, balancando ao andar.
var item_id: String = ""
var quantidade: int = 1
var _tempo: float = 0.0

func definir(p_item: String, p_qtd: int) -> void:
	item_id = p_item
	quantidade = p_qtd
	visible = item_id != ""
	queue_redraw()

func _process(delta: float) -> void:
	_tempo += delta
	position.y = -44.0 + sin(_tempo * 6.0) * 2.5
	if visible:
		queue_redraw()

func _draw() -> void:
	if item_id == "":
		return
	var cores = {"wood": Color(0.55, 0.38, 0.2), "stone": Color(0.6, 0.6, 0.65),
		"comida": Color(0.9, 0.45, 0.3), "ferro": Color(0.75, 0.6, 0.5),
		"tabua": Color(0.8, 0.62, 0.38), "essencia": Color(0.55, 0.9, 0.75),
		"cristal": Color(0.65, 0.8, 1.0), "resina": Color(0.95, 0.7, 0.3)}
	var cor = cores.get(item_id, Color(0.95, 0.8, 0.4))
	draw_circle(Vector2(0, 3), 14, Color(0, 0, 0, 0.22))
	match item_id:
		"wood", "tabua":
			draw_rect(Rect2(-14, -5, 28, 10), cor)
			draw_circle(Vector2(-14, 0), 5, cor.lightened(0.35))
			draw_circle(Vector2(-14, 0), 2.5, cor.darkened(0.25))
		"comida":
			draw_circle(Vector2(0, 2), 11, cor)
			draw_line(Vector2(0, -7), Vector2(4, -15), Color(0.3, 0.5, 0.25), 3)
			draw_circle(Vector2(8, -12), 5, Color(0.35, 0.65, 0.3))
		"essencia", "cristal":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -16), Vector2(9, 3), Vector2(0, 14), Vector2(-9, 3)]), cor)
			draw_circle(Vector2(0, 2), 4, Color(1, 0.95, 0.7))
		_:
			draw_colored_polygon(PackedVector2Array([Vector2(-13, 9), Vector2(-8, -8), Vector2(5, -13), Vector2(14, -2), Vector2(11, 9)]), cor)
			draw_circle(Vector2(2, -4), 3, cor.lightened(0.5))
	if quantidade > 1:
		draw_string(ThemeDB.fallback_font, Vector2(10, -8), "x" + str(quantidade),
			HORIZONTAL_ALIGNMENT_LEFT, 40, 14, Color(1, 0.97, 0.88))
