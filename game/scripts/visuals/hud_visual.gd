extends CanvasLayer

@onready var _wood_label: Label = $WoodLabel
@onready var _stone_label: Label = $StoneLabel
@onready var _comida_label: Label = $ComidaLabel
@onready var _ferro_label: Label = $FerroLabel
@onready var _tabua_label: Label = $TabuaLabel
@onready var _essencia_label: Label = $EssenciaLabel
@onready var _vida_label: Label = $VidaLabel
@onready var _folego_label: Label = $FolegoLabel
@onready var _casa_btn: Button = $BuildPanel/BuildButtons/CasaButton
@onready var _deposito_btn: Button = $BuildPanel/BuildButtons/DepositoButton
@onready var _fazenda_btn: Button = $BuildPanel/BuildButtons/FazendaButton
@onready var _fogueira_btn: Button = $BuildPanel/BuildButtons/FogueiraButton
@onready var _novo_jogo_btn: Button = $BuildPanel/BuildButtons/NovoJogoButton
@onready var _machadinha_btn: Button = $BuildPanel/BuildButtons/MachadinhaButton
@onready var _picareta_btn: Button = $BuildPanel/BuildButtons/PicaretaButton
@onready var _ponte_btn: Button = $BuildPanel/BuildButtons/PonteButton
@onready var _serraria_btn: Button = $BuildPanel/BuildButtons/SerrariaButton
@onready var _pedreira_btn: Button = $BuildPanel/BuildButtons/PedreiraButton
@onready var _moinho_btn: Button = $BuildPanel/BuildButtons/MoinhoButton
@onready var _espada_btn: Button = $BuildPanel/BuildButtons/EspadaButton
@onready var _ponte2_btn: Button = $BuildPanel/BuildButtons/Ponte2Button
@onready var _tec_coleta_btn: Button = $BuildPanel/BuildButtons/TecColetaButton
@onready var _tec_defesa_btn: Button = $BuildPanel/BuildButtons/TecDefesaButton
@onready var _tec_agri_btn: Button = $BuildPanel/BuildButtons/TecAgriButton
@onready var _cristal_label: Label = $CristalLabel
@onready var _periodo_label: Label = $PeriodoLabel
@onready var _missao_label: Label = $MissaoLabel
@onready var _aviso_label: Label = $AvisoLabel
@onready var _guardioes_label: Label = $GuardioesLabel
@onready var _objetivo_label: Label = $ObjetivoLabel

# Painel de informacoes da construcao (mostrado antes de posicionar)
@onready var _info_panel: Panel = $InfoPanel
@onready var _info_nome: Label = $InfoPanel/NomeLabel
@onready var _info_descricao: Label = $InfoPanel/DescricaoLabel
@onready var _info_custo: Label = $InfoPanel/CustoLabel
@onready var _info_efeito: Label = $InfoPanel/EfeitoLabel
@onready var _info_posicionar_btn: Button = $InfoPanel/PosicionarButton

var _inventario = null
var _construcao_sys = null
var _ferramenta_sys = null
var _objetivo_sys = null
var _timer_aviso: float = 0.0
var _timer_conclusao: float = 0.0
var _timer_textos: float = 0.0
var _building_em_info: String = ""  # id da construcao sendo mostrada no painel

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_construcao_sys = get_node_or_null("/root/Main/ConstrucaoSystem")
	_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	_objetivo_sys = get_node_or_null("/root/Main/ObjetivoSystem")
	# Layout antes das conexoes: a HUD monta mesmo se algum sistema falhar.
	_montar_hud_completa()
	get_viewport().size_changed.connect(_aplicar_ancoras)
	_aplicar_ancoras()

	if _inventario and _inventario.has_signal("mudou"):
		_inventario.mudou.connect(_on_inventario_mudou)
	if _construcao_sys and _construcao_sys.has_signal("aviso_exibido"):
		_construcao_sys.aviso_exibido.connect(_on_aviso_exibido)
	if _ferramenta_sys and _ferramenta_sys.has_signal("aviso_exibido"):
		_ferramenta_sys.aviso_exibido.connect(_on_aviso_exibido)
	if _objetivo_sys and _objetivo_sys.has_signal("objetivo_atualizado"):
		_objetivo_sys.objetivo_atualizado.connect(_on_objetivo_atualizado)
		_objetivo_sys.objetivo_concluido.connect(_on_objetivo_concluido)
		_objetivo_sys.todos_objetivos_concluidos.connect(_on_todos_objetivos_concluidos)

	_casa_btn.pressed.connect(_on_casa_pressed)
	_deposito_btn.pressed.connect(_on_deposito_pressed)
	_fazenda_btn.pressed.connect(_on_fazenda_pressed)
	_fogueira_btn.pressed.connect(func(): _on_construcao_pressed("fogueira"))
	_novo_jogo_btn.pressed.connect(_on_novo_jogo_pressed)
	_info_posicionar_btn.pressed.connect(_on_info_posicionar_pressed)
	_machadinha_btn.pressed.connect(_on_machadinha_pressed)
	_picareta_btn.pressed.connect(_on_picareta_pressed)
	_ponte_btn.pressed.connect(func(): _on_construcao_pressed("ponte"))
	_serraria_btn.pressed.connect(func(): _on_construcao_pressed("serraria"))
	_pedreira_btn.pressed.connect(func(): _on_construcao_pressed("pedreira"))
	_moinho_btn.pressed.connect(func(): _on_construcao_pressed("moinho"))
	_espada_btn.pressed.connect(_on_espada_pressed)
	_ponte2_btn.pressed.connect(func(): _on_construcao_pressed("ponte2"))
	_tec_coleta_btn.pressed.connect(func(): _on_pesquisar_pressed("coleta_eficiente"))
	_tec_defesa_btn.pressed.connect(func(): _on_pesquisar_pressed("defesa"))
	_tec_agri_btn.pressed.connect(func(): _on_pesquisar_pressed("agricultura"))
	var tec_sys = get_node_or_null("/root/Main/TecnologiaSystem")
	if tec_sys and tec_sys.has_signal("aviso_exibido"):
		tec_sys.aviso_exibido.connect(_on_aviso_exibido)

	_info_panel.visible = false
	for nome_sistema in ["OficinaSystem", "EncomendasSystem", "HabilidadesSystem", "EquipamentosSystem", "ConsumiveisSystem", "EventosSystem", "DialogoSystem", "LogisticaSystem", "DesafiosSystem", "CriaturasSystem"]:
		var sistema = get_node_or_null("/root/Main/" + nome_sistema)
		if sistema and sistema.has_signal("aviso_exibido"):
			sistema.aviso_exibido.connect(_on_aviso_exibido)
	_atualizar_tudo()
	_atualizar_paineis()

func _on_inventario_mudou(_item_id: String, _quantidade: int) -> void:
	_atualizar_tudo()

func _atualizar_tudo() -> void:
	var wood = _inventario.consultar("wood")
	var stone = _inventario.consultar("stone")
	var comida = _inventario.consultar("comida")

	_wood_label.text = str(wood)
	_stone_label.text = str(stone)
	_comida_label.text = str(comida)
	_ferro_label.text = str(_inventario.consultar("ferro"))
	_tabua_label.text = str(_inventario.consultar("tabua"))
	_essencia_label.text = str(_inventario.consultar("essencia"))
	# Botoes das construcoes novas: apagados sem recurso, clicaveis p/ info
	for par in [[_ponte_btn, "ponte"], [_serraria_btn, "serraria"], [_pedreira_btn, "pedreira"], [_moinho_btn, "moinho"], [_ponte2_btn, "ponte2"], [_fogueira_btn, "fogueira"]]:
		var def_nova = _construcao_sys.building_definitions[par[1]]
		var falta = false
		for res_id in def_nova.custo.keys():
			if _inventario.consultar(res_id) < def_nova.custo[res_id]:
				falta = true
		par[0].modulate = Color(0.55, 0.55, 0.55) if falta else Color.WHITE
	if _ferramenta_sys:
		_espada_btn.disabled = _ferramenta_sys.tem("espada") or not _ferramenta_sys.pode_comprar("espada")

	# Atualiza estado dos botoes conforme recursos
	var def_casa = _construcao_sys.building_definitions["casa"]
	var def_deposito = _construcao_sys.building_definitions["deposito"]
	var def_fazenda = _construcao_sys.building_definitions["fazenda"]

	_casa_btn.modulate = Color(0.55, 0.55, 0.55) if wood < def_casa.custo["wood"] else Color.WHITE
	_deposito_btn.modulate = Color(0.55, 0.55, 0.55) if (wood < def_deposito.custo["wood"] or stone < def_deposito.custo["stone"]) else Color.WHITE
	_fazenda_btn.modulate = Color(0.55, 0.55, 0.55) if (wood < def_fazenda.custo["wood"] or stone < def_fazenda.custo["stone"]) else Color.WHITE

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
		custo_txt += res_id + ": " + str(tem) + "/" + str(qtd) + ("  " if tem >= qtd else " (FALTA)  ")
	_info_custo.text = "Custo: " + custo_txt

	_info_efeito.text = "Efeito: " + def.efeito
	var nivel_req = int(def.get("nivel_clareira")) if def.get("nivel_clareira") != null else 1
	if nivel_clareira() < nivel_req:
		_info_efeito.text += "\nBloqueado: Árvore Anciã nível " + str(nivel_req) + " (atual " + str(nivel_clareira()) + "). Atravesse pontes para evoluir."
		_info_posicionar_btn.disabled = true
	else:
		_info_posicionar_btn.disabled = false
	_info_panel.visible = true

func _esconder_info_panel() -> void:
	_info_panel.visible = false
	_building_em_info = ""

func _on_construcao_pressed(building_id: String) -> void:
	if _construcao_sys.modo_construcao_ativo != "":
		_construcao_sys.cancelar_modo_construcao()
	_esconder_info_panel()
	_mostrar_info_panel(building_id)

func _on_pesquisar_pressed(tec_id: String) -> void:
	_esconder_info_panel()
	var tec_sys = get_node_or_null("/root/Main/TecnologiaSystem")
	if tec_sys:
		tec_sys.pesquisar(tec_id)
	_atualizar_tudo()

func _on_espada_pressed() -> void:
	_esconder_info_panel()
	if _ferramenta_sys:
		_ferramenta_sys.comprar("espada")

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
	if _aviso_balao:
		_aviso_balao.visible = true
	_timer_aviso = 3.0

func _on_objetivo_atualizado(descricao: String, progresso: int, necessario: int) -> void:
	_objetivo_label.text = "◆ " + descricao + "  " + str(progresso) + "/" + str(necessario)

func _on_objetivo_concluido(id: String, recompensa: Dictionary) -> void:
	var msg = "Objetivo concluido! Recompensa: "
	var primeiro: bool = true
	for res_id in recompensa.keys():
		if not primeiro:
			msg += ", "
		msg += res_id + ": " + str(recompensa[res_id])
		primeiro = false
	_on_aviso_exibido(msg)
	_timer_conclusao = 3.0

func _on_todos_objetivos_concluidos() -> void:
	_objetivo_label.text = "◆ Objetivos concluidos"
	_on_aviso_exibido("Todos os objetivos foram completados!")

func _process(delta: float) -> void:
	if _aviso_label.visible:
		_timer_aviso -= delta
		if _timer_aviso <= 0:
			_aviso_label.visible = false
			if _aviso_balao:
				_aviso_balao.visible = false
	_timer_estado_botoes -= delta
	if _timer_estado_botoes <= 0.0:
		_timer_estado_botoes = 0.5
		_atualizar_estado_botoes()
		_atualizar_tarefas_desafios()
	if _timer_conclusao > 0:
		_timer_conclusao -= delta

	# Performance: textos da HUD atualizam 7x/s, nao todo frame
	# (reescrever Label todo frame forca reshape/layout sem mudar nada).
	_timer_textos -= delta
	if _timer_textos > 0.0:
		return
	_timer_textos = 0.15
	_atualizar_guardioes()
	_atualizar_layout_xp()
	_cristal_label.text = "Cristal: " + str(_inventario.consultar("cristal"))
	var dia_noite = get_node_or_null("/root/Main/DiaNoiteSystem")
	if dia_noite:
		_periodo_label.text = dia_noite.nome_periodo()
	var missoes = get_node_or_null("/root/Main/MissoesSystem")
	if missoes:
		_missao_label.text = missoes.texto_hud()
	if _recursos2_label:
		_recursos2_label.text = "Ferramenta: %d   Coracao de Madeira: %d   Gelo Eterno: %d   Obsidiana: %d   Essencia Conc.: %d" % [_inventario.consultar("ferramenta"), _inventario.consultar("peca_robo"), _inventario.consultar("gelo_eterno"), _inventario.consultar("obsidiana"), _inventario.consultar("essencia_concentrada")]
	var eventos = get_node_or_null("/root/Main/EventosSystem")
	if eventos and _evento_label:
		var nome_evento = eventos.nome_ativo()
		_evento_label.text = ("Evento: " + nome_evento) if nome_evento != "" else ""
		if _mercador_btn:
			_mercador_btn.visible = eventos.ativo("mercador_visitante")
	var encomendas = get_node_or_null("/root/Main/EncomendasSystem")
	if encomendas and _encomenda_label:
		_encomenda_label.text = encomendas.texto_hud()
	var tec_sys2 = get_node_or_null("/root/Main/TecnologiaSystem")
	if tec_sys2:
		_tec_coleta_btn.disabled = not tec_sys2.pode_pesquisar("coleta_eficiente")
		_tec_defesa_btn.disabled = not tec_sys2.pode_pesquisar("defesa")
		_tec_agri_btn.disabled = not tec_sys2.pode_pesquisar("agricultura")
	var player = get_node_or_null("/root/Main/Player")
	if player:
		_vida_label.text = "Vida: %d/%d" % [player.vida, player.vida_maxima]
		_folego_label.text = "Fôlego: %d" % int(player.folego)
		if player.folego <= 0.0:
			_folego_label.add_theme_color_override("font_color", Color(1, 0.25, 0.25))
			_folego_label.text = "SEM FÔLEGO! Volte à Fogueira!"
		elif player.folego < 30.0:
			_folego_label.add_theme_color_override("font_color", Color(1, 0.75, 0.25))
		else:
			_folego_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.85))

