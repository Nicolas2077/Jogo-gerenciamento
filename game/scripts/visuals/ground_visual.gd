extends Node2D

## Chao por bioma: Clareira, Bosque do Ferro, do Cristal, Gelado, das Cinzas, Coracao + aguas.
@export var map_size: Vector2i = Vector2i(7680, 720)
@export var tile_size: int = 64

const BIOMAS := [
	[Color(0.24, 0.68, 0.32, 1), Color(0.22, 0.62, 0.29, 1)],
	[Color(0.3, 0.62, 0.3, 1), Color(0.27, 0.56, 0.27, 1)],
	[Color(0.35, 0.55, 0.5, 1), Color(0.31, 0.5, 0.46, 1)],
	[Color(0.88, 0.93, 0.97, 1), Color(0.8, 0.88, 0.94, 1)],
	[Color(0.32, 0.24, 0.22, 1), Color(0.27, 0.2, 0.19, 1)],
	[Color(0.16, 0.42, 0.28, 1), Color(0.13, 0.36, 0.24, 1)],
]
const LIMITES := [0.0, 1472.0, 2752.0, 4032.0, 5312.0, 6592.0, 7680.0]
const FAIXAS_AGUA := [Vector2(1280, 1472), Vector2(2560, 2752), Vector2(3840, 4032), Vector2(5120, 5312), Vector2(6400, 6592)]

func _ready() -> void:
	z_index = -100
	queue_redraw()

func _lado(x: float) -> int:
	for i in FAIXAS_AGUA.size():
		if x < FAIXAS_AGUA[i].x:
			return i
		if x < FAIXAS_AGUA[i].y:
			return -1
	return FAIXAS_AGUA.size()

func _draw() -> void:
	var cols = map_size.x / tile_size
	var rows = map_size.y / tile_size
	for x in range(cols):
		var centro_x = x * tile_size + tile_size / 2.0
		var ilha = _lado(centro_x)
		for y in range(rows):
			var cores = BIOMAS[clampi(ilha, 0, 5)] if ilha >= 0 else BIOMAS[0]
			var color = cores[(x + y) % 2]
			draw_rect(Rect2(x * tile_size, y * tile_size, tile_size, tile_size), color)
			if ilha == 4 and (x * 7 + y * 13) % 5 == 0:
				draw_circle(Vector2(x * tile_size + 30, y * tile_size + 30), 4.0, Color(1.0, 0.45, 0.12, 0.8))
			elif ilha >= 0 and (x * 7 + y * 13) % 3 == 0:
				draw_circle(Vector2(x * tile_size + 16, y * tile_size + 16), 2.0, Color(0, 0, 0, 0.12))
			if ilha >= 0:
				var h = (x * 31 + y * 17) % 11
				var base = Vector2(x * tile_size + 12 + (h * 7) % 40, y * tile_size + 14 + (h * 11) % 38)
				if h == 0:
					for d in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5)]:
						draw_circle(base + d, 3.5, Color(1.0, 0.85, 0.4, 0.95))
					draw_circle(base, 3.0, Color(1.0, 0.55, 0.2, 1))
				elif h in [1, 2]:
					for d in [-6.0, 0.0, 6.0]:
						draw_line(base + Vector2(d, 6), base + Vector2(d * 1.6, -8), Color(0.12, 0.45, 0.18, 0.9), 2.5)
				elif h == 3:
					draw_circle(base + Vector2(0, 4), 11, Color(0, 0, 0, 0.18))
					draw_circle(base, 12, Color(0.14, 0.5, 0.22, 1))
					draw_circle(base + Vector2(-8, 4), 8, Color(0.18, 0.58, 0.26, 1))
					draw_circle(base + Vector2(8, 4), 8, Color(0.2, 0.62, 0.28, 1))
	for faixa in FAIXAS_AGUA:
		draw_rect(Rect2(faixa.x, 0, faixa.y - faixa.x, map_size.y), Color(0.15, 0.45, 0.8, 1))
		for i in range(12):
			var wy = 30.0 + i * 60.0
			draw_arc(Vector2(faixa.x + 48, wy), 18, 0, PI, 12, Color(0.5, 0.75, 1.0, 0.7), 3.0)
			draw_arc(Vector2(faixa.x + 144, wy + 30), 18, 0, PI, 12, Color(0.5, 0.75, 1.0, 0.7), 3.0)
		draw_rect(Rect2(faixa.x - 16, 0, 16, map_size.y), Color(0.9, 0.82, 0.55, 1))
		draw_rect(Rect2(faixa.y, 0, 16, map_size.y), Color(0.9, 0.82, 0.55, 1))
	draw_rect(Rect2(0, 0, map_size.x, 6), Color(0.12, 0.38, 0.18, 1))
	draw_rect(Rect2(0, map_size.y - 6, map_size.x, 6), Color(0.12, 0.38, 0.18, 1))
	draw_rect(Rect2(0, 0, 6, map_size.y), Color(0.12, 0.38, 0.18, 1))
	draw_rect(Rect2(map_size.x - 6, 0, 6, map_size.y), Color(0.12, 0.38, 0.18, 1))
