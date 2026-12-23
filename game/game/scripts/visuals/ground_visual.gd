extends Node2D

## Ground visual: grass background with vibrant colors, pixel art details and smooth scaling
@export var map_size: Vector2i = Vector2i(2000, 2000)
@export var tile_size: int = 64
@export var grass_color_1: Color = Color(0.24, 0.68, 0.32, 1.0)
@export var grass_color_2: Color = Color(0.22, 0.62, 0.29, 1.0)
@export var border_color: Color = Color(0.12, 0.38, 0.18, 1.0)
@export var border_width: float = 6.0

func _draw() -> void:
	var cols = map_size.x / tile_size
	var rows = map_size.y / tile_size

	for x in range(cols):
		for y in range(rows):
			var color = grass_color_1 if (x + y) % 2 == 0 else grass_color_2
			var rect = Rect2(x * tile_size, y * tile_size, tile_size, tile_size)
			draw_rect(rect, color)

			# Detalhe visual de textura de grama (pontinhos decorativos)
			if (x * 7 + y * 13) % 3 == 0:
				draw_circle(Vector2(x * tile_size + 16, y * tile_size + 16), 2.0, Color(0.20, 0.55, 0.26, 0.5))
			if (x * 11 + y * 5) % 4 == 0:
				draw_circle(Vector2(x * tile_size + 48, y * tile_size + 48), 1.5, Color(0.28, 0.75, 0.38, 0.5))

	# Draw map border with style
	draw_rect(Rect2(0, 0, map_size.x, border_width), border_color)  # top
	draw_rect(Rect2(0, map_size.y - border_width, map_size.x, border_width), border_color)  # bottom
	draw_rect(Rect2(0, 0, border_width, map_size.y), border_color)  # left
	draw_rect(Rect2(map_size.x - border_width, 0, border_width, map_size.y), border_color)  # right