extends CanvasLayer

@onready var _wood_label: Label = $WoodLabel
@onready var _stone_label: Label = $StoneLabel
@onready var _casa_btn: Button = $BuildPanel/BuildButtons/CasaButton
@onready var _deposito_btn: Button = $BuildPanel/BuildButtons/DepositoButton
@onready var _aviso_label: Label = $AvisoLabel

var _inventario: InventarioSystem
var _construcao_sys: ConstrucaoSystem
var _timer_aviso: float = 0.0

func _ready() -> void:
	_inventario = get_node("/root/Main/InventarioSystem")
	_construcao_sys = get_node("/root/Main/ConstrucaoSystem")
	
	_inventario.mudou.connect(_on_inventario_mudou)
	_construcao_sys.aviso_exibido.connect(_on_aviso_exibido)
	
	_casa_btn.pressed.connect(_on_casa_pressed)
	_deposito_btn.pressed.connect(_on_deposito_pressed)
	
	_atualizar_tudo()

func _on_inventario_mudou(_item_id: String, _quantidade: int) -> void:
	_atualizar_tudo()

func _atualizar_tudo() -> void:
	var wood = _inventario.consultar("wood")
	var stone = _inventario.consultar("stone")
	
	_wood_label.text = str(wood)
	_stone_label.text = str(stone)
	
	# Atualiza estado dos botões conforme recursos
	_casa_btn.disabled = (wood < 3)
	_deposito_btn.disabled = (wood < 2 or stone < 2)

func _on_casa_pressed() -> void:
	_construcao_sys.iniciar_modo_construcao("casa")

func _on_deposito_pressed() -> void:
	_construcao_sys.iniciar_modo_construcao("deposito")

func _on_aviso_exibido(msg: String) -> void:
	_aviso_label.text = msg
	_aviso_label.visible = true
	_timer_aviso = 3.0

func _process(delta: float) -> void:
	if _aviso_label.visible:
		_timer_aviso -= delta
		if _timer_aviso <= 0:
			_aviso_label.visible = false