func _unhandled_input(event: InputEvent) -> void:
	var dialogo = get_node_or_null("/root/Main/DialogoSystem")
	if dialogo and dialogo.aberto():
		if event.is_action_pressed("cancelar") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
			dialogo.fechar()
		elif event.is_action_pressed("interagir") or event.is_action_pressed("coletar_atacar") or (event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
			dialogo.avancar()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			selecionar_slot(int(event.keycode - KEY_1))
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_BRACKETLEFT:
			selecionar_slot(maxi(_slot_selecionado - 1, 0))
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_BRACKETRIGHT:
			selecionar_slot(_slot_selecionado + 1)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("abrir_construcao"):
		_alternar_painel_lateral()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("cancelar"):
		for painel in [_hab_panel, _equip_panel, _ordens_panel, _construir_panel, _mochila_panel, _saberes_panel, _ilhas_panel, _ajuda_panel, _tarefas_panel, _desafios_panel]:
			if painel and painel.visible:
				painel.visible = false
				get_viewport().set_input_as_handled()
				return
	if not _info_panel.visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_esconder_info_panel()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_esconder_info_panel()

	
func _atualizar_guardioes() -> void:
	var texto = "Guardiões: %d/%d" % [_construcao_sys.guardioes_atual(), _construcao_sys.limite_guardioes]
	if _inventario and _inventario.has_method("capacidade"):
		texto += "  ·  Armazenamento: %d/%d (Celeiro aumenta)" % [_inventario.armazenamento_usado(), _inventario.capacidade()]
	if _guardioes_label.text != texto:
		_guardioes_label.text = texto

## --- Interacao por proximidade: baloezinhos junto ao alvo ---
## Chegar perto de construcao/NPC/ponte mostra as opcoes ali mesmo:
## [E] faz a acao, segurar [E] move a construcao. Queimar Comida
## so acontece na Fogueira/Moinho, chegando perto com o item.
var _ctx_opcoes: Array = []
var _ctx_alvo = null
var _ctx_assinatura: String = ""
var _prompt_vbox: VBoxContainer
var _barras_pool: Array = []

const _NOMES_ITEM := {"wood": "Madeira", "stone": "Pedra", "comida": "Comida", "ferro": "Ferro",
	"tabua": "Tábua", "essencia": "Essência", "cristal": "Cristal", "resina": "Resina",
	"ferramenta": "Ferramenta", "peca_robo": "Coração de Madeira", "gelo_eterno": "Gelo Eterno",
	"obsidiana": "Obsidiana", "essencia_concentrada": "Essência Concentrada", "mel": "Mel",
	"cogumelo": "Cogumelo", "fibra": "Fibra", "argila": "Argila", "vidro": "Vidro",
	"carvao": "Carvão", "ouro": "Ouro", "prata": "Prata", "perola": "Pérola", "erva": "Erva",
	"semente": "Semente", "flor_luminosa": "Flor Luminosa", "osso": "Osso", "couro_casca": "Couro de Casca",
	"ambar": "Âmbar", "sal": "Sal", "agua_pura": "Água Pura", "areia": "Areia",
	"adubo": "Adubo da Floresta"}

func _nome_item(item_id: String) -> String:
	return str(_NOMES_ITEM.get(item_id, item_id))

func _icone_do_item(item_id: String) -> Array:
	match item_id:
		"wood": return ["madeira", Color(0.55, 0.38, 0.2)]
		"stone", "ferro", "obsidiana", "carvao": return ["pedra", Color(0.6, 0.6, 0.65)]
		"comida", "mel", "cogumelo", "adubo": return ["comida", Color(0.55, 0.75, 0.35)]
		"essencia", "essencia_concentrada": return ["essencia", Color(0.55, 0.9, 0.75)]
		"cristal", "gelo_eterno", "perola", "vidro": return ["cristal", Color(0.65, 0.8, 1.0)]
		"tabua", "ferramenta", "peca_robo": return ["tabua", Color(0.8, 0.62, 0.38)]
		_: return ["resina", Color(0.95, 0.7, 0.3)]

func _custo_texto(custo: Dictionary) -> String:
	var partes: Array[String] = []
	for res_id in custo.keys():
		partes.append(str(int(custo[res_id])) + " " + _nome_item(str(res_id)))
	return ", ".join(partes)

func _tem_custo(custo: Dictionary) -> bool:
	if not _inventario:
		return false
	for res_id in custo.keys():
		if _inventario.consultar(str(res_id)) < int(custo[res_id]):
			return false
	return true

## Opcoes contextuais do alvo mais perto do Espirito (vazio longe de tudo).
func opcoes_contextuais() -> Array:
	_ctx_opcoes = []
	_ctx_alvo = null
	var player = get_node_or_null("/root/Main/Player")
	var main = get_node_or_null("/root/Main")
	if not player or not main:
		return _ctx_opcoes
	var dialogo = get_node_or_null("/root/Main/DialogoSystem")
	if dialogo and dialogo.aberto():
		return _ctx_opcoes
	var melhor_dist = 99999.0
	var melhor_tipo = ""
	for npc in get_tree().get_nodes_in_group("npcs"):
		if is_instance_valid(npc):
			var d = player.global_position.distance_to(npc.global_position)
			if d < 190.0 and d < melhor_dist:
				melhor_dist = d
				_ctx_alvo = npc
				melhor_tipo = "npc"
	for guardiao in get_tree().get_nodes_in_group("workers"):
		if is_instance_valid(guardiao):
			var d_guardiao = player.global_position.distance_to(guardiao.global_position)
			if d_guardiao < 150.0 and d_guardiao < melhor_dist:
				melhor_dist = d_guardiao
				_ctx_alvo = guardiao
				melhor_tipo = "guardiao"
	for criatura in get_tree().get_nodes_in_group("criaturas"):
		if is_instance_valid(criatura):
			var d_criatura = player.global_position.distance_to(criatura.global_position)
			if d_criatura < 130.0 and d_criatura < melhor_dist:
				melhor_dist = d_criatura
				_ctx_alvo = criatura
				melhor_tipo = "criatura"
	for item_chao in get_tree().get_nodes_in_group("itens_chao"):
		if is_instance_valid(item_chao):
			var d_item = player.global_position.distance_to(item_chao.global_position)
			if d_item < 110.0 and d_item < melhor_dist:
				melhor_dist = d_item
				_ctx_alvo = item_chao
				melhor_tipo = "item"
	for c in main.get_children():
		var bid = c.get("building_id")
		if bid != null and not c.is_queued_for_deletion() and c.visible:
			var limite = 240.0 if str(bid).begins_with("ponte") else 185.0
			var d = player.global_position.distance_to(c.global_position)
			if d < limite and d < melhor_dist:
				melhor_dist = d
				_ctx_alvo = c
				melhor_tipo = "construcao"
	if _ctx_alvo == null:
		for inimigo in get_tree().get_nodes_in_group("inimigos"):
			if is_instance_valid(inimigo) and player.global_position.distance_to(inimigo.global_position) < 160.0:
				_ctx_alvo = inimigo
				_ctx_opcoes = [{"texto": "[Clique/X] Atacar", "acao": "atacar", "habilitado": true}]
				return _ctx_opcoes
		return _ctx_opcoes
	if melhor_tipo == "guardiao":
		if _ctx_alvo.eh_lutador:
			var proximo_modo = {"lutar_seguir": "Proteger a clareira",
				"lutar_proteger": "Cacar nas outras ilhas",
				"lutar_cacar": "Seguir o Espirito"}.get(_ctx_alvo.ordem, "Proteger a clareira")
			_ctx_opcoes = [{"texto": "[E] Lutador " + _ctx_alvo.name + ": " + _ctx_alvo.nome_modo() + " -> " + proximo_modo + " (vida " + str(_ctx_alvo.vida) + "/" + str(_ctx_alvo.vida_maxima) + ")", "acao": "ciclar_modo_lutador", "habilitado": true},
				{"texto": "Clique no Lutador: modos e reparo com Essencia", "acao": "ordens", "habilitado": true}]
		else:
			_ctx_opcoes = [{"texto": "[E] Ordens de " + _ctx_alvo.name + " (atual: " + _ctx_alvo.nome_modo() + ", " + _ctx_alvo.estado_atual() + ")", "acao": "ordens", "habilitado": true}]
		return _ctx_opcoes
	if melhor_tipo == "criatura":
		_ctx_opcoes = [{"texto": "[E] " + _ctx_alvo.nome_criatura + " - fome " + str(int(_ctx_alvo.fome)) + "% (" + _ctx_alvo.estado_atual() + ")", "acao": "ver_criatura", "habilitado": true}]
		return _ctx_opcoes
	if melhor_tipo == "item":
		var pode = _inventario and _inventario.pode_pegar(str(_ctx_alvo.item_id))
		var texto_item = "[E] Pegar " + _nome_item(str(_ctx_alvo.item_id)) + " x" + str(_ctx_alvo.quantidade)
		if not pode:
			texto_item += " (Mochila cheia)"
		_ctx_opcoes = [{"texto": texto_item, "acao": "pegar_item", "habilitado": pode}]
		return _ctx_opcoes
	if melhor_tipo == "npc":
		var nome_npc = "NPC"
		var dialogo_def = get_node_or_null("/root/Main/DialogoSystem")
		if dialogo_def and dialogo_def.definicoes.has(str(_ctx_alvo.get("npc_id"))):
			nome_npc = dialogo_def.definicoes[str(_ctx_alvo.get("npc_id"))].nome
		_ctx_opcoes = [{"texto": "[E] Falar com " + nome_npc, "acao": "falar", "habilitado": true}]
		return _ctx_opcoes
	var bid2 = str(_ctx_alvo.building_id)
	var def = _construcao_sys.building_definitions.get(bid2) if _construcao_sys else null
	var nome = def.nome if def else bid2
	var primaria = {"texto": "[E] Ver " + nome, "acao": "info", "habilitado": true}
	match bid2:
		"fogueira", "moinho":
			var qtd = int(def.conversao_comida_qtd) if def else 1
			var ess = int(def.conversao_essencia_qtd) if def else 1
			var tem = _inventario.consultar("comida") if _inventario else 0
			if tem >= qtd:
				primaria = {"texto": "[E] Queimar %d Comida -> %d Essência" % [qtd, ess], "acao": "queimar", "habilitado": true}
			else:
				primaria = {"texto": "[E] Queimar %d Comida -> %d Essência (falta Comida: tem %d/%d)" % [qtd, ess, tem, qtd], "acao": "queimar", "habilitado": false}
		"oficina":
			var oficina = get_node_or_null("/root/Main/OficinaSystem")
			var custo = oficina.custo_guardiao() if oficina else {}
			primaria = {"texto": "[E] Montar Guardião (" + _custo_texto(custo) + ")", "acao": "montar_guardiao", "habilitado": _tem_custo(custo)}
		"biblioteca", "laboratorio":
			primaria = {"texto": "[E] Pesquisar saberes", "acao": "pesquisar", "habilitado": true}
		"fazenda":
			if _ctx_alvo.has_method("esta_pronta") and _ctx_alvo.esta_pronta():
				primaria = {"texto": "[E] Colher Comida", "acao": "colher", "habilitado": true}
			else:
				primaria = {"texto": "[E] Ver Horta (" + str(_ctx_alvo.nome_estagio()) + ")", "acao": "info", "habilitado": true}
		"ponte", "ponte2", "ponte3", "ponte4", "ponte5":
			primaria = {"texto": "[E] Atravessar a ponte", "acao": "atravessar", "habilitado": true}
		"porto_pesca":
			primaria = {"texto": "[E] Pescar", "acao": "pescar", "habilitado": true}
		"altar_chama":
			var tem_ess = _inventario and _inventario.consultar("essencia") >= 1
			primaria = {"texto": "[E] Rezar na chama (1 Essência -> Fôlego)", "acao": "rezar", "habilitado": tem_ess}
		"deposito", "celeiro", "bau_grande":
			primaria = {"texto": "[E] Abrir o Celeiro (slots)", "acao": "celeiro", "habilitado": true}
		"comedouro":
			var tem_comida_c = _inventario.consultar("comida") if _inventario else 0
			primaria = {"texto": "[E] Colocar Comida no Comedouro (estoque " + str(_ctx_alvo.estoque_comida) + ", voce tem " + str(tem_comida_c) + ")", "acao": "abastecer_comedouro", "habilitado": tem_comida_c > 0}
		"tronco_flutuante":
			if _ctx_alvo.estoque_total() > 0:
				primaria = {"texto": "[E] Retirar carga do Tronco (" + str(_ctx_alvo.estoque_total()) + " itens)", "acao": "retirar_tronco", "habilitado": true}
			else:
				primaria = {"texto": "[E] Carregar Tronco Flutuante (5 do item mais guardado)", "acao": "carregar_tronco", "habilitado": true}
		"casa", "estabulo_guardioes":
			primaria = {"texto": "[E] Descansar (+Fôlego)", "acao": "descansar", "habilitado": true}
		_:
			if def and def.producao_id != "":
				var item = def.producao_id
				var pode = true
				if def.consome_id != "" and def.consome_qtd > 0 and _inventario.consultar(def.consome_id) < def.consome_qtd:
					if def.producao_alternativa_id != "":
						item = def.producao_alternativa_id
					else:
						pode = false
				var texto_prod = "[E] Produzir " + _nome_item(item) + " agora"
				if not pode:
					texto_prod += " (falta " + _nome_item(def.consome_id) + ")"
				primaria = {"texto": texto_prod, "acao": "produzir", "habilitado": pode}
	_ctx_opcoes = [primaria]
	if not bid2.begins_with("ponte"):
		_ctx_opcoes.append({"texto": "Segure [E] para mover", "acao": "mover", "habilitado": true})
	return _ctx_opcoes

## Executa a opcao contextual: toque = primaria, segurado = mover.
func executar_contextual(segurado: bool) -> bool:
	var opcoes = opcoes_contextuais()
	if opcoes.is_empty() or not is_instance_valid(_ctx_alvo):
		return false
	var alvo = _ctx_alvo
	if segurado:
		for opcao in opcoes:
			if opcao["acao"] == "mover":
				return _construcao_sys.iniciar_mover_construcao(alvo)
		return false
	var opcao = opcoes[0]
	if not opcao["habilitado"]:
		_on_aviso_exibido(str(opcao["texto"]).replace("[E] ", "") + " — ainda não dá.")
		return true
	var player = get_node_or_null("/root/Main/Player")
	match str(opcao["acao"]):
		"ciclar_modo_lutador":
			var proxima_ordem = {"lutar_seguir": "lutar_proteger",
				"lutar_proteger": "lutar_cacar",
				"lutar_cacar": "lutar_seguir"}.get(alvo.ordem, "lutar_proteger")
			alvo.definir_ordem(proxima_ordem)
			_on_aviso_exibido(alvo.name + " agora vai: " + alvo.nome_modo())
		"ordens":
			mostrar_ordens(alvo)
		"ver_criatura":
			_on_aviso_exibido(alvo.nome_criatura + ": fome " + str(int(alvo.fome)) + "%, estado " + alvo.estado_atual() + ". Come do Comedouro e produz Adubo para a Horta.")
		"abastecer_comedouro":
			var coloca = mini(5, _inventario.consultar("comida"))
			if coloca > 0 and _inventario.remover("comida", coloca):
				alvo.estoque_comida = int(alvo.estoque_comida) + coloca
				_on_aviso_exibido("Comedouro abastecido com " + str(coloca) + " Comida. Os bichinhos agradecem!")
		"carregar_tronco":
			_carregar_tronco(alvo)
		"retirar_tronco":
			_retirar_tronco(alvo)
		"pegar_item":
			if _inventario.pegar(str(alvo.item_id), int(alvo.quantidade)):
				alvo.queue_free()
		"falar":
			var dialogo = get_node_or_null("/root/Main/DialogoSystem")
			if dialogo:
				dialogo.iniciar(str(alvo.get("npc_id")))
		"queimar":
			var essencia = alvo.converter_comida(true)
			if essencia > 0:
				_on_aviso_exibido("Comida virou " + str(essencia) + " de Essência! Fôlego e Guardiões agradecem.")
			else:
				_on_aviso_exibido("Sem Comida para queimar: colha a Horta ou pesque no lago.")
		"montar_guardiao":
			var oficina = get_node_or_null("/root/Main/OficinaSystem")
			if oficina:
				oficina.montar_guardiao()
		"pesquisar":
			_alternar_painel(_saberes_panel)
		"colher":
			if player and player.has_method("ir_para_fazenda"):
				player.ir_para_fazenda(alvo)
		"atravessar":
			if player:
				var outro_lado = alvo.global_position + Vector2(260.0 if player.global_position.x < alvo.global_position.x else -260.0, 0)
				player.handle_click(outro_lado)
		"pescar":
			if player:
				player.handle_click(alvo.global_position + Vector2(0, 90))
		"rezar":
			if _inventario.remover("essencia", 1) and player:
				player.folego = minf(player.folego + 60.0, player.folego_maximo())
				_on_aviso_exibido("A chama respirou fundo: +Fôlego.")
		"celeiro":
			_abrir_painel_celeiro()
		"armazenamento":
			_alternar_painel(_mochila_panel)
		"descansar":
			if player:
				player.folego = minf(player.folego + 40.0, player.folego_maximo())
				_on_aviso_exibido("Descansou pertinho do Ninho: +Fôlego.")
		"produzir":
			var gerado = alvo.produzir_ciclo()
			if gerado != "":
				_on_aviso_exibido("Produziu 1 " + _nome_item(gerado) + "!")
		"atacar":
			if player:
				player.handle_click(alvo.global_position)
		_:
			_mostrar_info_panel(str(alvo.building_id))
	return true

func _carregar_tronco(estacao) -> void:
	var melhor_item = ""
	var maior_qtd = 0
	for item_id in _inventario.tipos_no_celeiro():
		if _inventario.consultar_celeiro(item_id) > maior_qtd:
			maior_qtd = _inventario.consultar_celeiro(item_id)
			melhor_item = item_id
	if melhor_item != "" and maior_qtd > 0:
		var leva = mini(5, maior_qtd)
		_inventario._celeiro[melhor_item] = maior_qtd - leva
		if int(_inventario._celeiro[melhor_item]) <= 0:
			_inventario._celeiro.erase(melhor_item)
		estacao.estoque[melhor_item] = int(estacao.estoque.get(melhor_item, 0)) + leva
		_on_aviso_exibido("Tronco carregado com " + str(leva) + " " + _nome_item(melhor_item) + " do Celeiro. Com outra estacao, ele parte sozinho!")
		return
	for item_id in _inventario.tipos_na_mochila():
		if _inventario.consultar(item_id) > maior_qtd:
			maior_qtd = _inventario.consultar(item_id)
			melhor_item = item_id
	if melhor_item == "" or maior_qtd <= 0:
		_on_aviso_exibido("Nada guardado para carregar o Tronco: junte itens no Celeiro ou na mochila.")
		return
	var leva_mochila = mini(5, maior_qtd)
	if _inventario.remover(melhor_item, leva_mochila):
		estacao.estoque[melhor_item] = int(estacao.estoque.get(melhor_item, 0)) + leva_mochila
		_on_aviso_exibido("Tronco carregado com " + str(leva_mochila) + " " + _nome_item(melhor_item) + ". Com outra estacao, ele parte sozinho!")

func _retirar_tronco(estacao) -> void:
	var retirados = 0
	for item_id in estacao.estoque.keys():
		var qtd = int(estacao.estoque[item_id])
		if qtd > 0:
			_inventario.adicionar(str(item_id), qtd)
			retirados += qtd
	estacao.estoque.clear()
	if estacao.estoque_comida > 0:
		_inventario.adicionar("comida", estacao.estoque_comida)
		retirados += estacao.estoque_comida
		estacao.estoque_comida = 0
	_on_aviso_exibido("Retirou " + str(retirados) + " itens da carga do Tronco Flutuante.")

func _atualizar_prompt_contextual() -> void:
	if not _prompt_balao:
		return
	var opcoes = opcoes_contextuais()
	if opcoes.is_empty() or not is_instance_valid(_ctx_alvo):
		_prompt_balao.visible = false
		_ctx_assinatura = ""
		return
	var assinatura = str(_ctx_alvo.get_instance_id())
	for opcao in opcoes:
		assinatura += "|" + str(opcao["texto"]) + str(opcao["habilitado"])
	if assinatura != _ctx_assinatura:
		_ctx_assinatura = assinatura
		for filho in _prompt_vbox.get_children():
			filho.get_parent().remove_child(filho)
			filho.free()
		for opcao in opcoes:
			var linha = _rotulo(str(opcao["texto"]), 15)
			linha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			linha.add_theme_color_override("font_color", Color(1, 0.97, 0.88) if opcao["habilitado"] else Color(0.62, 0.62, 0.62))
			_prompt_vbox.add_child(linha)
		_prompt_label = _prompt_vbox.get_child(0) if _prompt_vbox.get_child_count() > 0 else _prompt_label
	var tela = get_viewport().get_canvas_transform() * _ctx_alvo.global_position
	var largura = 380.0
	var altura = 34.0 * opcoes.size() + 12.0
	_prompt_balao.size = Vector2(largura, altura)
	_prompt_balao.position = Vector2(clampf(tela.x - largura / 2.0, 8.0, 1280.0 - largura - 8.0), clampf(tela.y - altura - 56.0, 30.0, 720.0 - altura - 90.0))
	_prompt_balao.visible = true

## Barrinhas de progresso do item sendo feito, sobre construcao/alvo.
func _atualizar_barras_progresso() -> void:
	var ativos: Array = []
	var main = get_node_or_null("/root/Main")
	var player = get_node_or_null("/root/Main/Player")
	if main:
		for c in main.get_children():
			if c.get("building_id") != null and c.has_method("progresso_item") and not c.is_queued_for_deletion():
				var prog = c.progresso_item()
				if not prog.is_empty():
					ativos.append({"alvo": c, "item": str(prog["item"]), "fracao": float(prog["fracao"])})
		var oficina = get_node_or_null("/root/Main/OficinaSystem")
		if oficina and oficina.has_method("progresso_item"):
			var prog_of = oficina.progresso_item()
			if not prog_of.is_empty():
				for c in main.get_children():
					if c.get("building_id") == "oficina":
						ativos.append({"alvo": c, "item": str(prog_of["item"]), "fracao": float(prog_of["fracao"])})
						break
		var tec = get_node_or_null("/root/Main/TecnologiaSystem")
		if tec and tec.has_method("progresso_item"):
			var prog_tec = tec.progresso_item()
			if not prog_tec.is_empty():
				var alvo_tec = player
				for c in main.get_children():
					if c.get("building_id") in ["biblioteca", "laboratorio"]:
						alvo_tec = c
						break
				if alvo_tec:
					ativos.append({"alvo": alvo_tec, "item": str(prog_tec["item"]), "fracao": float(prog_tec["fracao"])})
	if player and player.has_method("progresso_coleta"):
		var prog_col = player.progresso_coleta()
		if not prog_col.is_empty() and is_instance_valid(prog_col["alvo"]):
			ativos.append({"alvo": prog_col["alvo"], "item": str(prog_col["item"]), "fracao": float(prog_col["fracao"])})
	while _barras_pool.size() < ativos.size():
		var caixa = PanelContainer.new()
		caixa.name = "BarraProgressoItem"
		caixa.add_theme_stylebox_override("panel", _estilo(Color(0.16, 0.24, 0.17, 0.92), 8))
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var miolo = HBoxContainer.new()
		miolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(miolo)
		var icone = _IconeDesenhado.new("essencia", Color(0.55, 0.9, 0.75))
		icone.custom_minimum_size = Vector2(22, 22)
		icone.size = Vector2(22, 22)
		miolo.add_child(icone)
		var barra = _barra(Color(0.55, 0.9, 0.45), 74, 12)
		barra.name = "Barra"
		miolo.add_child(barra)
		add_child(caixa)
		_barras_pool.append(caixa)
	for i in _barras_pool.size():
		var caixa = _barras_pool[i]
		if i >= ativos.size():
			caixa.visible = false
			continue
		var ativo = ativos[i]
		var tela = get_viewport().get_canvas_transform() * ativo["alvo"].global_position
		caixa.size = Vector2(112, 28)
		caixa.position = Vector2(clampf(tela.x - 56.0, 4.0, 1280.0 - 116.0), clampf(tela.y - 86.0, 24.0, 720.0 - 120.0))
		var dados_icone = _icone_do_item(str(ativo["item"]))
		var icone = caixa.get_child(0).get_child(0)
		icone.tipo = dados_icone[0]
		icone.cor = dados_icone[1]
		icone.queue_redraw()
		caixa.tooltip_text = _nome_item(str(ativo["item"]))
		caixa.get_child(0).get_child(1).value = clampf(float(ativo["fracao"]), 0.0, 1.0) * 100.0
		caixa.visible = true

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

# --- Fechamento: HUD bonita, ordens, habilidades, equipamentos, titulo ---
var _ordens_panel: PanelContainer
var _ordens_titulo: Label
var _ordens_info: Label
var _guardiao_selecionado = null
var _tarefas_panel: PanelContainer
var _tarefas_label: Label
var _desafios_panel: PanelContainer
var _desafios_label: Label
var _desafio_label: Label
var _hab_panel: PanelContainer
var _hab_botoes: Dictionary = {}
var _equip_panel: PanelContainer
var _equip_botoes: Dictionary = {}
var _recursos2_label: Label
var _encomenda_label: Label
var _titulo_panel: PanelContainer
var _construir_panel: PanelContainer
var _mochila_panel: PanelContainer
var _saberes_panel: PanelContainer
var _mochila_botoes: Dictionary = {}
var _saberes_botoes: Dictionary = {}
var _inventario_label: Label
var _comida_explica_label: Label
var _evento_label: Label
var _mercador_btn: Button
var _balao_quests: PanelContainer
var _aviso_balao: PanelContainer
var _aba_construir_btn: Button
var _categoria_atual: String = "moradia"
var _botoes_por_categoria: Dictionary = {}
var _abas_categoria: Dictionary = {}
var _nivel_label: Label
var _timer_estado_botoes: float = 0.0
var _dialogo_panel: PanelContainer
var _dialogo_nome: Label
var _dialogo_texto: Label

func _estilo(cor: Color, raio: int = 10) -> StyleBoxFlat:
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.corner_radius_top_left = raio
	estilo.corner_radius_top_right = raio
	estilo.corner_radius_bottom_left = raio
	estilo.corner_radius_bottom_right = raio
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	estilo.shadow_color = Color(0, 0, 0, 0.35)
	estilo.shadow_size = 4
	return estilo

func _botao(texto: String, nome: String = "") -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(118, 30)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = true
	b.text = texto
	if nome != "":
		b.name = nome
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("focus", _estilo(Color(0.25, 0.6, 0.35, 0.35), 8))
	b.add_theme_font_size_override("font_size", 9)
	b.add_theme_stylebox_override("normal", _estilo(Color(0.32, 0.24, 0.16, 0.95), 8))
	b.add_theme_stylebox_override("hover", _estilo(Color(0.45, 0.34, 0.2, 0.98), 8))
	b.add_theme_stylebox_override("pressed", _estilo(Color(0.2, 0.45, 0.25, 0.98), 8))
	b.add_theme_color_override("font_color", Color(1, 0.96, 0.85))
	return b

func _rotulo(texto: String, tamanho: int = 14) -> Label:
	var l = Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _estilizar_botao_grade(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.custom_minimum_size = Vector2(118, 30)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.clip_text = true
	for estado in [["focus", Color(0.3, 0.85, 0.4, 0.55)], ["normal", Color(0.32, 0.24, 0.16, 0.95)], ["hover", Color(0.45, 0.34, 0.2, 0.98)], ["pressed", Color(0.2, 0.45, 0.25, 0.98)]]:
		var caixa = _estilo(estado[1], 8)
		caixa.content_margin_left = 4
		caixa.content_margin_right = 4
		caixa.content_margin_top = 2
		caixa.content_margin_bottom = 2
		btn.add_theme_stylebox_override(estado[0], caixa)
	btn.add_theme_font_size_override("font_size", 9)
	btn.add_theme_color_override("font_color", Color(1, 0.96, 0.85))

func _aplicar_ancoras() -> void:
	# Reaplica ancoras no tamanho real da janela (expand: viewport pode passar de 1280).
	var fundo = get_node_or_null("Background")
	if fundo:
		fundo.anchor_right = 1.0
		fundo.offset_right = -8
	var build_panel = get_node_or_null("BuildPanel")
	if build_panel:
		build_panel.anchor_left = 1.0
		build_panel.anchor_right = 1.0
		build_panel.anchor_top = 0.0
		build_panel.anchor_bottom = 1.0
		build_panel.offset_left = -316
		build_panel.offset_right = -44
		build_panel.offset_top = 86
		build_panel.offset_bottom = -8
	if _aba_construir_btn:
		_aba_construir_btn.anchor_left = 1.0
		_aba_construir_btn.anchor_right = 1.0
		_aba_construir_btn.offset_left = -40
		_aba_construir_btn.offset_right = -4
	if _info_panel:
		_info_panel.anchor_left = 1.0
		_info_panel.anchor_right = 1.0
		_info_panel.offset_left = -400
		_info_panel.offset_right = -8
	var periodo = get_node_or_null("PeriodoLabel")
	if periodo:
		periodo.anchor_left = 1.0
		periodo.anchor_right = 1.0
		periodo.offset_left = -120
		periodo.offset_right = -16
	var cristal = get_node_or_null("CristalLabel")
	if cristal:
		cristal.anchor_left = 1.0
		cristal.anchor_right = 1.0
		cristal.offset_left = -260
		cristal.offset_right = -130

func _montar_hud_completa() -> void:
	# Barra superior de recursos: madeira/verde/creme, legivel, sem emoji.
	var fundo = get_node_or_null("Background")
	if fundo:
		fundo.anchor_left = 0.0
		fundo.anchor_right = 1.0
		fundo.offset_left = 8
		fundo.offset_top = 6
		fundo.offset_right = -8
		fundo.offset_bottom = 78
		fundo.show_behind_parent = true
		fundo.z_index = -1
		fundo.add_theme_stylebox_override("panel", _estilo(Color(0.16, 0.28, 0.18, 0.92), 12))
	for rotulo in get_children():
		if rotulo is Label:
			rotulo.add_theme_font_size_override("font_size", 14)
			rotulo.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
			rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
			rotulo.add_theme_constant_override("shadow_offset_x", 1)
			rotulo.add_theme_constant_override("shadow_offset_y", 1)
			rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fileira 1 de recursos: pares nome/valor cabendo em 1280, sem cortar.
	var pares = [["WoodText", 16], ["WoodLabel", 92], ["StoneText", 132], ["StoneLabel", 188], ["ComidaText", 228], ["ComidaLabel", 292], ["FerroText", 332], ["FerroLabel", 380], ["TabuaText", 420], ["TabuaLabel", 472], ["EssenciaText", 512], ["EssenciaLabel", 586], ["CristalLabel", 626], ["VidaLabel", 742], ["FolegoLabel", 884], ["PeriodoLabel", 1160]]
	for par in pares:
		var rot = get_node_or_null(par[0])
		if rot:
			rot.position = Vector2(par[1], 12)
			rot.size = Vector2(120, 26)
	_comida_explica_label = _rotulo("Comida vira Essência na Fogueira/Moinho: alimenta seu Fôlego e os Guardiões", 13)
	_comida_explica_label.position = Vector2(10, 168)
	_comida_explica_label.size = Vector2(760, 26)
	add_child(_comida_explica_label)
	_evento_label = _rotulo("", 13)
	_evento_label.position = Vector2(820, 84)
	_evento_label.size = Vector2(450, 26)
	add_child(_evento_label)
	_mercador_btn = _botao("Mercador: 5 Comida -> 2 Cristal", "MercadorEventoButton")
	_mercador_btn.position = Vector2(820, 112)
	_mercador_btn.size = Vector2(250, 32)
	_mercador_btn.visible = false
	_mercador_btn.pressed.connect(func():
		var eventos = get_node_or_null("/root/Main/EventosSystem")
		if eventos:
			eventos.interagir_mercador())
	add_child(_mercador_btn)
	_recursos2_label = _rotulo("", 13)
	_recursos2_label.position = Vector2(20, 46)
	_recursos2_label.size = Vector2(900, 26)
	add_child(_recursos2_label)
	_encomenda_label = _rotulo("", 13)
	_encomenda_label.position = Vector2(10, 218)
	_encomenda_label.size = Vector2(760, 26)
	add_child(_encomenda_label)
	_guardioes_label.position = Vector2(10, 84)
	_objetivo_label.position = Vector2(10, 112)
	_missao_label.position = Vector2(10, 140)
	_aviso_label.position = Vector2(340, 560)
	_aviso_label.size = Vector2(600, 30)
	_aviso_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Menu de construcoes embaixo: grade 10x3 cabendo em 1280x720.
	var build_panel = get_node("BuildPanel")
	build_panel.anchor_left = 0.0
	build_panel.anchor_right = 1.0
	build_panel.anchor_top = 1.0
	build_panel.anchor_bottom = 1.0
	build_panel.offset_left = 8
	build_panel.offset_top = -136
	build_panel.offset_right = -8
	build_panel.offset_bottom = -6
	build_panel.add_theme_stylebox_override("panel", _estilo(Color(0.2, 0.16, 0.11, 0.92), 12))
	var fileira1 = get_node("BuildPanel/BuildButtons")
	var fileira2 = fileira1
	for btn in fileira1.get_children():
		if btn is Button:
			_estilizar_botao_grade(btn)
	var oficina_btn = _botao("Ateliê dos Guardiões (8 Tab, 6 Ferro)", "OficinaButton")
	oficina_btn.pressed.connect(func(): _on_construcao_pressed("oficina"))
	fileira1.add_child(oficina_btn)
	for par in [["ponte3", "Ponte Gelada"], ["ponte4", "Ponte de Cinza"], ["ponte5", "Ponte do Coração"]]:
		var ponte_btn = _botao(par[1], par[0] + "Button")
		var id_ponte = par[0]
		ponte_btn.pressed.connect(func(): _on_construcao_pressed(id_ponte))
		fileira1.add_child(ponte_btn)
	var ferramenta_btn = _botao("Ateliê: Ferramenta", "ProduzirFerramentaButton")
	ferramenta_btn.pressed.connect(func(): _produzir("ferramenta"))
	fileira2.add_child(ferramenta_btn)
	var peca_btn = _botao("Ateliê: Coração de Madeira", "ProduzirPecaButton")
	peca_btn.pressed.connect(func(): _produzir("peca_robo"))
	fileira2.add_child(peca_btn)
	var robo_btn = _botao("Montar Guardião", "MontarRoboButton")
	robo_btn.pressed.connect(_montar_robo)
	fileira2.add_child(robo_btn)
	var lutador_btn = _botao("Montar Guardião Lutador", "MontarLutadorButton")
	lutador_btn.pressed.connect(func():
		var oficina = get_node_or_null("/root/Main/OficinaSystem")
		if oficina:
			oficina.montar_lutador())
	fileira2.add_child(lutador_btn)
	var construir_btn = _botao("Construir +", "ConstruirMaisButton")
	construir_btn.pressed.connect(func(): _alternar_painel(_construir_panel))
	fileira2.add_child(construir_btn)
	var mochila_btn = _botao("Mochila", "MochilaButton")
	mochila_btn.pressed.connect(func(): _alternar_painel(_mochila_panel))
	fileira2.add_child(mochila_btn)
	var saberes_btn = _botao("Saberes", "SaberesButton")
	saberes_btn.pressed.connect(func(): _alternar_painel(_saberes_panel))
	fileira2.add_child(saberes_btn)
	var encomenda_btn = _botao("Encomenda: Aceitar/Entregar", "EncomendaButton")
	encomenda_btn.pressed.connect(_interagir_encomenda)
	fileira2.add_child(encomenda_btn)
	var hab_btn = _botao("Habilidades do Espirito", "HabilidadesButton")
	hab_btn.pressed.connect(func(): _alternar_painel(_hab_panel))
	fileira2.add_child(hab_btn)
	var equip_btn = _botao("Equipamentos", "EquipamentosButton")
	equip_btn.pressed.connect(func(): _alternar_painel(_equip_panel))
	fileira2.add_child(equip_btn)
	# Painel de info maior, com descricao legivel e botoes dentro.
	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.offset_left = -400
	_info_panel.offset_top = 86
	_info_panel.offset_right = -8
	_info_panel.offset_bottom = 270
	_info_panel.add_theme_stylebox_override("panel", _estilo(Color(0.18, 0.26, 0.18, 0.96), 12))
	_info_nome.size = Vector2(370, 28)
	_info_descricao.position = Vector2(10, 36)
	_info_descricao.size = Vector2(370, 54)
	_info_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_custo.position = Vector2(10, 94)
	_info_custo.size = Vector2(370, 28)
	_info_efeito.position = Vector2(10, 122)
	_info_efeito.size = Vector2(370, 28)
	_info_posicionar_btn.position = Vector2(10, 150)
	_info_posicionar_btn.size = Vector2(130, 30)
	var cancelar_btn = _botao("Cancelar", "InfoCancelarButton")
	cancelar_btn.position = Vector2(150, 150)
	cancelar_btn.size = Vector2(110, 30)
	cancelar_btn.pressed.connect(_esconder_info_panel)
	_info_panel.add_child(cancelar_btn)
	for btn in fileira1.get_children():
		if btn is Button:
			_estilizar_botao_grade(btn)
	_montar_painel_ordens()
	_montar_painel_habilidades()
	_montar_painel_equipamentos()
	_montar_painel_construir()
	_montar_painel_mochila()
	_montar_painel_saberes()
	_montar_painel_tarefas()
	_montar_painel_desafios()
	_montar_dialogo()
	_montar_titulo()
	_montar_balao_quests()
	_transformar_painel_lateral()
	_montar_layout_xp()

func _montar_painel_tarefas() -> void:
	_tarefas_panel = _painel_central(760, 500)
	_tarefas_panel.name = "TarefasPanel"
	var vbox = VBoxContainer.new()
	_tarefas_panel.add_child(vbox)
	vbox.add_child(_rotulo("Logistica da Vila - tarefas com prioridade (Guardiao livre pega a maior)", 17))
	var rolagem = ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(720, 380)
	vbox.add_child(rolagem)
	_tarefas_label = _rotulo("", 14)
	_tarefas_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tarefas_label.custom_minimum_size = Vector2(700, 0)
	rolagem.add_child(_tarefas_label)
	var fechar = _botao("Fechar", "TarefasFecharButton")
	fechar.pressed.connect(func(): _tarefas_panel.visible = false)
	vbox.add_child(fechar)

func _montar_painel_desafios() -> void:
	_desafios_panel = _painel_central(820, 540)
	_desafios_panel.name = "DesafiosPanel"
	var vbox = VBoxContainer.new()
	_desafios_panel.add_child(vbox)
	vbox.add_child(_rotulo("Desafios da Clareira - recompensa uma vez so", 17))
	var rolagem = ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(780, 420)
	vbox.add_child(rolagem)
	_desafios_label = _rotulo("", 14)
	_desafios_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desafios_label.custom_minimum_size = Vector2(760, 0)
	rolagem.add_child(_desafios_label)
	var fechar = _botao("Fechar", "DesafiosFecharButton")
	fechar.pressed.connect(func(): _desafios_panel.visible = false)
	vbox.add_child(fechar)

func _atualizar_tarefas_desafios() -> void:
	var logistica = get_node_or_null("/root/Main/LogisticaSystem")
	if logistica and _tarefas_label:
		_tarefas_label.text = logistica.tarefas_texto()
	var desafios = get_node_or_null("/root/Main/DesafiosSystem")
	if desafios and _desafios_label:
		_desafios_label.text = desafios.desafios_texto()
	if desafios and _desafio_label:
		_desafio_label.text = desafios.proximo_texto()

func _produzir(item_id: String) -> void:
	var oficina = get_node_or_null("/root/Main/OficinaSystem")
	if oficina:
		oficina.produzir(item_id)

func _montar_robo() -> void:
	var oficina = get_node_or_null("/root/Main/OficinaSystem")
	if oficina:
		oficina.montar_guardiao()

func _interagir_encomenda() -> void:
	var eventos = get_node_or_null("/root/Main/EventosSystem")
	if eventos and _evento_label:
		var nome_evento = eventos.nome_ativo()
		_evento_label.text = ("Evento: " + nome_evento) if nome_evento != "" else ""
		if _mercador_btn:
			_mercador_btn.visible = eventos.ativo("mercador_visitante")
	var encomendas = get_node_or_null("/root/Main/EncomendasSystem")
	if encomendas:
		encomendas.interagir()

func _alternar_painel(painel: PanelContainer) -> void:
	if painel:
		painel.visible = not painel.visible
		_atualizar_paineis()

func _painel_central(largura: float, altura: float) -> PanelContainer:
	var painel = PanelContainer.new()
	painel.position = Vector2((1280 - largura) / 2, (720 - altura) / 2)
	painel.size = Vector2(largura, altura)
	painel.add_theme_stylebox_override("panel", _estilo(Color(0.16, 0.24, 0.17, 0.97), 14))
	painel.visible = false
	add_child(painel)
	return painel

func _montar_painel_ordens() -> void:
	_ordens_panel = PanelContainer.new()
	_ordens_panel.name = "OrdensPanel"
	_ordens_panel.position = Vector2(300, 430)
	_ordens_panel.size = Vector2(680, 190)
	_ordens_panel.add_theme_stylebox_override("panel", _estilo(Color(0.16, 0.24, 0.17, 0.97), 12))
	_ordens_panel.visible = false
	add_child(_ordens_panel)
	var vbox = VBoxContainer.new()
	_ordens_panel.add_child(vbox)
	_ordens_titulo = _rotulo("Ordens rapidas", 15)
	vbox.add_child(_ordens_titulo)
	_ordens_info = _rotulo("", 13)
	_ordens_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ordens_info.custom_minimum_size = Vector2(650, 34)
	vbox.add_child(_ordens_info)
	var hbox = HBoxContainer.new()
	vbox.add_child(hbox)
	for par in [["coletar", "[C] Coletar"], ["transportar", "[T] Transportar"], ["guardar", "[G] Guardar"], ["defender", "[D] Defender"]]:
		var btn = _botao(par[1], "Ordem_" + par[0])
		var ordem_id = par[0]
		btn.pressed.connect(func(): _aplicar_ordem(ordem_id))
		hbox.add_child(btn)
	var hbox_luta = HBoxContainer.new()
	vbox.add_child(hbox_luta)
	for par in [["lutar_seguir", "Lutador: Seguir"], ["lutar_proteger", "Lutador: Proteger"],
			["lutar_cacar", "Lutador: Cacar"]]:
		var btn_luta = _botao(par[1], "Ordem_" + par[0])
		btn_luta.custom_minimum_size = Vector2(150, 34)
		var ordem_luta = par[0]
		btn_luta.pressed.connect(func(): _aplicar_ordem(ordem_luta))
		hbox_luta.add_child(btn_luta)
	var reparar_btn = _botao("Reparar (Essencia)", "Ordem_reparar")
	reparar_btn.custom_minimum_size = Vector2(170, 34)
	reparar_btn.pressed.connect(_reparar_guardiao)
	hbox_luta.add_child(reparar_btn)

func mostrar_ordens(guardiao) -> void:
	_guardiao_selecionado = guardiao
	var tipo = "Guardiao Lutador" if guardiao.eh_lutador else "Guardiao de Madeira"
	_ordens_titulo.text = tipo + " " + guardiao.name + " - ordem: " + guardiao.nome_modo() + " (nivel " + str(guardiao.nivel_especializacao()) + ")"
	var tarefa_txt = "sem tarefa da logistica"
	if not guardiao._tarefa.is_empty():
		tarefa_txt = "tarefa: " + str(guardiao._tarefa["descricao"]) + " [P" + str(int(guardiao._tarefa["prioridade"])) + "]"
	_ordens_info.text = "Vida " + str(guardiao.vida) + "/" + str(guardiao.vida_maxima) + " - estado: " + guardiao.estado_atual() + " - " + tarefa_txt + ". Lutador: Seguir o Espirito, Proteger a clareira ou Cacar nas outras ilhas. Reparo custa " + str(guardiao.custo_reparo()) + " Essencia."
	_ordens_panel.visible = true

func _aplicar_ordem(ordem_id: String) -> void:
	if is_instance_valid(_guardiao_selecionado):
		if ordem_id.begins_with("lutar_") and not _guardiao_selecionado.eh_lutador:
			var oficina = get_node_or_null("/root/Main/OficinaSystem")
			if oficina and not oficina.transformar_lutador(_guardiao_selecionado):
				_ordens_panel.visible = false
				return
		_guardiao_selecionado.definir_ordem(ordem_id)
		_on_aviso_exibido(_guardiao_selecionado.name + " agora vai: " + _guardiao_selecionado.nome_modo())
	_ordens_panel.visible = false

func _reparar_guardiao() -> void:
	if is_instance_valid(_guardiao_selecionado):
		if _guardiao_selecionado.reparar():
			_on_aviso_exibido(_guardiao_selecionado.name + " reparado com Essencia! Vida cheia.")
		else:
			_on_aviso_exibido("Reparo precisa de " + str(_guardiao_selecionado.custo_reparo()) + " Essencia (ou a vida ja esta cheia).")
		mostrar_ordens(_guardiao_selecionado)

func _montar_painel_habilidades() -> void:
	_hab_panel = _painel_central(860, 430)
	_hab_panel.name = "HabilidadesPanel"
	var vbox = VBoxContainer.new()
	_hab_panel.add_child(vbox)
	vbox.add_child(_rotulo("Árvore do Espírito - Raiz / Chama / Vento (bifurcação fecha o outro lado)", 17))
	var colunas = HBoxContainer.new()
	vbox.add_child(colunas)
	var hab_sys = get_node_or_null("/root/Main/HabilidadesSystem")
	for ramo in ["raiz", "chama", "vento"]:
		var coluna = VBoxContainer.new()
		coluna.custom_minimum_size = Vector2(270, 0)
		colunas.add_child(coluna)
		coluna.add_child(_rotulo(ramo.capitalize(), 16))
		if hab_sys:
			for id_hab in hab_sys.definicoes.keys():
				var def = hab_sys.definicoes[id_hab]
				if def.ramo != ramo:
					continue
				var btn = _botao(def.nome, "Hab_" + id_hab)
				btn.custom_minimum_size = Vector2(262, 58)
				btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				var id_capturado = id_hab
				btn.pressed.connect(func():
					var sistema = get_node_or_null("/root/Main/HabilidadesSystem")
					if sistema:
						sistema.comprar(id_capturado)
					_atualizar_paineis())
				coluna.add_child(btn)
				_hab_botoes[id_hab] = btn
	var fechar = _botao("Fechar", "HabFecharButton")
	fechar.pressed.connect(func(): _hab_panel.visible = false)
	vbox.add_child(fechar)

func _montar_painel_equipamentos() -> void:
	_equip_panel = _painel_central(760, 500)
	_equip_panel.name = "EquipamentosPanel"
	var vbox = VBoxContainer.new()
	_equip_panel.add_child(vbox)
	vbox.add_child(_rotulo("Equipamentos do Espírito - clique: craftar no Ateliê ou equipar", 17))
	var equip_sys = get_node_or_null("/root/Main/EquipamentosSystem")
	if equip_sys:
		for id_equip in equip_sys.CATALOGO:
			var def = equip_sys.definicoes[id_equip]
			var btn = _botao(def.nome, "Equip_" + id_equip)
			btn.custom_minimum_size = Vector2(720, 46)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var id_capturado = id_equip
			btn.pressed.connect(func(): _clicar_equipamento(id_capturado))
			vbox.add_child(btn)
			_equip_botoes[id_equip] = btn
	var fechar = _botao("Fechar", "EquipFecharButton")
	fechar.pressed.connect(func(): _equip_panel.visible = false)
	vbox.add_child(fechar)

func _clicar_equipamento(id_equip: String) -> void:
	var equip_sys = get_node_or_null("/root/Main/EquipamentosSystem")
	if not equip_sys:
		return
	if equip_sys.tem(id_equip):
		equip_sys.equipar(id_equip)
	elif id_equip == "espada":
		if _ferramenta_sys:
			_ferramenta_sys.comprar("espada")
			if equip_sys.tem("espada"):
				equip_sys.equipar("espada")
	else:
		_produzir(id_equip)
	_atualizar_paineis()

func _texto_custo(custo: Dictionary) -> String:
	var partes: Array[String] = []
	for res_id in custo.keys():
		partes.append(str(int(custo[res_id])) + " " + res_id)
	return ", ".join(partes)

func _atualizar_paineis() -> void:
	_atualizar_mochila_saberes()
	_atualizar_tarefas_desafios()
	var hab_sys = get_node_or_null("/root/Main/HabilidadesSystem")
	if hab_sys:
		for id_hab in _hab_botoes.keys():
			var def = hab_sys.definicoes[id_hab]
			var estado = "APRENDIDA" if hab_sys.tem(id_hab) else ("custo: " + _texto_custo(def.custo))
			_hab_botoes[id_hab].text = def.nome + "\n" + def.descricao + " [" + hab_sys.bonus_texto(id_hab) + "]\n" + estado
			_hab_botoes[id_hab].disabled = hab_sys.tem(id_hab)
	var equip_sys = get_node_or_null("/root/Main/EquipamentosSystem")
	if equip_sys:
		for id_equip in _equip_botoes.keys():
			var def = equip_sys.definicoes[id_equip]
			var numeros = ""
			if def.dano > 0:
				numeros += " dano " + str(def.dano) + " alcance " + str(int(def.alcance))
			if def.defesa > 0:
				numeros += " defesa " + str(def.defesa)
			if def.bonus_folego > 0:
				numeros += " +" + str(int(def.bonus_folego)) + " Folego"
			var estado = "EQUIPADO" if equip_sys.equipado_id(def.tipo) == id_equip else ("equipar" if equip_sys.tem(id_equip) else "craft: " + _texto_custo(def.custo))
			_equip_botoes[id_equip].text = def.nome + " (" + def.tipo + ")" + numeros + " - " + def.descricao + " [" + estado + "]"

func _montar_titulo() -> void:
	_titulo_panel = PanelContainer.new()
	_titulo_panel.name = "TituloPanel"
	_titulo_panel.position = Vector2(340, 120)
	_titulo_panel.size = Vector2(600, 430)
	_titulo_panel.add_theme_stylebox_override("panel", _estilo(Color(0.13, 0.3, 0.2, 0.97), 18))
	add_child(_titulo_panel)
	var vbox = VBoxContainer.new()
	_titulo_panel.add_child(vbox)
	var titulo = _rotulo("ESPÍRITO DA FLORESTA", 38)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	var sub = _rotulo("Você é a última chama da floresta antiga. Respire Essência, queime Comida na Fogueira, monte Guardiões de Madeira e atravesse os 5 bosques. As sombras querem apagar sua chama.", 15)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(560, 66)
	vbox.add_child(sub)
	var continuar = _botao("Continuar", "TituloContinuarButton")
	continuar.custom_minimum_size = Vector2(0, 52)
	continuar.pressed.connect(_fechar_titulo)
	vbox.add_child(continuar)
	var novo = _botao("Novo jogo", "TituloNovoButton")
	novo.custom_minimum_size = Vector2(0, 52)
	novo.pressed.connect(func():
		var save = get_node_or_null("/root/Main/SaveSystem")
		if save:
			save.novo_jogo()
		_fechar_titulo())
	vbox.add_child(novo)
	var creditos = _rotulo("Créditos: jogo pessoal do Nicolas, feito com Muse e sua IA. Mecânicas inspiradas em Nova Lands, Autonauts e Little Big Workshop, sem copiar arte, código ou texto deles.", 13)
	creditos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(creditos)
	# Titulo so ao abrir o jogo de verdade; nos testes a cena e instanciada a mao.
	var main = get_node_or_null("/root/Main")
	if main and get_tree().current_scene == main:
		_titulo_panel.visible = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
	else:
		_titulo_panel.visible = false

func _fechar_titulo() -> void:
	_titulo_panel.visible = false
	get_tree().paused = false

# --- Paineis agrupados: Construir +, Mochila, Saberes, Dialogo ---

func _montar_painel_construir() -> void:
	_construir_panel = _painel_central(980, 520)
	_construir_panel.name = "ConstruirPanel"
	var vbox = VBoxContainer.new()
	_construir_panel.add_child(vbox)
	vbox.add_child(_rotulo("Construir na floresta - clique para ver descrição, efeito e custo", 17))
	var grade = GridContainer.new()
	grade.columns = 4
	vbox.add_child(grade)
	for id_construcao in _construcao_sys.IDS_CONSTRUCOES:
		var def = _construcao_sys.building_definitions[id_construcao]
		var btn = _botao(def.nome, "Construir_" + id_construcao)
		btn.custom_minimum_size = Vector2(228, 40)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var id_capturado = id_construcao
		btn.pressed.connect(func():
			_construir_panel.visible = false
			_on_construcao_pressed(id_capturado))
		grade.add_child(btn)
	var fechar = _botao("Fechar", "ConstruirFecharButton")
	fechar.pressed.connect(func(): _construir_panel.visible = false)
	vbox.add_child(fechar)

func _montar_painel_mochila() -> void:
	_mochila_panel = _painel_central(880, 540)
	_mochila_panel.name = "MochilaPanel"
	var vbox = VBoxContainer.new()
	_mochila_panel.add_child(vbox)
	vbox.add_child(_rotulo("Mochila do Espírito (5 slots no início) - upgrades de mochila, poções, sopa, bolo e flechas", 17))
	_inventario_label = _rotulo("", 12)
	_inventario_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inventario_label.custom_minimum_size = Vector2(840, 54)
	vbox.add_child(_inventario_label)
	if _inventario:
		for upgrade_id in _inventario.UPGRADES_MOCHILA.keys():
			var def_u = _inventario.UPGRADES_MOCHILA[upgrade_id]
			var btn_u = _botao(str(def_u["nome"]) + " (+" + str(def_u["bonus"]) + " slots)", "Upgrade_" + upgrade_id)
			btn_u.custom_minimum_size = Vector2(640, 40)
			btn_u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var id_u = upgrade_id
			btn_u.pressed.connect(func():
				if _inventario and _inventario.comprar_upgrade_mochila(id_u):
					_on_aviso_exibido("Nova mochila equipada! Agora sao " + str(_inventario.slots_mochila()) + " slots.")
				_atualizar_paineis())
			vbox.add_child(btn_u)
			_mochila_botoes[upgrade_id] = [btn_u, null]
	var consumiveis = get_node_or_null("/root/Main/ConsumiveisSystem")
	if consumiveis:
		for id_consumivel in consumiveis.IDS:
			var def = consumiveis.definicoes[id_consumivel]
			var linha = HBoxContainer.new()
			vbox.add_child(linha)
			var craft = _botao("Preparar " + def.nome, "Craft_" + id_consumivel)
			craft.custom_minimum_size = Vector2(420, 44)
			craft.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var id_craft = id_consumivel
			craft.pressed.connect(func():
				var sistema = get_node_or_null("/root/Main/ConsumiveisSystem")
				if sistema:
					sistema.craftar(id_craft)
				_atualizar_paineis())
			linha.add_child(craft)
			var usar = _botao("Usar", "Usar_" + id_consumivel)
			usar.custom_minimum_size = Vector2(200, 44)
			var id_usar = id_consumivel
			usar.pressed.connect(func():
				var sistema = get_node_or_null("/root/Main/ConsumiveisSystem")
				if sistema:
					sistema.usar(id_usar)
				_atualizar_paineis())
			linha.add_child(usar)
			_mochila_botoes[id_consumivel] = [craft, usar]
	# Ferramentas melhores da Forja tambem moram na Mochila.
	var ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	if ferramenta_sys:
		for id_ferramenta in ["machado_ouro", "picareta_cristal"]:
			var def_f = ferramenta_sys.definicoes[id_ferramenta]
			var btn_f = _botao(def_f.nome + " (Forja): " + def_f.efeito, "Comprar_" + id_ferramenta)
			btn_f.custom_minimum_size = Vector2(640, 40)
			var id_capturado = id_ferramenta
			btn_f.pressed.connect(func():
				var sistema = get_node_or_null("/root/Main/FerramentaSystem")
				if sistema:
					sistema.comprar(id_capturado)
				_atualizar_paineis())
			vbox.add_child(btn_f)
			_mochila_botoes[id_ferramenta] = [btn_f, null]
	var fechar = _botao("Fechar", "MochilaFecharButton")
	fechar.pressed.connect(func(): _mochila_panel.visible = false)
	vbox.add_child(fechar)

func _montar_painel_saberes() -> void:
	_saberes_panel = _painel_central(880, 540)
	_saberes_panel.name = "SaberesPanel"
	var vbox = VBoxContainer.new()
	_saberes_panel.add_child(vbox)
	vbox.add_child(_rotulo("Saberes da Floresta - tecnologias da Clareira (Biblioteca: metade do custo)", 17))
	var tec_sys = get_node_or_null("/root/Main/TecnologiaSystem")
	if tec_sys:
		for id_tec in tec_sys.definicoes.keys():
			var def = tec_sys.definicoes[id_tec]
			var btn = _botao(def.nome, "Tec_" + id_tec)
			btn.custom_minimum_size = Vector2(840, 44)
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var id_capturado = id_tec
			btn.pressed.connect(func():
				var sistema = get_node_or_null("/root/Main/TecnologiaSystem")
				if sistema:
					sistema.pesquisar(id_capturado)
				_atualizar_paineis())
			vbox.add_child(btn)
			_saberes_botoes[id_tec] = btn
	var fechar = _botao("Fechar", "SaberesFecharButton")
	fechar.pressed.connect(func(): _saberes_panel.visible = false)
	vbox.add_child(fechar)

func _atualizar_mochila_saberes() -> void:
	if _inventario_label:
		var nomes = {"wood": "Madeira", "stone": "Pedra", "comida": "Comida", "essencia": "Essência",
			"cogumelo": "Cogumelo", "mel": "Mel", "fibra": "Fibra", "argila": "Argila", "areia": "Areia",
			"vidro": "Vidro", "carvao": "Carvão", "ouro": "Ouro", "prata": "Prata", "perola": "Pérola",
			"erva_medicinal": "Erva", "semente": "Semente", "flor_luminosa": "Flor Luminosa", "osso": "Osso",
			"couro_casca": "Couro de Casca", "resina": "Resina", "ambar": "Âmbar", "sal": "Sal", "agua_pura": "Água Pura"}
		var partes: Array[String] = []
		for res_id in nomes.keys():
			var qtd = _inventario.consultar(res_id)
			if qtd > 0:
				partes.append(nomes[res_id] + ": " + str(qtd))
		_inventario_label.text = "Inventário: " + (", ".join(partes) if not partes.is_empty() else "vazio - colete na Clareira!")
	if _inventario:
		for upgrade_id in _inventario.UPGRADES_MOCHILA.keys():
			if _mochila_botoes.has(upgrade_id):
				var def_u = _inventario.UPGRADES_MOCHILA[upgrade_id]
				var btn_u = _mochila_botoes[upgrade_id][0]
				if _inventario.tem_upgrade_mochila(upgrade_id):
					btn_u.text = str(def_u["nome"]) + " (+" + str(def_u["bonus"]) + " slots) - equipada"
					btn_u.disabled = true
				else:
					var onde = " na Oficina" if str(def_u.get("requer", "")) == "oficina" else ""
					btn_u.text = str(def_u["nome"]) + " (+" + str(def_u["bonus"]) + " slots): " + _texto_custo(def_u["custo"]) + onde
					btn_u.disabled = not _inventario.pode_comprar_upgrade_mochila(upgrade_id)
	var consumiveis = get_node_or_null("/root/Main/ConsumiveisSystem")
	if consumiveis:
		for id_consumivel in consumiveis.IDS:
			if not _mochila_botoes.has(id_consumivel):
				continue
			var def = consumiveis.definicoes[id_consumivel]
			var botoes = _mochila_botoes[id_consumivel]
			botoes[0].text = "Preparar " + def.nome + " (" + _texto_custo(def.custo) + ") em " + consumiveis.nome_construcao(def.requer_construcao)
			botoes[0].disabled = not consumiveis.pode_craftar(id_consumivel)
			botoes[1].text = "Usar (" + str(consumiveis.quantidade(id_consumivel)) + ") - " + def.efeito
			botoes[1].disabled = consumiveis.quantidade(id_consumivel) <= 0
	var ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	if ferramenta_sys:
		for id_ferramenta in ["machado_ouro", "picareta_cristal"]:
			if _mochila_botoes.has(id_ferramenta):
				var btn_f = _mochila_botoes[id_ferramenta][0]
				btn_f.disabled = ferramenta_sys.tem(id_ferramenta) or not ferramenta_sys.pode_comprar(id_ferramenta)
				if ferramenta_sys.tem(id_ferramenta):
					btn_f.text = ferramenta_sys.definicoes[id_ferramenta].nome + " - já é seu"
	var tec_sys = get_node_or_null("/root/Main/TecnologiaSystem")
	if tec_sys:
		for id_tec in _saberes_botoes.keys():
			var def = tec_sys.definicoes[id_tec]
			var estado = "APRENDIDO" if tec_sys.pesquisada(id_tec) else ("custo: " + _texto_custo(tec_sys.custo_efetivo(id_tec)))
			_saberes_botoes[id_tec].text = def.nome + " - " + tec_sys.bonus_texto(id_tec) + " [" + estado + "]"
			_saberes_botoes[id_tec].disabled = tec_sys.pesquisada(id_tec)

func _montar_dialogo() -> void:
	_dialogo_panel = PanelContainer.new()
	_dialogo_panel.name = "DialogoPanel"
	_dialogo_panel.position = Vector2(190, 500)
	_dialogo_panel.size = Vector2(900, 150)
	_dialogo_panel.add_theme_stylebox_override("panel", _estilo(Color(0.13, 0.24, 0.16, 0.97), 14))
	_dialogo_panel.visible = false
	add_child(_dialogo_panel)
	var vbox = VBoxContainer.new()
	_dialogo_panel.add_child(vbox)
	_dialogo_nome = _rotulo("", 18)
	vbox.add_child(_dialogo_nome)
	_dialogo_texto = _rotulo("", 16)
	_dialogo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogo_texto.custom_minimum_size = Vector2(860, 62)
	vbox.add_child(_dialogo_texto)
	var linha = HBoxContainer.new()
	vbox.add_child(linha)
	var avancar = _botao("Continuar (clique / E / A)", "DialogoAvancarButton")
	avancar.pressed.connect(func():
		var dialogo = get_node_or_null("/root/Main/DialogoSystem")
		if dialogo:
			dialogo.avancar())
	linha.add_child(avancar)
	var fechar = _botao("Fechar (B / ESC)", "DialogoFecharButton")
	fechar.pressed.connect(func():
		var dialogo = get_node_or_null("/root/Main/DialogoSystem")
		if dialogo:
			dialogo.fechar())
	linha.add_child(fechar)
	var dialogo_sys = get_node_or_null("/root/Main/DialogoSystem")
	if dialogo_sys:
		dialogo_sys.dialogo_mudou.connect(_on_dialogo_mudou)
		dialogo_sys.dialogo_fechado.connect(func(): _dialogo_panel.visible = false)

func _on_dialogo_mudou(nome_npc: String, texto: String, indice: int, total: int) -> void:
	_dialogo_nome.text = nome_npc + "  (" + str(indice + 1) + "/" + str(total) + ")"
	_dialogo_texto.text = texto
	_dialogo_panel.visible = true


# --- Balao de quests + painel lateral estilo Nova Lands ---

func nivel_clareira() -> int:
	# A Arvore Ancia evolui a cada ponte atravessada: nivel 1 na Clareira.
	var nivel = 1
	var main = get_node_or_null("/root/Main")
	if main:
		for c in main.get_children():
			if c.get("building_id") in ["ponte", "ponte2", "ponte3", "ponte4", "ponte5"] and not c.is_queued_for_deletion():
				nivel += 1
	return mini(nivel, 5)

func _montar_balao_quests() -> void:
	# Quests/objetivos/missoes/encomendas num balao proprio, sem letra solta.
	_balao_quests = PanelContainer.new()
	_balao_quests.name = "BalaoQuests"
	_balao_quests.position = Vector2(8, 84)
	_balao_quests.custom_minimum_size = Vector2(430, 0)
	_balao_quests.add_theme_stylebox_override("panel", _estilo(Color(0.3, 0.22, 0.13, 0.94), 14))
	add_child(_balao_quests)
	var vbox = VBoxContainer.new()
	_balao_quests.add_child(vbox)
	var titulo = _rotulo("Missões da Clareira", 15)
	titulo.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	vbox.add_child(titulo)
	for rotulo in [_guardioes_label, _objetivo_label, _missao_label, _encomenda_label, _comida_explica_label, _evento_label]:
		if rotulo:
			rotulo.reparent(vbox)
			rotulo.position = Vector2.ZERO
			rotulo.custom_minimum_size = Vector2(404, 0)
			rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rotulo.add_theme_font_size_override("font_size", 13)
	_comida_explica_label.add_theme_color_override("font_color", Color(0.85, 0.95, 0.8))
	var luma_label = _rotulo("Luma, a fadinha: flutua com você e coleta o que está pertinho. Guardiões, depois, coletam pela floresta toda.", 12)
	luma_label.name = "LumaLabel"
	luma_label.custom_minimum_size = Vector2(404, 0)
	luma_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	luma_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	vbox.add_child(luma_label)
	_desafio_label = _rotulo("", 12)
	_desafio_label.name = "DesafioLabel"
	_desafio_label.custom_minimum_size = Vector2(404, 0)
	_desafio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desafio_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	vbox.add_child(_desafio_label)
	# Avisos temporarios tambem em balao, some sozinho.
	_aviso_balao = PanelContainer.new()
	_aviso_balao.name = "BalaoAviso"
	_aviso_balao.position = Vector2(340, 548)
	_aviso_balao.size = Vector2(600, 44)
	_aviso_balao.add_theme_stylebox_override("panel", _estilo(Color(0.3, 0.22, 0.13, 0.95), 14))
	_aviso_balao.visible = false
	add_child(_aviso_balao)
	_aviso_label.reparent(_aviso_balao)
	_aviso_label.position = Vector2.ZERO
	_aviso_label.custom_minimum_size = Vector2(576, 32)
	_aviso_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

const _CATEGORIAS := [["moradia", "Moradia"], ["producao", "Produção"], ["pontes", "Pontes"], ["especial", "Especial"], ["acoes", "Ações"]]
const _BOTAO_CONSTRUCAO := {
	"CasaButton": "casa", "DepositoButton": "deposito", "FazendaButton": "fazenda", "FogueiraButton": "fogueira",
	"PonteButton": "ponte", "SerrariaButton": "serraria", "PedreiraButton": "pedreira", "MoinhoButton": "moinho",
	"Ponte2Button": "ponte2", "OficinaButton": "oficina", "ponte3Button": "ponte3", "ponte4Button": "ponte4", "ponte5Button": "ponte5",
}

func _transformar_painel_lateral() -> void:
	var build_panel = get_node("BuildPanel")
	var grade = get_node("BuildPanel/BuildButtons")
	# Painel lateral direito, escondido: puxa pela aba ou tecla Y/controle.
	build_panel.anchor_left = 1.0
	build_panel.anchor_right = 1.0
	build_panel.anchor_top = 0.0
	build_panel.anchor_bottom = 1.0
	build_panel.offset_left = -316
	build_panel.offset_right = -44
	build_panel.offset_top = 86
	build_panel.offset_bottom = -8
	build_panel.visible = false
	grade.columns = 2
	# Cabecalho com nivel + abas de categoria nas primeiras linhas da grade
	# (BuildButtons continua filho direto: caminho dos botoes nao muda).
	_nivel_label = _rotulo("", 13)
	_nivel_label.custom_minimum_size = Vector2(124, 44)
	_nivel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grade.add_child(_nivel_label)
	grade.move_child(_nivel_label, 0)
	var indice_aba = 1
	for par in _CATEGORIAS:
		var aba = _botao(par[1], "Aba_" + par[0])
		aba.custom_minimum_size = Vector2(124, 34)
		aba.add_theme_font_size_override("font_size", 12)
		var cat = par[0]
		aba.pressed.connect(func(): _mostrar_categoria(cat))
		grade.add_child(aba)
		grade.move_child(aba, indice_aba)
		indice_aba += 1
		_abas_categoria[par[0]] = aba
	# Classifica cada botao: construcao pela categoria dos dados, resto em Acoes.
	for btn in grade.get_children():
		if not btn is Button or btn.name.begins_with("Aba_"):
			continue
		btn.custom_minimum_size = Vector2(124, 40)
		btn.set_meta("texto_original", btn.text)
		var categoria = "acoes"
		if _BOTAO_CONSTRUCAO.has(btn.name):
			var def = _construcao_sys.building_definitions[_BOTAO_CONSTRUCAO[btn.name]]
			categoria = str(def.get("categoria")) if def.get("categoria") != null else "producao"
		elif btn.name.begins_with("Construir_"):
			categoria = "acoes"
		btn.set_meta("categoria", categoria)
		if _BOTAO_CONSTRUCAO.has(btn.name):
			btn.set_meta("building_id", _BOTAO_CONSTRUCAO[btn.name])
		if not _botoes_por_categoria.has(categoria):
			_botoes_por_categoria[categoria] = []
		_botoes_por_categoria[categoria].append(btn)
	_aba_construir_btn = _botao("◀", "AbaConstruirButton")
	_aba_construir_btn.anchor_left = 1.0
	_aba_construir_btn.anchor_right = 1.0
	_aba_construir_btn.offset_left = -40
	_aba_construir_btn.offset_right = -4
	_aba_construir_btn.offset_top = 200
	_aba_construir_btn.offset_bottom = 320
	_aba_construir_btn.custom_minimum_size = Vector2(36, 120)
	_aba_construir_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aba_construir_btn.pressed.connect(_alternar_painel_lateral)
	add_child(_aba_construir_btn)
	_mostrar_categoria("moradia")
	_atualizar_estado_botoes()

func _alternar_painel_lateral() -> void:
	var build_panel = get_node_or_null("BuildPanel")
	if not build_panel:
		return
	build_panel.visible = not build_panel.visible
	if _aba_construir_btn:
		_aba_construir_btn.text = ("▶" if build_panel.visible else "◀")
	if build_panel.visible:
		_atualizar_estado_botoes()
		for btn in _botoes_por_categoria.get(_categoria_atual, []):
			if btn.visible:
				btn.grab_focus()
				break

func _mostrar_categoria(categoria: String) -> void:
	_categoria_atual = categoria
	for cat in _botoes_por_categoria.keys():
		for btn in _botoes_por_categoria[cat]:
			btn.visible = cat == categoria
	for cat in _abas_categoria.keys():
		_abas_categoria[cat].modulate = Color(1.25, 1.2, 0.9) if cat == categoria else Color(0.75, 0.75, 0.75)

func _atualizar_estado_botoes() -> void:
	if not _construcao_sys or not _inventario:
		return
	var nivel = nivel_clareira()
	if _nivel_label:
		_nivel_label.text = "Árvore Anciã Nv " + str(nivel) + "\npontes evoluem"
	for cat in _botoes_por_categoria.keys():
		for btn in _botoes_por_categoria[cat]:
			if not btn.has_meta("building_id"):
				continue
			var def = _construcao_sys.building_definitions[btn.get_meta("building_id")]
			var nivel_req = int(def.get("nivel_clareira")) if def.get("nivel_clareira") != null else 1
			var falta = false
			for res_id in def.custo.keys():
				if _inventario.consultar(res_id) < def.custo[res_id]:
					falta = true
			# Bloqueado por nivel: escuro com nivel; sem recurso: acinzentado;
			# com recurso: claro. Sempre clicavel para ver descricao/custo.
			var texto_base = str(btn.get_meta("texto_original")) if btn.has_meta("texto_original") else btn.text
			if nivel < nivel_req:
				btn.modulate = Color(0.4, 0.4, 0.45)
				btn.text = texto_base + "\n[Bloqueado Nv " + str(nivel_req) + "]"
				btn.tooltip_text = "Bloqueado: Árvore Anciã nível " + str(nivel_req)
			elif falta:
				btn.modulate = Color(0.6, 0.6, 0.6)
				btn.text = texto_base
				btn.tooltip_text = "Faltam recursos"
			else:
				btn.modulate = Color.WHITE
				btn.text = texto_base
				btn.tooltip_text = def.nome

# --- Layout inspirado na referencia: XP no topo, selo de dia, coluna
# de icones a esquerda, itens rapidos embaixo, slot de arma no canto ---

const _IconeDesenhado = preload("res://scripts/visuals/icon_desenhado.gd")
var _xp_barra: ProgressBar
var _xp_label: Label
var _dia_label: Label
var _vida_barra: ProgressBar
var _vida_num_label: Label
var _folego_barra: ProgressBar
var _folego_num_label: Label
var _hotbar_qtd: Dictionary = {}
var _hotbar_box: HBoxContainer
var _auto_coleta_label: Label
var _mochila_assinatura: String = ""
var _slot_selecionado: int = -1
var _slot_opcoes: PanelContainer
var _slot_opcoes_vbox: VBoxContainer
var _arma_label: Label
var _prompt_label: Label
var _prompt_balao: PanelContainer
var _ilhas_panel: PanelContainer
var _ilhas_label: Label
var _ajuda_panel: PanelContainer
var _coluna_icones: VBoxContainer

func _barra(cor: Color, largura: float, altura: float) -> ProgressBar:
	var barra = ProgressBar.new()
	barra.custom_minimum_size = Vector2(largura, altura)
	barra.size = Vector2(largura, altura)
	barra.min_value = 0
	barra.max_value = 100
	barra.value = 0
	barra.show_percentage = false
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_theme_stylebox_override("background", _estilo(Color(0.12, 0.1, 0.08, 0.9), 6))
	barra.add_theme_stylebox_override("fill", _estilo(cor, 6))
	return barra

func _botao_icone(tipo_icone: String, cor: Color, texto: String, nome: String) -> Button:
	var btn = _botao("", nome)
	btn.custom_minimum_size = Vector2(56, 48)
	btn.size = Vector2(56, 48)
	btn.tooltip_text = texto
	var icone = _IconeDesenhado.new(tipo_icone, cor)
	icone.position = Vector2(16, 0)
	icone.size = Vector2(24, 24)
	btn.add_child(icone)
	var rotulo = _rotulo(texto, 10)
	rotulo.position = Vector2(0, 27)
	rotulo.size = Vector2(56, 18)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.add_child(rotulo)
	return btn

func _montar_layout_xp() -> void:
	# Esconde a fileira antiga de recursos: o layout novo mostra tudo.
	var fundo = get_node_or_null("Background")
	if fundo:
		fundo.visible = false
	for nome_rotulo in ["WoodText", "WoodLabel", "StoneText", "StoneLabel", "ComidaText", "ComidaLabel",
			"FerroText", "FerroLabel", "TabuaText", "TabuaLabel", "EssenciaText", "EssenciaLabel",
			"CristalLabel", "PeriodoLabel", "VidaLabel", "FolegoLabel"]:
		var rotulo = get_node_or_null(nome_rotulo)
		if rotulo:
			rotulo.visible = false
	if _recursos2_label:
		_recursos2_label.visible = false
	# Barra fina de XP no topo inteiro, com numeros.
	_xp_barra = _barra(Color(0.95, 0.75, 0.25), 1280, 18)
	_xp_barra.name = "XpBarra"
	_xp_barra.anchor_right = 1.0
	_xp_barra.offset_left = 0
	_xp_barra.offset_top = 0
	_xp_barra.offset_right = 0
	_xp_barra.offset_bottom = 18
	add_child(_xp_barra)
	_xp_label = _rotulo("", 12)
	_xp_label.name = "XpLabel"
	_xp_label.anchor_right = 1.0
	_xp_label.offset_left = 0
	_xp_label.offset_right = 0
	_xp_label.offset_top = 0
	_xp_label.offset_bottom = 18
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_label.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	_xp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_xp_label.add_theme_constant_override("shadow_offset_x", 1)
	_xp_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_xp_label)
	# Selo de Dia + barras de Vida e Folego no canto superior esquerdo.
	var selo = PanelContainer.new()
	selo.name = "SeloDia"
	selo.position = Vector2(8, 24)
	selo.size = Vector2(76, 76)
	selo.add_theme_stylebox_override("panel", _estilo(Color(0.3, 0.22, 0.13, 0.95), 14))
	add_child(selo)
	_dia_label = _rotulo("DIA\n1", 16)
	_dia_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dia_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo.add_child(_dia_label)
	_vida_barra = _barra(Color(0.35, 0.9, 0.4), 220, 24)
	_vida_barra.name = "VidaBarra"
	_vida_barra.position = Vector2(92, 28)
	add_child(_vida_barra)
	_vida_num_label = _rotulo("", 13)
	_vida_num_label.position = Vector2(98, 30)
	_vida_num_label.size = Vector2(210, 22)
	add_child(_vida_num_label)
	_folego_barra = _barra(Color(0.45, 0.8, 0.95), 220, 20)
	_folego_barra.name = "FolegoBarra"
	_folego_barra.position = Vector2(92, 58)
	add_child(_folego_barra)
	_folego_num_label = _rotulo("", 12)
	_folego_num_label.position = Vector2(98, 58)
	_folego_num_label.size = Vector2(210, 20)
	add_child(_folego_num_label)
	# Coluna de icones a esquerda abrindo os paineis.
	_coluna_icones = VBoxContainer.new()
	_coluna_icones.name = "ColunaIcones"
	_coluna_icones.position = Vector2(8, 112)
	_coluna_icones.add_theme_constant_override("separation", 4)
	add_child(_coluna_icones)
	var entradas = [
		["missoes", Color(0.6, 0.45, 0.25), "Missões", "IconeMissoes"],
		["construir", Color(0.75, 0.5, 0.25), "Construir", "IconeConstruir"],
		["arvore", Color(0.35, 0.7, 0.35), "Árvore", "IconeArvore"],
		["equipamentos", Color(0.7, 0.75, 0.85), "Equip.", "IconeEquipamentos"],
		["saberes", Color(0.85, 0.65, 0.3), "Saberes", "IconeSaberes"],
		["ilhas", Color(0.4, 0.75, 0.5), "Ilhas", "IconeIlhas"],
		["missoes", Color(0.55, 0.75, 0.85), "Tarefas", "IconeTarefas"],
		["saberes", Color(0.95, 0.7, 0.4), "Desafios", "IconeDesafios"],
		["ajuda", Color(0.95, 0.85, 0.5), "Ajuda", "IconeAjuda"],
	]
	for entrada in entradas:
		var btn = _botao_icone(entrada[0], entrada[1], entrada[2], entrada[3])
		var nome_icone = entrada[3]
		btn.pressed.connect(func(): _abrir_pelo_icone(nome_icone))
		_coluna_icones.add_child(btn)
	# Balao de quests ao lado da coluna, sem letra solta.
	if _balao_quests:
		_balao_quests.position = Vector2(76, 112)
		_balao_quests.custom_minimum_size = Vector2(360, 0)
	# Itens rapidos embaixo, no centro: icone desenhado + quantidade.
	_auto_coleta_label = _rotulo("", 13)
	_auto_coleta_label.name = "AutoColetaLabel"
	_auto_coleta_label.position = Vector2(372, 618)
	_auto_coleta_label.size = Vector2(560, 22)
	_auto_coleta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_auto_coleta_label)
	var hotbar = HBoxContainer.new()
	hotbar.name = "ItensRapidos"
	_hotbar_box = hotbar
	hotbar.position = Vector2(372, 644)
	hotbar.add_theme_constant_override("separation", 6)
	add_child(hotbar)
	var itens = [
		["wood", "madeira", Color(0.55, 0.38, 0.2), "Madeira"],
		["stone", "pedra", Color(0.6, 0.6, 0.65), "Pedra"],
		["comida", "comida", Color(0.9, 0.45, 0.3), "Comida"],
		["ferro", "ferro", Color(0.75, 0.6, 0.5), "Ferro"],
		["tabua", "tabua", Color(0.8, 0.62, 0.38), "Tábua"],
		["essencia", "essencia", Color(0.55, 0.9, 0.75), "Essência"],
		["cristal", "cristal", Color(0.65, 0.8, 1.0), "Cristal"],
		["resina", "resina", Color(0.95, 0.7, 0.3), "Resina"],
	]
	for item in itens:
		var slot = PanelContainer.new()
		slot.name = "Slot_" + item[0]
		slot.custom_minimum_size = Vector2(60, 60)
		slot.tooltip_text = item[3]
		slot.add_theme_stylebox_override("panel", _estilo(Color(0.2, 0.16, 0.11, 0.92), 10))
		hotbar.add_child(slot)
		var miolo = Control.new()
		miolo.custom_minimum_size = Vector2(60, 60)
		miolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(miolo)
		var icone = _IconeDesenhado.new(item[1], item[2])
		icone.position = Vector2(15, 0)
		icone.size = Vector2(30, 30)
		miolo.add_child(icone)
		var qtd = _rotulo("0", 15)
		qtd.position = Vector2(2, 34)
		qtd.size = Vector2(56, 22)
		qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		miolo.add_child(qtd)
		_hotbar_qtd[item[0]] = qtd
	# Slot da arma equipada no canto inferior direito.
	var arma_btn = _botao("", "SlotArma")
	arma_btn.custom_minimum_size = Vector2(84, 84)
	arma_btn.position = Vector2(1184, 616)
	arma_btn.size = Vector2(84, 84)
	arma_btn.tooltip_text = "Arma equipada - clique para trocar"
	var icone_arma = _IconeDesenhado.new("arma", Color(0.95, 0.75, 0.35))
	icone_arma.position = Vector2(22, 4)
	icone_arma.size = Vector2(40, 40)
	arma_btn.add_child(icone_arma)
	_arma_label = _rotulo("Sem arma", 11)
	_arma_label.position = Vector2(0, 52)
	_arma_label.size = Vector2(84, 28)
	_arma_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arma_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	arma_btn.add_child(_arma_label)
	arma_btn.pressed.connect(func(): _alternar_painel(_equip_panel))
	add_child(arma_btn)
	# Prompt de interacao perto do alvo, em balaozinho.
	_prompt_balao = PanelContainer.new()
	_prompt_balao.name = "PromptInteragir"
	_prompt_balao.position = Vector2(490, 596)
	_prompt_balao.size = Vector2(300, 40)
	_prompt_balao.add_theme_stylebox_override("panel", _estilo(Color(0.16, 0.24, 0.17, 0.95), 12))
	_prompt_balao.visible = false
	_prompt_balao.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_prompt_balao)
	_prompt_vbox = VBoxContainer.new()
	_prompt_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_balao.add_child(_prompt_vbox)
	_prompt_label = _rotulo("", 15)
	_prompt_balao.gui_input.connect(func(evento):
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			executar_contextual(false))
	_montar_painel_ilhas()
	_montar_painel_ajuda()
	var xp_sys = get_node_or_null("/root/Main/XpSystem")
	if xp_sys and xp_sys.has_signal("aviso_exibido"):
		xp_sys.aviso_exibido.connect(_on_aviso_exibido)
	if _inventario and _inventario.has_signal("mochila_cheia") and not _inventario.mochila_cheia.is_connected(_on_mochila_cheia):
		_inventario.mochila_cheia.connect(_on_mochila_cheia)
	_atualizar_layout_xp()

