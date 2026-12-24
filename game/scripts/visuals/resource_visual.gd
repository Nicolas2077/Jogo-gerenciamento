extends Node2D

## Resource visual: tree with trunk/foliage, rock with rock shape
## Collect effect: sway + floating number "+1 wood"/"+1 stone"
## Depleted: simple fade/shrink effect
## Pure visual - attaches to ResourceNode

@export var resource_type: String = "wood"  # "wood" or "stone"

var _parent_resource: ResourceNode
var _sway_amount: float = 0.0
var _collect_effects: Array[Dictionary] = []
var _depleting: bool = false
var _deplete_timer: float = 0.0

func _ready() -> void:
	_parent_resource = get_parent() as ResourceNode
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
	else:
		_draw_rock()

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

func _on_esgotado(node: ResourceNode) -> void:
	_depleting = true
	_deplete_timer = 0.0

func _on_renasceu(node: ResourceNode) -> void:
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