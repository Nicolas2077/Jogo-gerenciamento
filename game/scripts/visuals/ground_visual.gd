extends Node2D

## Ground visual: grass background with subtle variation and map border
## Does not affect gameplay logic

@export var map_size: Vector2i = Vector2i(2000, 2000)
@export var tile_size: int = 64
@export var grass_color_1: Color = Color(0.15, 0.35, 0.15, 1.0)
@export var grass_color_2: Color = Color(0.18, 0.4, 0.18, 1.0)
@export var border_color: Color = Color(0.1, 0.25, 0.1, 1.0)
@export var border_width: float = 4.0

func _draw() -> void:
	# Draw grass tiles (checkerboard pattern for subtle variation)
	var cols = map_size.x / tile_size
	var rows = map_size.y / tile_size

	for x in range(cols):
		for y in range(rows):
			var color = grass_color_1 if (x + y) % 2 == 0 else grass_color_2
			var rect = Rect2(x * tile_size, y * tile_size, tile_size, tile_size)
			draw_rect(rect, color)

	# Draw map border
	draw_rect(Rect2(0, 0, map_size.x, border_width), border_color)  # top
	draw_rect(Rect2(0, map_size.y - border_width, map_size.x, border_width), border_color)  # bottom
	draw_rect(Rect2(0, 0, border_width, map_size.y), border_color)  # left
	draw_rect(Rect2(map_size.x - border_width, 0, border_width, map_size.y), border_color)  # right