func _abrir_pelo_icone(nome_icone: String) -> void:
	match nome_icone:
		"IconeMissoes":
			if _balao_quests:
				_balao_quests.visible = not _balao_quests.visible
		"IconeConstruir":
			_alternar_painel_lateral()
		"IconeArvore":
			_alternar_painel(_hab_panel)
		"IconeEquipamentos":
			_alternar_painel(_equip_panel)
		"IconeSaberes":
			_alternar_painel(_saberes_panel)
		"IconeIlhas":
			_alternar_painel(_ilhas_panel)
			_atualizar_painel_ilhas()
		"IconeTarefas":
			_alternar_painel(_tarefas_panel)
			_atualizar_tarefas_desafios()
		"IconeDesafios":
			_alternar_painel(_desafios_panel)
			_atualizar_tarefas_desafios()
		"IconeAjuda":
			_alternar_painel(_ajuda_panel)

func _montar_painel_ilhas() -> void:
	_ilhas_panel = _painel_central(560, 420)
	_ilhas_panel.name = "IlhasPanel"
	var vbox = VBoxContainer.new()
	_ilhas_panel.add_child(vbox)
	vbox.add_child(_rotulo("Bosques da Floresta Antiga", 18))
	_ilhas_label = _rotulo("", 15)
	_ilhas_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ilhas_label.custom_minimum_size = Vector2(520, 300)
	vbox.add_child(_ilhas_label)
	var fechar = _botao("Fechar", "IlhasFecharButton")
	fechar.pressed.connect(func(): _ilhas_panel.visible = false)
	vbox.add_child(fechar)

