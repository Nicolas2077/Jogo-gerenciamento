extends CanvasLayer

@onready var _wood_label: Label = $WoodLabel
@onready var _stone_label: Label = $StoneLabel
@onready var _casa_btn: Button = $BuildPanel/BuildButtons/CasaButton
@onready var _deposito_btn: Button = $BuildPanel/BuildButtons/DepositoButton
@onready var _contratar_btn: Button = $BuildPanel/BuildButtons/ContratarButton
@onready var _novo_jogo_btn: Button = $BuildPanel/BuildButtons/NovoJogoButton
@onready var _aviso_label: Label = $AvisoLabel
@onready var _trabalhadores_label: Label = $TrabalhadoresLabel

var _inventario: InventarioSystem
var _construcao_sys: ConstrucaoSystem
var _custo_contratacao
var _timer_aviso: float = 0.0

func _ready() -> void:
	_inventario = get_node("/root/Main/InventarioSystem")
	_construcao_sys = get_node("/root/Main/ConstrucaoSystem")
	
	_inventario.mudou.connect(_on_inventario_mudou)
	_construcao_sys.aviso_exibido.connect(_on_aviso_exibido)
	
	_casa_btn.pressed.connect(_on_casa_pressed)
	_deposito_btn.pressed.connect(_on_deposito_pressed)
	_contratar_btn.pressed.connect(_on_contratar_pressed)
	_novo_jogo_btn.pressed.connect(_on_novo_jogo_pressed)

	_custo_contratacao = load("res://scripts/data/contratacao.tres")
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

	_atualizar_trabalhadores()

func _atualizar_trabalhadores() -> void:
	var texto = "Trabalhadores: %d/%d" % [_construcao_sys.trabalhadores_atual, _construcao_sys.limite_trabalhadores]
	if _trabalhadores_label.text != texto:
		_trabalhadores_label.text = texto

	var custo = _custo_contratacao.custo
	var custo_wood = custo["wood"] if custo.has("wood") else 0
	var custo_stone = custo["stone"] if custo.has("stone") else 0
	var wood = _inventario.consultar("wood")
	var stone = _inventario.consultar("stone")
	var no_limite = _construcao_sys.trabalhadores_atual >= _construcao_sys.limite_trabalhadores
	var sem_recursos = wood < custo_wood or stone < custo_stone
	_contratar_btn.disabled = no_limite or sem_recursos

func _on_contratar_pressed() -> void:
	_construcao_sys.contratar_trabalhador()

func _on_novo_jogo_pressed() -> void:
	var dialogo = ConfirmationDialog.new()
	dialogo.title = "Novo jogo"
	dialogo.dialog_text = "Apagar o save e recomeçar do zero?"
	dialogo.ok_button_text = "Recomeçar"
	dialogo.cancel_button_text = "Cancelar"
	add_child(dialogo)
	dialogo.confirmed.connect(func():
		var save = get_node_or_null("/root/Main/SaveSystem")
		if save:
			save.novo_jogo()
		_on_aviso_exibido("Novo jogo iniciado!")
		dialogo.queue_free())
	dialogo.canceled.connect(func(): dialogo.queue_free())
	dialogo.popup_centered()
