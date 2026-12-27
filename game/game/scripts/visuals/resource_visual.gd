extends Node2D

## Resource visual: tree with trunk/foliage, rock with rock shape
## Collect effect: sway + floating number "+1 wood"/"+1 stone"
## Depleted: simple fade/shrink effect
## Pure visual - attaches to ResourceNode

@export var resource_type: String = "wood"  # "wood" or "stone"

var _parent_resource: Node
var _sway_amount: float = 0.0
var _collect_effects: Array[Dictionary] = []
var _depleting: bool = false
var _deplete_timer: float = 0.0

func _ready() -> void:
	_parent_resource = get_parent()
	z_index = 5
	connect_signals()

func connect_signals() -> void:
	if _parent_resource:
		_parent_resource.connect("esgotado", Callable(self, "_on_esgotado"))
		_parent_resource.connect("coletado", Callable(self, "_on_coletado"))
		_parent_resource.connect("renasceu", Callable(self, "_on_renasceu"))

func _on_coletado(qtd: int, res_name: String) -> void:
	trigger_collect_effect(res_name)

func _process(delta: float) -> void:
	if not is_instance_valid(_parent_resource):
		return

	# Sway animation for tree
	if resource_type == "wood":
		_sway_amount += delta * 2.0

	# Update collect effects
	for i in range(_collect_effects.size() - 1, -1, -1):
		var effect = _collect_effects[i]
		effect.timer += delta
		effect.offset.y -= delta * 30.0
		effect.alpha = 1.0 - effect.timer / effect.duration
		if effect.alpha <= 0.0:
			_collect_effects.remove_at(i)

	# Deplete effect
	if _depleting:
		_deplete_timer += delta
		if _deplete_timer >= 0.5:
			_depleting = false
			visible = false

	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(_parent_resource):
		return

	if resource_type == "wood":
		_draw_tree()
	elif resource_type == "ferro":
		_draw_ferro()
	elif resource_type == "cristal":
		_draw_cristal()
	elif resource_type == "gelo_eterno":
		_draw_gelo()
	elif resource_type == "obsidiana":
		_draw_obsidiana()
	elif resource_type == "essencia_concentrada":
		_draw_essencia()
	elif resource_type == "stone":
		_draw_rock()
	else:
		_draw_generico()

	# Draw collect effects (floating numbers)
	for effect in _collect_effects:
		var text = effect.text
		var pos = effect.offset
		var color = Color(1, 1, 0.2, effect.alpha)
		var default_font = ThemeDB.fallback_font
		# Draw text shadow
		var shadow_color = Color(color.r, color.g, color.b, color.a * 0.5)
		draw_string(default_font, pos + Vector2(1, 1), text,
			HORIZONTAL_ALIGNMENT_CENTER, -1, 16, shadow_color)
		# Draw text
		draw_string(default_font, pos, text,
			HORIZONTAL_ALIGNMENT_CENTER, -1, 16, color)

func _draw_tree() -> void:
	draw_circle(Vector2(0, 24), 16, Color(0, 0, 0, 0.25))
	# Sway offset
	var sway_x = sin(_sway_amount) * 2.0

	# Trunk (brown rectangle)
	var trunk_color = Color(0.4, 0.25, 0.15, 1.0)
	draw_rect(Rect2(-4 + sway_x, 4, 8, 24), trunk_color)

	# Foliage layers (green circles/ellipses)
	var foliage_color_1 = Color(0.15, 0.45, 0.15, 1.0)
	var foliage_color_2 = Color(0.2, 0.55, 0.2, 1.0)
	var foliage_color_3 = Color(0.25, 0.6, 0.25, 1.0)

	# Bottom foliage layer
	draw_circle(Vector2(0 + sway_x * 0.5, -8), 18, foliage_color_1)
	# Middle layer
	draw_circle(Vector2(0 + sway_x * 0.3, -20), 14, foliage_color_2)
	# Top layer
	draw_circle(Vector2(0 + sway_x * 0.1, -30), 10, foliage_color_3)

func _draw_rock() -> void:
	draw_circle(Vector2(0, 14), 18, Color(0, 0, 0, 0.25))
	# Rock shape - irregular polygon
	var rock_color = Color(0.45, 0.45, 0.45, 1.0)
	var rock_color_dark = Color(0.35, 0.35, 0.35, 1.0)

	var points = PackedVector2Array([
		Vector2(-16, 12),
		Vector2(-22, 0),
		Vector2(-18, -18),
		Vector2(0, -22),
		Vector2(20, -16),
		Vector2(22, 4),
		Vector2(18, 14),
		Vector2(-6, 18),
	])
	draw_polygon(points, PackedColorArray([rock_color]))

	# Darker shading lines for depth
	draw_line(Vector2(-18, -18), Vector2(-10, 6), rock_color_dark, 2.0)
	draw_line(Vector2(0, -22), Vector2(8, -4), rock_color_dark, 2.0)