func _atualizar_painel_ilhas() -> void:
	if not _ilhas_label:
		return
	var pontes = {}
	var main = get_node_or_null("/root/Main")
	if main:
		for c in main.get_children():
			if c.get("building_id") in ["ponte", "ponte2", "ponte3", "ponte4", "ponte5"]:
				pontes[c.building_id] = true
	var linhas = ["Clareira (sua casa) - aberta, sem sombras"]
	var bosques = [["ponte", "Bosque do Ferro - Ferro e Gosmas"], ["ponte2", "Bosque do Cristal - Cristal e o Guardião"],
		["ponte3", "Bosque Gelado - Gelo Eterno e Lobos"], ["ponte4", "Bosque das Cinzas - Obsidiana e Golems"],
		["ponte5", "Coração da Floresta - Essência Concentrada e a Sombra do Coração"]]
	for bosque in bosques:
		linhas.append(bosque[1] + (" - ABERTO" if pontes.has(bosque[0]) else " - construa a ponte"))
	_ilhas_label.text = "\n\n".join(linhas)

func _montar_painel_ajuda() -> void:
	_ajuda_panel = _painel_central(640, 460)
	_ajuda_panel.name = "AjudaPanel"
	var vbox = VBoxContainer.new()
	_ajuda_panel.add_child(vbox)
	vbox.add_child(_rotulo("Como jogar", 18))
	var texto = _rotulo("WASD/setas ou analógico: andar\nClique: ir, coletar e atacar\nE ou botão A perto das coisas: opção contextual (falar, queimar na Fogueira, montar, colher); segurar E move a construção\nX do controle: coletar/atacar perto\nY: construções por categoria e nível\nLB: trocar a arma equipada\n\nVocê respira Essência: o Fôlego desce longe da Fogueira. Queime Comida na Fogueira para virar Essência.\nA barra dourada no topo é o XP: coletar, construir, completar objetivo e derrotar sombra enchem; subir de nível libera ponto para a Árvore do Espírito (ícone da árvore à esquerda).\nC liga/desliga a auto-coleta. A barra de baixo é a mochila: começa com só 5 slots por tipo de item, item novo sem slot fica no chão; mais slots só com upgrades de mochila (Fibra, Couro de Casca, Viajante), Cartografia e Raiz I. Luma, a fadinha, coleta pertinho de você respeitando a mochila. Guardiões, depois, coletam pela floresta toda e entregam no Celeiro.\n\nLogistica: Guardioes livres pegam a tarefa de maior prioridade (icone Tarefas). Guardiao Lutador segue, protege a clareira ou caca nas outras ilhas - clique nele para modos e reparo com Essencia. Comedouro atrai criaturas que coletam, comem e produzem Adubo para a Horta. Duas Estacoes do Tronco Flutuante ligam Celeiros/ilhas com transporte automatico. Desafios (icone Desafios) pagam recompensa uma vez so.", 14)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(600, 360)
	vbox.add_child(texto)
	var fechar = _botao("Fechar", "AjudaFecharButton")
	fechar.pressed.connect(func(): _ajuda_panel.visible = false)
	vbox.add_child(fechar)

