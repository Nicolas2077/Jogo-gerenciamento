extends CanvasLayer

@onready var _wood_label: Label = $WoodLabel
@onready var _stone_label: Label = $StoneLabel
@onready var _comida_label: Label = $ComidaLabel
@onready var _casa_btn: Button = $BuildPanel/BuildButtons/CasaButton
@onready var _deposito_btn: Button = $BuildPanel/BuildButtons/DepositoButton
@onready var _fazenda_btn: Button = $BuildPanel/BuildButtons/FazendaButton
@onready var _contratar_btn: Button = $BuildPanel/BuildButtons/ContratarButton
@onready var _novo_jogo_btn: Button = $BuildPanel/BuildButtons/NovoJogoButton
@onready var _aviso_label: Label = $AvisoLabel
@onready var _trabalhadores_label: Label = $TrabalhadoresLabel

# Painel de informacoes da construcao (mostrado antes de posicionar)
@onready var _info_panel: Panel = $InfoPanel
@onready var _info_nome: Label = $InfoPanel/NomeLabel
@onready var _info_descricao: Label = $InfoPanel/DescricaoLabel
@onready var _info_custo: Label = $InfoPanel/CustoLabel
@onready var _info_efeito: Label = $InfoPanel/EfeitoLabel
@onready var _info_posicionar_btn: Button = $InfoPanel/PosicionarButton

var _inventario: InventarioSystem
var _construcao_sys: ConstrucaoSystem
var _custo_contratacao
var _timer_aviso: float = 0.0
var _building_em_info: String = ""  # id da construcao sendo mostrada no painel

func _ready() -> void:
	_inventario = get_node("/root/Main/InventarioSystem")
	_construcao_sys = get_node("/root/Main/ConstrucaoSystem")

	_inventario.mudou.connect(_on_inventario_mudou)
	_construcao_sys.aviso_exibido.connect(_on_aviso_exibido)

	_casa_btn.pressed.connect(_on_casa_pressed)
	_deposito_btn.pressed.connect(_on_deposito_pressed)
	_fazenda_btn.pressed.connect(_on_fazenda_pressed)
	_contratar_btn.pressed.connect(_on_contratar_pressed)
	_novo_jogo_btn.pressed.connect(_on_novo_jogo_pressed)
	_info_posicionar_btn.pressed.connect(_on_info_posicionar_pressed)

	_custo_contratacao = load("res://scripts/data/contratacao.tres")
	_info_panel.visible = false
	_atualizar_tudo()

func _on_inventario_mudou(_item_id: String, _quantidade: int) -> void:
	_atualizar_tudo()

func _atualizar_tudo() -> void:
	var wood = _inventario.consultar("wood")
	var stone = _inventario.consultar("stone")
	var comida = _inventario.consultar("comida")

	_wood_label.text = str(wood)
	_stone_label.text = str(stone)
	_comida_label.text = str(comida)

	# Atualiza estado dos botoes conforme recursos
	var def_casa = _construcao_sys.building_definitions["casa"]
	var def_deposito = _construcao_sys.building_definitions["deposito"]
	var def_fazenda = _construcao_sys.building_definitions["fazenda"]

	_casa_btn.disabled = (wood < def_casa.custo["wood"])
	_deposito_btn.disabled = (wood < def_deposito.custo["wood"] or stone < def_deposito.custo["stone"])
	_fazenda_btn.disabled = (wood < def_fazenda.custo["wood"] or stone < def_fazenda.custo["stone"])

func _mostrar_info_panel(building_id: String) -> void:
	var def = _construcao_sys.building_definitions[building_id]
	if not def:
		return

	_building_em_info = building_id
	_info_nome.text = def.nome
	_info_descricao.text = def.descricao

	# Monta texto do custo
	var custo_txt = ""
	for res_id in def.custo.keys():
		var qtd = def.custo[res_id]
		var tem = _inventario.consultar(res_id)
		var cor = "[color=green]" if tem >= qtd else "[color=red]"
		custo_txt += cor + res_id + ": " + str(qtd) + " [/color]   "
	_info_custo.text = "Custo: " + custo_txt

	_info_efeito.text = "Efeito: " + def.efeito
	_info_panel.visible = true

func _esconder_info_panel() -> void:
	_info_panel.visible = false
	_building_em_info = ""

func _on_casa_pressed() -> void:
	if _construcao_sys.modo_construcao_ativo != "":
		_construcao_sys.cancelar_modo_construcao()
	_esconder_info_panel()
	_mostrar_info_panel("casa")

func _on_deposito_pressed() -> void:
	if _construcao_sys.modo_construcao_ativo != "":
		_construcao_sys.cancelar_modo_construcao()
	_esconder_info_panel()
	_mostrar_info_panel("deposito")

func _on_fazenda_pressed() -> void:
	if _construcao_sys.modo_construcao_ativo != "":
		_construcao_sys.cancelar_modo_construcao()
	_esconder_info_panel()
	_mostrar_info_panel("fazenda")

func _on_info_posicionar_pressed() -> void:
	if _building_em_info != "":
		_construcao_sys.iniciar_modo_construcao(_building_em_info)
	_esconder_info_panel()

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

func _unhandled_input(event: InputEvent) -> void:
	if not _info_panel.visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_esconder_info_panel()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_esconder_info_panel()

	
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
	_esconder_info_panel()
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
