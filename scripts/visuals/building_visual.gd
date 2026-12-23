extends Node2D

@export var building_id: String = ""
@export var is_ghost: bool = true
@export var valido: bool = true

var _def: BuildingDefinition
var _cor_base: Color
var _tamanho: Vector2i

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
		
		# Janelas (se for casa) - pequenas retângulos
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