var _celeiro_panel: PanelContainer
var _celeiro_vbox: VBoxContainer

func _abrir_painel_celeiro() -> void:
	if not _celeiro_panel:
		_celeiro_panel = _painel_central(620, 520)
		_celeiro_panel.name = "CeleiroPanel"
		var rolagem = ScrollContainer.new()
		rolagem.custom_minimum_size = Vector2(600, 500)
		_celeiro_panel.add_child(rolagem)
		_celeiro_vbox = VBoxContainer.new()
		_celeiro_vbox.custom_minimum_size = Vector2(580, 0)
		rolagem.add_child(_celeiro_vbox)
	_atualizar_painel_celeiro()
	_celeiro_panel.visible = true

func _atualizar_painel_celeiro() -> void:
	if not _celeiro_vbox or not _inventario:
		return
	for filho in _celeiro_vbox.get_children():
		filho.get_parent().remove_child(filho)
		filho.free()
	var ocupados = _inventario.tipos_no_celeiro().size()
	var total = _inventario.slots_celeiro()
	_celeiro_vbox.add_child(_rotulo("Tronco-Celeiro — slots %d/%d ocupados (%d livres)" % [ocupados, total, maxi(total - ocupados, 0)], 18))
	var explica_celeiro = _rotulo("Guardar tira da mochila; retirar devolve para a mochila. Tipo novo sem slot é recusado; tipo já guardado empilha. Baú Grande aumenta os slots.", 13)
	explica_celeiro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explica_celeiro.custom_minimum_size = Vector2(560, 36)
	_celeiro_vbox.add_child(explica_celeiro)
	var tipos = _inventario.tipos_na_mochila()
	for tipo in _inventario.tipos_no_celeiro():
		if tipo not in tipos:
			tipos.append(tipo)
	tipos.sort()
	for tipo in tipos:
		var linha = HBoxContainer.new()
		var dados_icone = _icone_do_item(str(tipo))
		var icone = _IconeDesenhado.new(dados_icone[0], dados_icone[1])
		icone.custom_minimum_size = Vector2(26, 26)
		icone.size = Vector2(26, 26)
		linha.add_child(icone)
		var rotulo = _rotulo("%s — mochila %d · celeiro %d" % [_nome_item(str(tipo)), _inventario.consultar(str(tipo)), _inventario.consultar_celeiro(str(tipo))], 15)
		rotulo.custom_minimum_size = Vector2(300, 28)
		linha.add_child(rotulo)
		var guardar = _botao("Guardar", "Guardar_" + str(tipo))
		guardar.disabled = _inventario.consultar(str(tipo)) <= 0 or not _inventario.pode_guardar_celeiro(str(tipo))
		var tipo_guardar = str(tipo)
		guardar.pressed.connect(func():
			_inventario.guardar_no_celeiro(tipo_guardar, _inventario.consultar(tipo_guardar))
			_atualizar_painel_celeiro())
		linha.add_child(guardar)
		var retirar = _botao("Retirar", "Retirar_" + str(tipo))
		retirar.disabled = _inventario.consultar_celeiro(str(tipo)) <= 0 or not _inventario.pode_pegar(str(tipo))
		var tipo_retirar = str(tipo)
		retirar.pressed.connect(func():
			_inventario.retirar_do_celeiro(tipo_retirar, _inventario.consultar_celeiro(tipo_retirar))
			_atualizar_painel_celeiro())
		linha.add_child(retirar)
		_celeiro_vbox.add_child(linha)
	for i in maxi(total - ocupados, 0):
		_celeiro_vbox.add_child(_rotulo("· slot livre ·", 13))
	var fechar = _botao("Fechar", "CeleiroFecharButton")
	fechar.pressed.connect(func(): _celeiro_panel.visible = false)
	_celeiro_vbox.add_child(fechar)

