extends Node2D
const _Icone = preload("res://scripts/visuals/icon_desenhado.gd")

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
	draw_circle(Vector2(0, 3), 14, Color(0, 0, 0, 0.22))
	_Icone.desenhar_item(self, item_id, Vector2.ZERO, 1.0)
	if quantidade > 1:
		draw_string(ThemeDB.fallback_font, Vector2(10, -8), "x" + str(quantidade),
			HORIZONTAL_ALIGNMENT_LEFT, 40, 14, Color(1, 0.97, 0.88))
