extends Control

## Mapa de ilhas na pegada da referencia: mar azul, ilhas
## hexagonais separadas, conteudo visivel de cima, nuvens nas
## bordas. Os cartoes DESBLOQUEAR/Viajar sao botoes da HUD por cima.
const _Icone = preload("res://scripts/visuals/icon_desenhado.gd")

# centro, raio, cor da terra, cor da copa, icone do conteudo
# Anel igual ao mundo: Clareira no centro, bosques em volta a
# cada 60 graus; o lugar nordeste fica pra ilha futura.
const ILHAS := [
	[Vector2(640, 360), 98.0, Color(0.45, 0.78, 0.38), Color(0.25, 0.6, 0.3), "wood"],
	[Vector2(880, 360), 84.0, Color(0.55, 0.72, 0.42), Color(0.35, 0.55, 0.35), "ferro"],
	[Vector2(760, 568), 84.0, Color(0.5, 0.75, 0.55), Color(0.45, 0.65, 0.8), "cristal"],
	[Vector2(520, 568), 84.0, Color(0.85, 0.92, 0.95), Color(0.6, 0.8, 0.9), "gelo_eterno"],
	[Vector2(400, 360), 84.0, Color(0.45, 0.4, 0.38), Color(0.3, 0.25, 0.28), "obsidiana"],
	[Vector2(520, 152), 84.0, Color(0.4, 0.72, 0.45), Color(0.2, 0.55, 0.4), "essencia"],
]
const CENTRO_FUTURA_MAPA := Vector2(760, 152)
var desbloqueadas: Array = [true, false, false, false, false, false]
var ilha_atual: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _hexagono(centro: Vector2, raio: float) -> PackedVector2Array:
	var pontos = PackedVector2Array()
	for i in 6:
		var angulo = deg_to_rad(60.0 * i - 30.0)
		pontos.append(centro + Vector2(cos(angulo), sin(angulo)) * raio)
	return pontos

func _nuvem(centro: Vector2, escala: float) -> void:
	var cor = Color(1, 1, 1, 0.92)
	draw_circle(centro, 34.0 * escala, cor)
	draw_circle(centro + Vector2(38, 6) * escala, 26.0 * escala, cor)
	draw_circle(centro + Vector2(-40, 8) * escala, 24.0 * escala, cor)
	draw_circle(centro + Vector2(4, -16) * escala, 26.0 * escala, cor)

func _draw() -> void:
	# Mar azul com ondinhas
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.16, 0.55, 0.85))
	for i in 90:
		var x = float((i * 173) % 1260 + 10)
		var y = float((i * 97) % 700 + 10)
		draw_arc(Vector2(x, y), 12.0, 0.15 * PI, 0.85 * PI, 10, Color(1, 1, 1, 0.35), 2.5)
	# Pontes radiais da Clareira central para cada bosque do anel.
	for i in range(1, ILHAS.size()):
		var a: Vector2 = ILHAS[0][0]
		var b: Vector2 = ILHAS[i][0]
		var cor_ponte = Color(0.55, 0.4, 0.22) if desbloqueadas[i] else Color(1, 1, 1, 0.25)
		draw_line(a, b, cor_ponte, 10.0)
		draw_line(a, b, cor_ponte.lightened(0.25), 4.0)
	# Lugar da ilha futura: hexagono tracejado no mar.
	var futura = _hexagono(CENTRO_FUTURA_MAPA, 84.0)
	for i in 6:
		draw_line(futura[i], futura[(i + 1) % 6], Color(1, 1, 1, 0.4), 3.0)
	# Ilhas hexagonais com margem de areia e conteudo de cima
	for i in ILHAS.size():
		var centro: Vector2 = ILHAS[i][0]
		var raio: float = ILHAS[i][1]
		var terra: Color = ILHAS[i][2]
		var copa: Color = ILHAS[i][3]
		if not desbloqueadas[i]:
			terra = terra.darkened(0.35)
			copa = copa.darkened(0.35)
		draw_colored_polygon(_hexagono(centro + Vector2(0, 8), raio + 14.0), Color(0, 0, 0, 0.18))
		draw_colored_polygon(_hexagono(centro, raio + 12.0), Color(0.95, 0.88, 0.65))
		draw_colored_polygon(_hexagono(centro, raio), terra)
		# Arvores/conteudo vistos de cima
		for j in 7:
			var desloc = Vector2(cos(j * 2.4) * raio * 0.55, sin(j * 2.4) * raio * 0.5)
			draw_circle(centro + desloc + Vector2(0, 4), 15.0, Color(0, 0, 0, 0.15))
			draw_circle(centro + desloc, 16.0, copa)
			draw_circle(centro + desloc + Vector2(-5, -5), 9.0, copa.lightened(0.2))
		# Icone do recurso da ilha no centro (mesma fonte dos slots)
		_Icone.desenhar_item(self, str(ILHAS[i][4]), centro + Vector2(0, -6), 1.6)
		if i == ilha_atual:
			draw_arc(centro, raio + 22.0, 0, TAU, 48, Color(1, 0.85, 0.3), 4.0)
	# Nuvens nas bordas
	_nuvem(Vector2(70, 60), 1.2)
	_nuvem(Vector2(1210, 55), 1.3)
	_nuvem(Vector2(90, 670), 1.1)
	_nuvem(Vector2(1200, 665), 1.2)
	_nuvem(Vector2(640, 690), 0.9)