var _timer_mochila_cheia: float = 0.0
func _on_mochila_cheia(item_id: String) -> void:
	var agora = Time.get_ticks_msec() / 1000.0
	if agora - _timer_mochila_cheia < 2.0:
		return
	_timer_mochila_cheia = agora
	_on_aviso_exibido("Mochila cheia! Sem slot para " + _nome_item(item_id) + " — use, venda ou amplie a mochila com um upgrade (painel da Mochila).")

func _atualizar_mochila() -> void:
	if not _inventario or not _hotbar_box:
		return
	if _auto_coleta_label:
		var detalhe = _inventario.detalhe_slots_mochila()
		var extra = ""
		if detalhe["acima_da_capacidade"]:
			extra = " (save antigo: itens preservados; guarde/jogue fora ate caber)"
		_auto_coleta_label.text = "AUTO COLETA DE ITENS  [C] " + ("LIGADO" if _inventario.auto_coleta() else "DESLIGADO") + "   ·   %s %d/%d tipos (%s)%s" % [_inventario.nome_mochila(), detalhe["ocupados"], detalhe["total"], detalhe["texto"], extra]
	var tipos = _inventario.tipos_na_mochila()
	var assinatura = ",".join(tipos) + "|" + str(_inventario.slots_mochila_exibidos()) + "/" + str(_inventario.slots_mochila()) + "|sel" + str(_slot_selecionado)
	for tipo in tipos:
		assinatura += "|" + tipo + "=" + str(_inventario.consultar(tipo))
	if assinatura == _mochila_assinatura:
		return
	_mochila_assinatura = assinatura
	for filho in _hotbar_box.get_children():
		filho.get_parent().remove_child(filho)
		filho.free()
	_hotbar_qtd.clear()
	var slots = _inventario.slots_mochila_exibidos()
	_hotbar_box.position.x = 640.0 - float(slots * 66) / 2.0
	for i in slots:
		var slot = Button.new()
		slot.custom_minimum_size = Vector2(60, 60)
		slot.focus_mode = Control.FOCUS_NONE
		var cor_slot = Color(0.45, 0.36, 0.14, 0.98) if i == _slot_selecionado else Color(0.2, 0.16, 0.11, 0.92)
		for estado in ["normal", "hover", "pressed", "focus"]:
			slot.add_theme_stylebox_override(estado, _estilo(cor_slot, 10))
		var indice_slot = i
		slot.pressed.connect(func(): selecionar_slot(indice_slot))
		_hotbar_box.add_child(slot)
		if i < tipos.size():
			var item_id = str(tipos[i])
			slot.name = "Slot_" + item_id
			slot.tooltip_text = _nome_item(item_id)
			var miolo = Control.new()
			miolo.custom_minimum_size = Vector2(60, 60)
			miolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(miolo)
			var dados_icone = _icone_do_item(item_id)
			var icone = _IconeDesenhado.new(dados_icone[0], dados_icone[1])
			icone.position = Vector2(15, 0)
			icone.size = Vector2(30, 30)
			miolo.add_child(icone)
			var qtd = _rotulo(str(_inventario.consultar(item_id)), 15)
			qtd.position = Vector2(2, 34)
			qtd.size = Vector2(56, 22)
			qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			miolo.add_child(qtd)
			_hotbar_qtd[item_id] = qtd

