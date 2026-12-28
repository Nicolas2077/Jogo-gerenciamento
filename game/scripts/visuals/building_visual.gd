extends Node2D

@export var building_id: String = ""
@export var is_ghost: bool = true
@export var valido: bool = true

var _def
var _cor_base: Color
var _tamanho: Vector2i
var estagio_fazenda: int = 0

func _ready() -> void:
	var defs = get_node("/root/Main/ConstrucaoSystem").building_definitions
	_def = defs[building_id]
	if _def:
		_cor_base = _def.cor
		_tamanho = _def.tamanho
	else:
		_cor_base = Color.WHITE
		_tamanho = Vector2i(2, 2)

func set_valido(v: bool) -> void:
	valido = v
	queue_redraw()

func _draw() -> void:
	if not _def:
		return
		
	var w = _tamanho.x * 32
	var h = _tamanho.y * 32
	var offset = Vector2(-w/2, -h/2)
	
	if is_ghost:
		# Ghost mode: semi-transparent
		var cor = Color(0, 1, 0, 0.4) if valido else Color(1, 0, 0, 0.4)
		draw_rect(Rect2(offset, Vector2(w, h)), cor)

		# Contorno
		var cor_contorno = Color(0, 1, 0, 0.8) if valido else Color(1, 0, 0, 0.8)
		draw_rect(Rect2(offset, Vector2(w, h)), cor_contorno, false, 2)
	elif building_id in ["ponte", "ponte2", "ponte3", "ponte4", "ponte5", "ponte6"]:
		# Tabuas sobre a agua, com corrimão dos dois lados.
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.55, 0.38, 0.22, 1))
		for i in range(7):
			var x = offset.x + 8 + i * (w - 16) / 6.0
			draw_line(Vector2(x, offset.y + 4), Vector2(x, offset.y + h - 4), Color(0.4, 0.26, 0.14, 1), 3.0)
		draw_line(Vector2(offset.x, offset.y + 6), Vector2(offset.x + w, offset.y + 6), Color(0.35, 0.22, 0.12, 1), 5.0)
		draw_line(Vector2(offset.x, offset.y + h - 6), Vector2(offset.x + w, offset.y + h - 6), Color(0.35, 0.22, 0.12, 1), 5.0)
	elif building_id == "portal_viagem":
		# Anel de pedra no chao com runas e vortice de Essencia:
		# equipamento de viagem, pisa em cima e aperta E.
		draw_circle(Vector2(0, 4), 46, Color(0, 0, 0, 0.25))
		draw_circle(Vector2(0, 0), 44, Color(0.32, 0.34, 0.42, 1))
		draw_circle(Vector2(0, 0), 36, Color(0.16, 0.35, 0.45, 1))
		var pulso_portal = 1.0 + sin(Time.get_ticks_msec() / 260.0) * 0.08
		draw_circle(Vector2(0, 0), 28 * pulso_portal, Color(0.35, 0.8, 0.95, 0.75))
		draw_circle(Vector2(0, 0), 18 * pulso_portal, Color(0.65, 0.95, 1.0, 0.85))
		draw_circle(Vector2(0, 0), 8, Color(1, 1, 1, 0.95))
		for ang_p in range(0, 360, 45):
			var dir_p = Vector2.from_angle(deg_to_rad(float(ang_p) + Time.get_ticks_msec() / 40.0))
			draw_circle(dir_p * 40, 5, Color(0.55, 0.9, 1.0, 1))
			draw_circle(Vector2.from_angle(deg_to_rad(float(ang_p))) * 44, 6, Color(0.5, 0.52, 0.6, 1))
	elif building_id == "serraria":
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.62, 0.44, 0.24, 1))
		# Toras empilhadas e serra circular
		for i in range(3):
			draw_circle(Vector2(offset.x + 16, offset.y + h - 12 - i * 14), 8, Color(0.45, 0.3, 0.16, 1))
			draw_circle(Vector2(offset.x + 16, offset.y + h - 12 - i * 14), 4, Color(0.85, 0.68, 0.42, 1))
		draw_circle(Vector2(offset.x + w - 26, offset.y + h / 2), 18, Color(0.8, 0.82, 0.85, 1))
		draw_circle(Vector2(offset.x + w - 26, offset.y + h / 2), 5, Color(0.35, 0.35, 0.38, 1))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.3, 0.2, 0.1, 1), false, 2)
	elif building_id == "pedreira":
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.45, 0.45, 0.5, 1))
		# Blocos de pedra e guindaste simples
		for i in range(3):
			draw_rect(Rect2(offset + Vector2(8 + i * 26, h - 24), Vector2(22, 18)), Color(0.6, 0.6, 0.65, 1))
		draw_line(Vector2(offset.x + w - 14, offset.y + h - 6), Vector2(offset.x + w - 14, offset.y + 8), Color(0.3, 0.2, 0.1, 1), 4.0)
		draw_line(Vector2(offset.x + w - 14, offset.y + 8), Vector2(offset.x + w - 52, offset.y + 8), Color(0.3, 0.2, 0.1, 1), 4.0)
		draw_line(Vector2(offset.x + w - 46, offset.y + 8), Vector2(offset.x + w - 46, offset.y + 24), Color(0.2, 0.2, 0.2, 1), 2.0)
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.25, 0.25, 0.28, 1), false, 2)
	elif building_id == "moinho":
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.9, 0.85, 0.7, 1))
		draw_rect(Rect2(Vector2(offset.x + w / 2 - 8, offset.y + h - 26), Vector2(16, 26)), Color(0.35, 0.22, 0.12, 1))
		# Pas do moinho em X
		var centro = Vector2(offset.x + w / 2, offset.y + 14)
		for ang in [45.0, 135.0, 225.0, 315.0]:
			var dir = Vector2.from_angle(deg_to_rad(ang))
			draw_line(centro, centro + dir * 30, Color(0.55, 0.38, 0.22, 1), 6.0)
		draw_circle(centro, 6, Color(0.35, 0.22, 0.12, 1))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.4, 0.32, 0.2, 1), false, 2)
	elif building_id == "oficina":
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.45, 0.36, 0.55, 1))
		# Engrenagem e bancada
		draw_circle(Vector2(offset.x + w / 2, offset.y + h / 2 - 6), 17, Color(0.8, 0.82, 0.85, 1))
		draw_circle(Vector2(offset.x + w / 2, offset.y + h / 2 - 6), 7, Color(0.3, 0.25, 0.4, 1))
		for ang in [0.0, 60.0, 120.0, 180.0, 240.0, 300.0]:
			var dir = Vector2.from_angle(deg_to_rad(ang))
			draw_line(Vector2(offset.x + w / 2, offset.y + h / 2 - 6) + dir * 14, Vector2(offset.x + w / 2, offset.y + h / 2 - 6) + dir * 22, Color(0.8, 0.82, 0.85, 1), 5.0)
		draw_rect(Rect2(offset + Vector2(8, h - 18), Vector2(w - 16, 10)), Color(0.55, 0.38, 0.22, 1))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.25, 0.18, 0.35, 1), false, 2)
	elif building_id in ["fogueira", "altar_chama", "tocha"]:
		# Pedras em circulo e chama viva pulsante.
		draw_circle(Vector2(0, 6), 20, Color(0.45, 0.42, 0.4, 1))
		for ang in range(0, 360, 45):
			var dir_pedra = Vector2.from_angle(deg_to_rad(float(ang)))
			draw_circle(dir_pedra * 20 + Vector2(0, 6), 6, Color(0.55, 0.52, 0.5, 1))
		draw_line(Vector2(-12, 12), Vector2(12, 4), Color(0.42, 0.3, 0.18), 6.0)
		draw_line(Vector2(12, 12), Vector2(-12, 4), Color(0.42, 0.3, 0.18), 6.0)
		var pulso = 1.0 + sin(Time.get_ticks_msec() / 180.0) * 0.12
		draw_colored_polygon(PackedVector2Array([Vector2(-11, 8), Vector2(0, -26 * pulso), Vector2(11, 8)]), Color(1.0, 0.58, 0.2, 0.95))
		draw_colored_polygon(PackedVector2Array([Vector2(-6, 8), Vector2(0, -15 * pulso), Vector2(6, 8)]), Color(1.0, 0.85, 0.4, 1))
		draw_circle(Vector2(0, -2), 16, Color(1.0, 0.75, 0.3, 0.18))
	elif building_id in ["apiario", "estufa", "poco", "porto_pesca", "torre_vigia", "muralha", "forno", "forja", "celeiro", "biblioteca", "laboratorio", "bau_grande", "estabulo_guardioes", "comedouro", "tronco_flutuante", "fundicao_viva", "oficina_celeste", "destilaria_amanhecer", "estufa_amanhecer", "torre_amanhecer", "altar_amanhecer"]:
		# Construcoes novas: base de madeira/pedra na cor dos dados +
		# simbolo simples do papel (telhado, circulo ou grade).
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(offset, Vector2(w, h)), _cor_base.darkened(0.15))
		var telhado = PackedVector2Array([Vector2(offset.x, offset.y), Vector2(offset.x + w / 2, offset.y - min(h * 0.5, 20.0)), Vector2(offset.x + w, offset.y)])
		draw_polygon(telhado, PackedColorArray([_cor_base.darkened(0.4)]))
		if building_id == "muralha":
			for i in range(5):
				var x = offset.x + 10 + i * (w - 20) / 4.0
				draw_line(Vector2(x, offset.y + h), Vector2(x, offset.y - 8), Color(0.42, 0.3, 0.18), 7.0)
		elif building_id == "apiario":
			for i in range(3):
				draw_rect(Rect2(offset + Vector2(10, 8 + i * 16), Vector2(w - 20, 12)), Color(0.95, 0.8, 0.35, 1))
			draw_circle(Vector2(14, -14), 3, Color(0.2, 0.18, 0.1, 1))
		elif building_id == "poco":
			draw_circle(Vector2(0, 4), 18, Color(0.5, 0.52, 0.55, 1))
			draw_circle(Vector2(0, 4), 12, Color(0.35, 0.65, 0.95, 1))
		elif building_id == "comedouro":
			draw_rect(Rect2(offset + Vector2(8, h - 26), Vector2(w - 16, 14)), Color(0.42, 0.3, 0.18, 1))
			for i in range(4):
				draw_circle(offset + Vector2(16 + i * 14, h - 28), 6, Color(0.9, 0.45, 0.3, 1))
			draw_circle(Vector2(-14, h / 2 + 8), 3, Color(0.3, 0.22, 0.14, 1))
			draw_circle(Vector2(10, h / 2 + 12), 3, Color(0.3, 0.22, 0.14, 1))
		elif building_id == "tronco_flutuante":
			draw_circle(Vector2(0, 8), 30, Color(0.55, 0.9, 0.75, 0.22))
			draw_rect(Rect2(-30, -8, 60, 18), Color(0.5, 0.36, 0.2, 1))
			draw_circle(Vector2(-30, 1), 9, Color(0.72, 0.55, 0.34, 1))
			draw_circle(Vector2(30, 1), 9, Color(0.72, 0.55, 0.34, 1))
			draw_line(Vector2(-24, -8), Vector2(-24, -30), Color(0.42, 0.3, 0.18, 1), 5.0)
			draw_line(Vector2(24, -8), Vector2(24, -30), Color(0.42, 0.3, 0.18, 1), 5.0)
			draw_circle(Vector2(0, -34), 6, Color(0.55, 0.9, 0.75, 1))
		elif building_id in ["torre_vigia", "torre_amanhecer"]:
			draw_rect(Rect2(-8, -34, 16, 34), Color(0.5, 0.38, 0.25, 1))
			draw_circle(Vector2(0, -38), 7, Color(0.95, 0.8, 0.4, 1))
		else:
			draw_rect(Rect2(offset + Vector2(w / 2 - 9, h - 28), Vector2(18, 28)), Color(0.25, 0.16, 0.09, 1))
			draw_circle(Vector2(0, -2), 9, _cor_base.lightened(0.35))
			draw_circle(Vector2(0, -2), 4, Color(1, 0.97, 0.88, 1))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.2, 0.15, 0.1, 1), false, 2)
	elif building_id == "fazenda":
		# Canteiro, nao casa: terra arada com fileiras de plantacao.
		# Estagio muda a plantacao: terra -> broto -> crescida -> pronta (dourada)
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.45, 0.3, 0.18, 1))
		for i in range(4):
			var y = offset.y + 8 + i * (h - 16) / 3.0
			draw_line(Vector2(offset.x + 4, y), Vector2(offset.x + w - 4, y), Color(0.32, 0.2, 0.11, 1), 3.0)
			if estagio_fazenda > 0:
				var cor_planta = [Color.TRANSPARENT, Color(0.55, 0.9, 0.4), Color(0.25, 0.75, 0.2), Color(0.95, 0.8, 0.25)][estagio_fazenda]
				var raio = [0.0, 3.0, 5.0, 6.0][estagio_fazenda]
				for j in range(6):
					var x = offset.x + 10 + j * (w - 20) / 5.0
					draw_circle(Vector2(x, y), raio, cor_planta)
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.25, 0.16, 0.08, 1), false, 2)
	else:
		# Construção real: desenha paredes, telhado, porta, sombra
		
		# Sombra
		draw_rect(Rect2(offset + Vector2(3, 3), Vector2(w, h)), Color(0, 0, 0, 0.3))
		
		# Base/paredes
		var cor_parede = _cor_base.darkened(0.2)
		draw_rect(Rect2(offset, Vector2(w, h)), cor_parede)
		
		# Telhado (triângulo no topo)
		var telhado_cor = _cor_base.darkened(0.4)
		var roof_h = min(h * 0.5, 20.0)
		var points = PackedVector2Array([
			Vector2(offset.x, offset.y),
			Vector2(offset.x + w/2, offset.y - roof_h),
			Vector2(offset.x + w, offset.y)
		])
		var colors = PackedColorArray([telhado_cor, telhado_cor, telhado_cor])
		draw_polygon(points, colors)
		
		# Porta (centralizada na base)
		var porta_w = min(16.0, w * 0.3)
		var porta_h = min(24.0, h * 0.6)
		var porta_x = offset.x + (w - porta_w) / 2
		var porta_y = offset.y + h - porta_h
		draw_rect(Rect2(Vector2(porta_x, porta_y), Vector2(porta_w, porta_h)), Color(0.2, 0.1, 0.05, 1))
		
		# Janelas do Ninho dos Guardioes
		if building_id == "casa":
			var jan_w = 8.0
			var jan_h = 8.0
			var jan_y = offset.y + 8
			draw_rect(Rect2(Vector2(offset.x + 4, jan_y), Vector2(jan_w, jan_h)), Color(0.8, 0.9, 0.6, 1))
			draw_rect(Rect2(Vector2(offset.x + w - 12, jan_y), Vector2(jan_w, jan_h)), Color(0.8, 0.9, 0.6, 1))
			
		# Portão grande (se for depósito)
		if building_id == "deposito":
			var portao_w = min(24.0, w * 0.5)
			var portao_h = min(30.0, h * 0.7)
			var portao_x = offset.x + (w - portao_w) / 2
			var portao_y = offset.y + h - portao_h
			draw_rect(Rect2(Vector2(portao_x, portao_y), Vector2(portao_w, portao_h)), Color(0.15, 0.1, 0.05, 1))
			
		# Contorno final
		draw_rect(Rect2(offset, Vector2(w, h)), Color(0.1, 0.1, 0.1, 1), false, 1)
