extends Node2D

## Item largado no chao (drop ou mochila cheia): fica esperando.
## Auto-coleta ligada pega ao encostar se couber; desligada, [E] pega.
var item_id: String = ""
var quantidade: int = 1
var _timer: float = 0.0

func _ready() -> void:
	add_to_group("itens_chao")
	z_index = 5

func _process(delta: float) -> void:
	_timer += delta
	if _timer < 0.25:
		return
	_timer = 0.0
	var main = get_parent()
	if not main:
		return
	var inv = main.get_node_or_null("InventarioSystem")
	var player = main.get_node_or_null("Player")
	if inv and player and inv.auto_coleta() and global_position.distance_to(player.global_position) < 56.0:
		if inv.pegar(item_id, quantidade):
			queue_free()
		elif inv.has_signal("mochila_cheia"):
			inv.emit_signal("mochila_cheia", item_id)

func _draw() -> void:
	var cores = {"essencia": Color(0.55, 0.9, 0.75), "cristal": Color(0.65, 0.8, 1.0),
		"comida": Color(0.9, 0.45, 0.3), "ferro": Color(0.75, 0.6, 0.5)}
	var cor = cores.get(item_id, Color(0.95, 0.8, 0.4))
	draw_circle(Vector2(0, 4), 11, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 9, cor)
	draw_circle(Vector2(-3, -3), 3.5, cor.lightened(0.55))
