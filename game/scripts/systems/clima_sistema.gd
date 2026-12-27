extends CanvasLayer
class_name ClimaSystem

## Chuva de tempos em tempos: acelera a Horta, mas a chama do
## Espirito gasta Folego mais rapido molhada.

@export var intervalo_clima: float = 90.0
@export var duracao_chuva: float = 30.0
@export var chance_chuva: float = 0.45

var chovendo: bool = false
var _timer: float = 0.0
var _veu: ColorRect
var _rotulo: Label

func _ready() -> void:
	layer = 5
	_veu = ColorRect.new()
	_veu.color = Color(0.35, 0.5, 0.85, 0.16)
	_veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veu.visible = false
	add_child(_veu)
	_rotulo = Label.new()
	_rotulo.position = Vector2(1040, 10)
	_rotulo.add_theme_color_override("font_color", Color(0.65, 0.8, 1.0))
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rotulo)
	_timer = intervalo_clima

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		if chovendo:
			parar_chuva()
			_timer = intervalo_clima
		elif randf() < chance_chuva:
			comecar_chuva()
			_timer = duracao_chuva
		else:
			_timer = intervalo_clima

func comecar_chuva() -> void:
	chovendo = true
	_veu.visible = true
	_rotulo.text = "Chuva: Horta rapida, Folego gasta mais"
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	if construcao:
		construcao.emit_signal("aviso_exibido", "Comecou a chover!")

func parar_chuva() -> void:
	chovendo = false
	_veu.visible = false
	_rotulo.text = ""