## Selecionar slot da mochila (clique, teclas 1-9, [ ]): destaca e
## mostra nome/quantidade + Jogar fora, Usar/Comer, Guardar no Celeiro.
func selecionar_slot(indice: int) -> void:
	if not _inventario:
		return
	var tipos = _inventario.tipos_na_mochila()
	if indice < 0 or indice >= tipos.size():
		_slot_selecionado = -1
		if _slot_opcoes:
			_slot_opcoes.visible = false
		_mochila_assinatura = ""
		_atualizar_mochila()
		return
	_slot_selecionado = indice
	_mochila_assinatura = ""
	_atualizar_mochila()
	_mostrar_opcoes_slot()

func item_slot_selecionado() -> String:
	if not _inventario or _slot_selecionado < 0:
		return ""
	var tipos = _inventario.tipos_na_mochila()
	return str(tipos[_slot_selecionado]) if _slot_selecionado < tipos.size() else ""

func _perto_do_celeiro() -> bool:
	var player = get_node_or_null("/root/Main/Player")
	var main = get_node_or_null("/root/Main")
	if not player or not main:
		return false
	for c in main.get_children():
		if c.get("building_id") in ["deposito", "celeiro", "bau_grande"] and player.global_position.distance_to(c.global_position) < 200.0:
			return true
	return false

