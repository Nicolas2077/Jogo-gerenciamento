extends Node2D

## Chao por bioma assado numa textura unica no _ready.
## Antes: ~10 mil draw_circle/draw_rect num canvas item gigante eram
## submetidos TODO frame (mapa inteiro, mesmo fora da tela) = 16 FPS.
## Agora: 1 sprite, 1 draw call, mesmo visual.
@export var map_size: Vector2i = Vector2i(7680, 720)
@export var tile_size: int = 64

const BIOMAS := [
	[Color(0.27, 0.7, 0.34, 1), Color(0.25, 0.67, 0.32, 1)],
	[Color(0.32, 0.64, 0.31, 1), Color(0.3, 0.61, 0.3, 1)],
	[Color(0.35, 0.55, 0.5, 1), Color(0.31, 0.5, 0.46, 1)],
	[Color(0.88, 0.93, 0.97, 1), Color(0.8, 0.88, 0.94, 1)],
	[Color(0.32, 0.24, 0.22, 1), Color(0.27, 0.2, 0.19, 1)],
	[Color(0.16, 0.42, 0.28, 1), Color(0.13, 0.36, 0.24, 1)],
]
const LIMITES := [0.0, 1472.0, 2752.0, 4032.0, 5312.0, 6592.0, 7680.0]
const FAIXAS_AGUA := [Vector2(1280, 1472), Vector2(2560, 2752), Vector2(3840, 4032), Vector2(5120, 5312), Vector2(6400, 6592)]

var _img: Image

func _ready() -> void:
	z_index = -100
	_assar()

func _lado(x: float) -> int:
	for i in FAIXAS_AGUA.size():
		if x < FAIXAS_AGUA[i].x:
			return i
		if x < FAIXAS_AGUA[i].y:
			return -1
	return FAIXAS_AGUA.size()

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
	var cols = map_size.x / tile_size
	var rows = map_size.y / tile_size
	for x in range(cols):
		var centro_x = x * tile_size + tile_size / 2.0
		var ilha = _lado(centro_x)
		for y in range(rows):
			var cores = BIOMAS[clampi(ilha, 0, 5)] if ilha >= 0 else BIOMAS[0]
			var color = cores[(x + y) % 2]
			_img.fill_rect(Rect2i(x * tile_size, y * tile_size, tile_size, tile_size), color)
			if ilha >= 0:
				for k in range(3):
					var sx = x * tile_size + 8 + ((x * 37 + y * 19 + k * 23) % 48)
					var sy = y * tile_size + 8 + ((x * 17 + y * 41 + k * 29) % 48)
					_circulo(Vector2(sx, sy), 1.6, color.darkened(0.16))
					_circulo(Vector2(sx + 3, sy + 2), 1.2, color.lightened(0.14))
			if ilha == 4 and (x * 7 + y * 13) % 5 == 0:
				_circulo(Vector2(x * tile_size + 30, y * tile_size + 30), 4.0, Color(1.0, 0.45, 0.12, 0.8))
			elif ilha >= 0 and (x * 7 + y * 13) % 3 == 0:
				_circulo(Vector2(x * tile_size + 16, y * tile_size + 16), 2.0, Color(0, 0, 0, 0.12))
			if ilha >= 0:
				var h = (x * 31 + y * 17) % 11
				var base = Vector2(x * tile_size + 12 + (h * 7) % 40, y * tile_size + 14 + (h * 11) % 38)
				if h == 0:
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
	for i in range(LIMITES.size() - 1):
		var x0 = LIMITES[i] + 24.0
		var x1 = LIMITES[i + 1] - 24.0
		if x1 - x0 < 200.0:
			continue
		var px = x0
		while px < x1:
			var py = 360.0 + sin(px / 180.0) * 26.0
			_circulo(Vector2(px, py), 21.0, Color(0.76, 0.62, 0.4, 0.38))
			_circulo(Vector2(px + 12, py + 6), 13.0, Color(0.82, 0.68, 0.45, 0.34))
			px += 34.0
	for faixa in FAIXAS_AGUA:
		_img.fill_rect(Rect2i(int(faixa.x), 0, int(faixa.y - faixa.x), map_size.y), Color(0.13, 0.42, 0.78, 1))
		_img.fill_rect(Rect2i(int(faixa.x) + 26, 0, int(faixa.y - faixa.x) - 52, map_size.y), Color(0.18, 0.52, 0.86, 1))
		for i in range(16):
			var bx = faixa.x + 24 + ((i * 53) % int(faixa.y - faixa.x - 48))
			var by = 24.0 + i * 44.0
			_linha(Vector2(bx - 5, by), Vector2(bx + 5, by), Color(1, 1, 1, 0.45), 1.6)
			_linha(Vector2(bx, by - 5), Vector2(bx, by + 5), Color(1, 1, 1, 0.45), 1.6)
		for i in range(12):
			var wy = 30.0 + i * 60.0
			for centro in [Vector2(faixa.x + 48, wy), Vector2(faixa.x + 144, wy + 30)]:
				var anterior = centro + Vector2(18, 0)
				for s in range(1, 13):
					var ang = PI * float(s) / 12.0
					var ponto = centro + Vector2(cos(ang) * 18, sin(ang) * 18)
					_linha(anterior, ponto, Color(0.5, 0.75, 1.0, 0.7), 3.0)
					anterior = ponto
		_img.fill_rect(Rect2i(int(faixa.x) - 16, 0, 16, map_size.y), Color(0.9, 0.82, 0.55, 1))
		_img.fill_rect(Rect2i(int(faixa.y), 0, 16, map_size.y), Color(0.9, 0.82, 0.55, 1))
	_img.fill_rect(Rect2i(0, 0, map_size.x, 6), Color(0.12, 0.38, 0.18, 1))
	_img.fill_rect(Rect2i(0, map_size.y - 6, map_size.x, 6), Color(0.12, 0.38, 0.18, 1))
	_img.fill_rect(Rect2i(0, 0, 6, map_size.y), Color(0.12, 0.38, 0.18, 1))
	_img.fill_rect(Rect2i(map_size.x - 6, 0, 6, map_size.y), Color(0.12, 0.38, 0.18, 1))
	var sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(_img)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	_img = null
