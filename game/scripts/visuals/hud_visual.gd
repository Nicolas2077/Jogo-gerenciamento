extends CanvasLayer

@onready var _wood_label: Label = $WoodLabel
@onready var _stone_label: Label = $StoneLabel
@onready var _comida_label: Label = $ComidaLabel
@onready var _casa_btn: Button = $BuildPanel/BuildButtons/CasaButton
@onready var _deposito_btn: Button = $BuildPanel/BuildButtons/DepositoButton
@onready var _fazenda_btn: Button = $BuildPanel/BuildButtons/FazendaButton
@onready var _contratar_btn: Button = $BuildPanel/BuildButtons/ContratarButton
@onready var _novo_jogo_btn: Button = $BuildPanel/BuildButtons/NovoJogoButton
@onready var _machadinha_btn: Button = $BuildPanel/BuildButtons/MachadinhaButton
@onready var _picareta_btn: Button = $BuildPanel/BuildButtons/PicaretaButton
@onready var _aviso_label: Label = $AvisoLabel
@onready var _trabalhadores_label: Label = $TrabalhadoresLabel
@onready var _objetivo_label: Label = $ObjetivoLabel

# Painel de informacoes da construcao (mostrado antes de posicionar)
@onready var _info_panel: Panel = $InfoPanel
@onready var _info_nome: Label = $InfoPanel/NomeLabel
@onready var _info_descricao: Label = $InfoPanel/DescricaoLabel
@onready var _info_custo: Label = $InfoPanel/CustoLabel
@onready var _info_efeito: Label = $InfoPanel/EfeitoLabel
@onready var _info_posicionar_btn: Button = $InfoPanel/PosicionarButton

var _inventario: InventarioSystem
var _construcao_sys: ConstrucaoSystem
var _ferramenta_sys = null
var _objetivo_sys = null
var _custo_contratacao
var _timer_aviso: float = 0.0
var _timer_conclusao: float = 0.0
var _building_em_info: String = ""  # id da construcao sendo mostrada no painel

func _ready() -> void:
	_inventario = get_node("/root/Main/InventarioSystem")
	_construcao_sys = get_node("/root/Main/ConstrucaoSystem")
	_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	_objetivo_sys = get_node_or_null("/root/Main/ObjetivoSystem")

	_inventario.mudou.connect(_on_inventario_mudou)
	_construcao_sys.aviso_exibido.connect(_on_aviso_exibido)
	if _ferramenta_sys:
		_ferramenta_sys.aviso_exibido.connect(_on_aviso_exibido)
	if _objetivo_sys:
		_objetivo_sys.objetivo_atualizado.connect(_on_objetivo_atualizado)
		_objetivo_sys.objetivo_concluido.connect(_on_objetivo_concluido)
		_objetivo_sys.todos_objetivos_concluidos.connect(_on_todos_objetivos_concluidos)

	_casa_btn.pressed.connect(_on_casa_pressed)
	_deposito_btn.pressed.connect(_on_deposito_pressed)
	_fazenda_btn.pressed.connect(_on_fazenda_pressed)
	_contratar_btn.pressed.connect(_on_contratar_pressed)
	_novo_jogo_btn.pressed.connect(_on_novo_jogo_pressed)
	_info_posicionar_btn.pressed.connect(_on_info_posicionar_pressed)
	_machadinha_btn.pressed.connect(_on_machadinha_pressed)
	_picareta_btn.pressed.connect(_on_picareta_pressed)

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

	# Botoes de ferramentas: desabilita se ja tem ou sem recursos
	if _ferramenta_sys:
		var custo_mach = _ferramenta_sys.custo_de("machadinha")
		var tem_mach = _ferramenta_sys.tem("machadinha")
		var custo_mach_wood = 0
		var custo_mach_stone = 0
		if custo_mach.has("wood"):
			custo_mach_wood = custo_mach["wood"]
		if custo_mach.has("stone"):
			custo_mach_stone = custo_mach["stone"]
		var sem_rec_mach = wood < custo_mach_wood or stone < custo_mach_stone
		_machadinha_btn.disabled = tem_mach or sem_rec_mach

		var custo_pic = _ferramenta_sys.custo_de("picareta")
		var tem_pic = _ferramenta_sys.tem("picareta")
		var custo_pic_wood = 0
		var custo_pic_stone = 0
		if custo_pic.has("wood"):
			custo_pic_wood = custo_pic["wood"]
		if custo_pic.has("stone"):
			custo_pic_stone = custo_pic["stone"]
		var sem_rec_pic = wood < custo_pic_wood or stone < custo_pic_stone
		_picareta_btn.disabled = tem_pic or sem_rec_pic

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

func _on_objetivo_atualizado(descricao: String, progresso: int, necessario: int) -> void:
	_objetivo_label.text = descricao + " " + str(progresso) + "/" + str(necessario)

func _on_objetivo_concluido(id: String, recompensa: Dictionary) -> void:
	var msg = "Objetivo concluido! Recompensa: "
	var primeiro: bool = true
	for res_id in recompensa.keys():
		if not primeiro:
			msg += ", "
		msg += res_id + ": " + str(recompensa[res_id])
		primeiro = false
	_aviso_label.text = msg
	_aviso_label.visible = true
	_timer_aviso = 3.0
	_timer_conclusao = 3.0

func _on_todos_objetivos_concluidos() -> void:
	_objetivo_label.text = "Objetivos concluidos"
	_aviso_label.text = "Todos os objetivos foram completados!"
	_aviso_label.visible = true
	_timer_aviso = 3.0

func _process(delta: float) -> void:
	if _aviso_label.visible:
		_timer_aviso -= delta
		if _timer_aviso <= 0:
			_aviso_label.visible = false
	if _timer_conclusao > 0:
		_timer_conclusao -= delta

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

func _on_machadinha_pressed() -> void:
	_esconder_info_panel()
	if _ferramenta_sys:
		_ferramenta_sys.comprar("machadinha")

func _on_picareta_pressed() -> void:
	_esconder_info_panel()
	if _ferramenta_sys:
		_ferramenta_sys.comprar("picareta")