func _draw_ferro() -> void:
	# Veio de ferro: pedra escura com cristais laranja brilhando.
	_draw_rock()
	for p in [Vector2(-10, -8), Vector2(6, -14), Vector2(12, 4), Vector2(-4, 8)]:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(5, 2), p + Vector2(-5, 2)]), Color(0.95, 0.5, 0.18, 1))
		draw_circle(p, 2.5, Color(1.0, 0.75, 0.35, 1))

func _draw_cristal() -> void:
	for p in [Vector2(-12, 10), Vector2(0, 12), Vector2(13, 10)]:
		var altura = 34.0 if p.x == 0 else 24.0
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(0, -altura), p + Vector2(8, 0)]), Color(0.65, 0.45, 1.0, 0.9))
		draw_circle(p + Vector2(0, -altura + 6), 3, Color(0.9, 0.8, 1.0, 1))

func _on_esgotado(node: Node) -> void:
	_depleting = true
	_deplete_timer = 0.0

func _on_renasceu(node: Node) -> void:
	_depleting = false
	_deplete_timer = 0.0
	visible = true
	queue_redraw()

func trigger_collect_effect(resource_name: String) -> void:
	# Called from ResourceNode when collected
	var effect = {
		"text": "+1 " + resource_name,
		"offset": Vector2(randf_range(-8, 8), -20),
		"timer": 0.0,
		"duration": 1.0,
		"alpha": 1.0
	}
	_collect_effects.append(effect)

	# Sway effect on collect
	if resource_type == "wood":
		_sway_amount += 1.5  # Extra sway on collect
func _draw_generico() -> void:
	# Recursos novos: planta/gema na cor dos dados (.tres).
	var cor = Color(0.6, 0.8, 0.4, 1)
	if _parent_resource and _parent_resource.definition:
		cor = _parent_resource.definition.cor
	draw_circle(Vector2(0, 14), 13, Color(0, 0, 0, 0.25))
	if resource_type in ["cogumelo", "erva_medicinal", "flor_luminosa", "fibra", "semente", "mel"]:
		draw_line(Vector2(0, 14), Vector2(0, -8), Color(0.3, 0.55, 0.25), 4.0)
		draw_circle(Vector2(0, -14), 12, cor)
		draw_circle(Vector2(-10, -6), 7, cor.darkened(0.15))
		draw_circle(Vector2(10, -6), 7, cor.lightened(0.15))
		draw_circle(Vector2(0, -16), 4, Color(1, 1, 1, 0.85))
	else:
		_draw_rock()
		for p in [Vector2(-9, -8), Vector2(7, -13), Vector2(11, 5)]:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(6, 3), p + Vector2(-6, 3)]), cor)
			draw_circle(p, 2.5, Color(1, 1, 1, 0.9))

func _draw_gelo() -> void:
	for p in [Vector2(-12, 10), Vector2(0, 12), Vector2(13, 10)]:
		var altura = 36.0 if p.x == 0 else 25.0
		draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(0, -altura), p + Vector2(9, 0)]), Color(0.65, 0.9, 1.0, 0.95))
		draw_circle(p + Vector2(0, -altura + 7), 3, Color.WHITE)

func _draw_obsidiana() -> void:
	_draw_rock()
	for p in [Vector2(-10, -6), Vector2(7, -14), Vector2(12, 5)]:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -12), p + Vector2(6, 3), p + Vector2(-6, 3)]), Color(0.16, 0.1, 0.25, 1))
		draw_circle(p, 2.5, Color(1.0, 0.45, 0.15, 1))

func _draw_essencia() -> void:
	draw_circle(Vector2(0, -6), 20, Color(0.35, 1.0, 0.8, 0.35))
	draw_circle(Vector2(0, -6), 12, Color(0.35, 1.0, 0.8, 0.9))
	draw_circle(Vector2(-4, -11), 4, Color.WHITE)
	for ang in [0.0, 72.0, 144.0, 216.0, 288.0]:
		var dir = Vector2.from_angle(deg_to_rad(ang))
		draw_circle(dir * 24 + Vector2(0, -6), 3.5, Color(0.5, 1.0, 0.85, 0.9))