func _mostrar_opcoes_slot() -> void:
	var item_id = item_slot_selecionado()
	if item_id == "":
		return
	if not _slot_opcoes:
		_slot_opcoes = PanelContainer.new()
		_slot_opcoes.name = "SlotOpcoesPanel"
		_slot_opcoes.add_theme_stylebox_override("panel", _estilo(Color(0.16, 0.12, 0.08, 0.96), 12))
		_slot_opcoes.position = Vector2(490, 375)
		_slot_opcoes.size = Vector2(300, 195)
		add_child(_slot_opcoes)
		_slot_opcoes_vbox = VBoxContainer.new()
		_slot_opcoes.add_child(_slot_opcoes_vbox)
	for filho in _slot_opcoes_vbox.get_children():
		filho.get_parent().remove_child(filho)
		filho.free()
	_slot_opcoes_vbox.add_child(_rotulo(_nome_item(item_id) + " x" + str(_inventario.consultar(item_id)), 16))
	var btn_fora1 = _botao("Jogar fora 1", "SlotJogarFora1")
	btn_fora1.pressed.connect(func(): jogar_fora_selecionado(1))
	_slot_opcoes_vbox.add_child(btn_fora1)
	var btn_fora_tudo = _botao("Jogar fora a pilha", "SlotJogarForaTudo")
	btn_fora_tudo.pressed.connect(func(): jogar_fora_selecionado(9999))
	_slot_opcoes_vbox.add_child(btn_fora_tudo)
	if item_id == "comida" or item_id in ["pocao_vida", "pocao_folego", "sopa_cogumelo", "bolo_mel", "flechas_cristal"]:
		var btn_usar = _botao("Usar / Comer", "SlotUsar")
		btn_usar.pressed.connect(func(): usar_selecionado())
		_slot_opcoes_vbox.add_child(btn_usar)
	var btn_guardar = _botao("Guardar no Celeiro", "SlotGuardarCeleiro")
	btn_guardar.disabled = not _perto_do_celeiro() or not _inventario.pode_guardar_celeiro(item_id)
	btn_guardar.pressed.connect(func():
		_inventario.guardar_no_celeiro(item_id, _inventario.consultar(item_id))
		selecionar_slot(-1))
	_slot_opcoes_vbox.add_child(btn_guardar)
	_slot_opcoes.visible = true

func jogar_fora_selecionado(qtd: int) -> bool:
	var item_id = item_slot_selecionado()
	var player = get_node_or_null("/root/Main/Player")
	if item_id == "" or not player:
		return false
	var ok = _inventario.jogar_fora(item_id, qtd, player.global_position + Vector2(0, 44))
	if ok:
		_on_aviso_exibido("Jogou fora " + _nome_item(item_id) + " — ficou no chão, dá pra pegar de novo.")
		if _inventario.consultar(item_id) <= 0:
			selecionar_slot(-1)
		else:
			_mochila_assinatura = ""
			_atualizar_mochila()
			_mostrar_opcoes_slot()
	return ok

func usar_selecionado() -> bool:
	var item_id = item_slot_selecionado()
	if item_id == "comida" and _inventario.consultar("comida") > 0:
		_inventario.remover("comida", 1)
		var player = get_node_or_null("/root/Main/Player")
		if player:
			player.folego = minf(player.folego + 20.0, player.folego_maximo())
		_on_aviso_exibido("Comeu 1 Comida: +20 de Fôlego.")
		_mochila_assinatura = ""
		_atualizar_mochila()
		_mostrar_opcoes_slot()
		return true
	var consumiveis = get_node_or_null("/root/Main/ConsumiveisSystem")
	if consumiveis and consumiveis.usar(item_id):
		_mochila_assinatura = ""
		_atualizar_mochila()
		_mostrar_opcoes_slot()
		return true
	return false

func _atualizar_layout_xp() -> void:
	if not _xp_barra:
		return
	var xp_sys = get_node_or_null("/root/Main/XpSystem")
	if xp_sys:
		_xp_barra.max_value = xp_sys.xp_necessario()
		_xp_barra.value = xp_sys.xp
		_xp_label.text = "Nv %d · XP %d/%d · Pontos de habilidade: %d" % [xp_sys.nivel, xp_sys.xp, xp_sys.xp_necessario(), xp_sys.pontos]
	var dia_noite = get_node_or_null("/root/Main/DiaNoiteSystem")
	if dia_noite and _dia_label:
		var numero_dia = int(dia_noite.get("dia")) if dia_noite.get("dia") != null else 1
		_dia_label.text = "DIA\n%d\n%s" % [numero_dia, dia_noite.nome_periodo()]
	var player = get_node_or_null("/root/Main/Player")
	if player:
		_vida_barra.max_value = player.vida_maxima
		_vida_barra.value = player.vida
		_vida_num_label.text = "Vida %d/%d" % [player.vida, player.vida_maxima]
		_folego_barra.max_value = 100
		_folego_barra.value = player.folego
		_folego_num_label.text = "Fôlego %d" % int(player.folego)
	_atualizar_mochila()
	var equip_sys = get_node_or_null("/root/Main/EquipamentosSystem")
	if equip_sys and _arma_label:
		var arma = equip_sys.equipado("arma")
		_arma_label.text = arma.nome if arma else "Sem arma"
	_atualizar_prompt_contextual()
	_atualizar_barras_progresso()
