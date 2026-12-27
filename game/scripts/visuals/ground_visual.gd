extends Node2D

## Chao do mundo em anel assado numa textura unica no _ready:
## Clareira principal no centro, bosques em volta separados por
## mar, margem de areia em cada ilha. 1 sprite, 1 draw call
## (performance mantida). Pontes aparecem quando construidas,
## desenhadas pelo visual da propria ponte.
@export var map_size: Vector2i = Vector2i(3840, 3840)
@export var tile_size: int = 32

const IlhaScript = preload("res://scripts/systems/ilha_sistema.gd")
const BIOMAS := [
	[Color(0.27, 0.7, 0.34, 1), Color(0.25, 0.67, 0.32, 1)],
	[Color(0.32, 0.64, 0.31, 1), Color(0.3, 0.61, 0.3, 1)],
	[Color(0.35, 0.55, 0.5, 1), Color(0.31, 0.5, 0.46, 1)],
	[Color(0.88, 0.93, 0.97, 1), Color(0.8, 0.88, 0.94, 1)],
	[Color(0.32, 0.24, 0.22, 1), Color(0.27, 0.2, 0.19, 1)],
	[Color(0.16, 0.42, 0.28, 1), Color(0.13, 0.36, 0.24, 1)],
]
const AGUA := Color(0.15, 0.48, 0.82, 1)
const AGUA_CLARA := Color(0.2, 0.56, 0.88, 1)
const AREIA := Color(0.93, 0.85, 0.58, 1)

var _img: Image

func _ready() -> void:
	z_index = -100
	_assar()

func _circulo(centro: Vector2, raio: float, cor: Color) -> void:
	var r = int(ceil(raio))
	var cx = int(centro.x)
	var cy = int(centro.y)
	for yy in range(cy - r, cy + r + 1):
		if yy < 0 or yy >= map_size.y:
			continue
		for xx in range(cx - r, cx + r + 1):
			if xx < 0 or xx >= map_size.x:
				continue
			if Vector2(xx - cx, yy - cy).length_squared() <= raio * raio:
				if cor.a >= 0.999:
					_img.set_pixel(xx, yy, cor)
				else:
					_img.set_pixel(xx, yy, _img.get_pixel(xx, yy).blend(cor))

func _linha(a: Vector2, b: Vector2, cor: Color, largura: float) -> void:
	var passos = maxi(1, int(a.distance_to(b)))
	for i in range(passos + 1):
		_circulo(a.lerp(b, float(i) / passos), largura * 0.5, cor)

func _assar() -> void:
	_img = Image.create(map_size.x, map_size.y, false, Image.FORMAT_RGBA8)
	_img.fill(AGUA)
	var cols = map_size.x / tile_size
	var rows = map_size.y / tile_size
	for x in range(cols):
		for y in range(rows):
			var centro = Vector2(x * tile_size + tile_size / 2.0, y * tile_size + tile_size / 2.0)
			var ilha = IlhaScript.lado(centro)
			if ilha < 0:
				# Mar com ondinhas e lugar da ilha futura marcado de leve.
				if (x * 13 + y * 7) % 11 == 0:
					_linha(centro + Vector2(-9, 0), centro + Vector2(9, 0), Color(1, 1, 1, 0.35), 2.0)
				if centro.distance_to(IlhaScript.CENTRO_FUTURA) < 500.0 and (x + y) % 2 == 0:
					_img.fill_rect(Rect2i(x * tile_size, y * tile_size, tile_size, tile_size), AGUA_CLARA)
				continue
			var cores = BIOMAS[ilha]
			var color = cores[0].lerp(cores[1], 0.35) if (x + y) % 2 else cores[0]
			# Margem de areia perto da borda da ilha.
			var dist_borda = IlhaScript.raio_ilha(ilha) - centro.distance_to(IlhaScript.centro_ilha(ilha))
			if dist_borda < 42.0:
				color = AREIA if dist_borda > 14.0 else AREIA.darkened(0.08)
			_img.fill_rect(Rect2i(x * tile_size, y * tile_size, tile_size, tile_size), color)
			if dist_borda < 42.0:
				continue
			var h = (x * 31 + y * 17) % 23
			var base = Vector2(x * tile_size + 8 + (h * 7) % 18, y * tile_size + 8 + (h * 11) % 18)
			if ilha == 4 and h % 5 == 0:
				_circulo(base, 4.0, Color(1.0, 0.45, 0.12, 0.8))
			elif h == 0:
				for d in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5)]:
					_circulo(base + d, 3.5, [Color(1.0,0.85,0.4,0.95), Color(1.0,0.6,0.75,0.95), Color(0.75,0.65,1.0,0.95), Color(1,1,1,0.95)][(x + y) % 4])
				_circulo(base, 3.0, Color(1.0, 0.55, 0.2, 1))
			elif h in [1, 2]:
				for d in [-6.0, 0.0, 6.0]:
					_linha(base + Vector2(d, 6), base + Vector2(d * 1.6, -8), Color(0.12, 0.45, 0.18, 0.9), 2.5)
			elif h == 3:
				_circulo(base + Vector2(0, 4), 11, Color(0, 0, 0, 0.18))
				_circulo(base, 12, Color(0.14, 0.5, 0.22, 1))
				_circulo(base + Vector2(-8, 4), 8, Color(0.18, 0.58, 0.26, 1))
				_circulo(base + Vector2(8, 4), 8, Color(0.2, 0.62, 0.28, 1))
	# Trilha de terra do centro da Clareira ate cada ponte.
	for i in range(1, 6):
		var dir = IlhaScript.direcao_ilha(i)
		var p = IlhaScript.CENTRO + dir * 60.0
		while p.distance_to(IlhaScript.CENTRO) < 560.0:
			_circulo(p, 20.0, Color(0.76, 0.62, 0.4, 0.35))
			p += dir * 34.0
	var sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(_img)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	_img = null
