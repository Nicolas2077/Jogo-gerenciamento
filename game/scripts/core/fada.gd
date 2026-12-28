extends Node2D

## Luma, a fadinha companheira do Espírito desde o primeiro minuto.
## Flutua ao lado da chama, ajuda a coletar o que está perto de você
## (1 item a cada pausa, sem substituir os Guardiões, que coletam
## sozinhos pela floresta inteira) e fala em balãozinho nos
## momentos-chave. Sem class_name: nada de depender do cache.

const MaquinaEstados = preload("res://scripts/systems/maquina_estados.gd")

var nome_fada: String = "Luma"
var maquina = MaquinaEstados.new("vagando")
var coletas: int = 0
var falas_vistas: Array[String] = []

var _player: Node2D = null
var _inventario = null
var _tempo: float = 0.0
var _alvo = null
var _pausa_coleta: float = 0.0
var _busca_timer: float = 0.0
var _fala_texto: String = ""
var _fala_timer: float = 0.0
var _carregando: String = ""
var _drop_alvo = null
var _carregando_drop_id: String = ""
var _carregando_drop_qtd: int = 0


## Skins/roupas da Luma: desbloqueadas completando missoes dificeis
## (chefes, ilhas avancadas, desafios). Fonte unica: o menu
## Equipamento le daqui, o desenho no mundo usa as mesmas cores.
## Desbloqueada mora no inventario (skin_luma_<id>, save guarda);
## equipada tambem (skin_luma_equipada = indice + 1).
const SKINS := [
	{"id": "folha", "nome": "Vestido de Folha", "missao": "Roupa inicial da Luma", "dica_curta": "Roupa inicial",
		"efeito": "Coleta pertinho de voce", "vestido": Color(0.45, 0.85, 0.45),
		"asa": Color(0.75, 0.95, 1.0, 0.75), "cabelo": Color(0.95, 0.8, 0.3),
		"brilho": Color(1.0, 0.95, 0.55), "pausa_mult": 1.0, "raio_bonus": 0.0, "vel_mult": 1.0},
	{"id": "ferrugem", "nome": "Armadurinha de Ferrugem", "missao": "Missao dificil: derrote 10 sombras nas outras ilhas", "dica_curta": "Derrote 10 sombras",
		"efeito": "Luma coleta 20% mais rapido", "vestido": Color(0.72, 0.42, 0.25),
		"asa": Color(1.0, 0.8, 0.6, 0.75), "cabelo": Color(0.55, 0.3, 0.18),
		"brilho": Color(1.0, 0.7, 0.4), "pausa_mult": 0.8, "raio_bonus": 0.0, "vel_mult": 1.0},
	{"id": "mel", "nome": "Vestido de Mel", "missao": "Missao dificil: alimente criaturas 15 vezes e colha 50 Comida", "dica_curta": "Alimente 15x + colha 50",
		"efeito": "Luma enxerga drops 40px mais longe", "vestido": Color(0.98, 0.72, 0.18),
		"asa": Color(1.0, 0.92, 0.6, 0.8), "cabelo": Color(0.45, 0.3, 0.1),
		"brilho": Color(1.0, 0.85, 0.35), "pausa_mult": 1.0, "raio_bonus": 40.0, "vel_mult": 1.0},
	{"id": "cristal", "nome": "Manto de Cristal", "missao": "Missao dificil: derrote o chefe do Bosque do Cristal", "dica_curta": "Derrote o chefe do Cristal",
		"efeito": "Luma enxerga drops 70px mais longe", "vestido": Color(0.45, 0.8, 0.95),
		"asa": Color(0.8, 0.95, 1.0, 0.85), "cabelo": Color(0.65, 0.9, 1.0),
		"brilho": Color(0.6, 0.9, 1.0), "pausa_mult": 1.0, "raio_bonus": 70.0, "vel_mult": 1.05},
	{"id": "geada", "nome": "Veu de Geada", "missao": "Missao dificil: abra o Bosque Gelado e derrote 20 sombras", "dica_curta": "Gelado + 20 sombras",
		"efeito": "Luma voa 15% mais rapido", "vestido": Color(0.85, 0.95, 1.0),
		"asa": Color(0.95, 1.0, 1.0, 0.85), "cabelo": Color(0.9, 0.97, 1.0),
		"brilho": Color(0.85, 0.95, 1.0), "pausa_mult": 0.9, "raio_bonus": 30.0, "vel_mult": 1.15},
	{"id": "cinzas", "nome": "Capa de Cinzas", "missao": "Missao dificil: abra o Bosque das Cinzas e monte 3 Guardioes", "dica_curta": "Cinzas + 3 Guardioes",
		"efeito": "Luma coleta 35% mais rapido", "vestido": Color(0.3, 0.28, 0.32),
		"asa": Color(0.65, 0.6, 0.65, 0.8), "cabelo": Color(0.2, 0.18, 0.22),
		"brilho": Color(1.0, 0.5, 0.25), "pausa_mult": 0.65, "raio_bonus": 30.0, "vel_mult": 1.1},
	{"id": "coracao", "nome": "Vestido do Coracao", "missao": "Missao dificil: derrote a Sombra do Coracao", "dica_curta": "Derrote a Sombra do Coracao",
		"efeito": "Coleta 40% mais rapido, +100px de raio, voa 20% mais rapido", "vestido": Color(0.92, 0.3, 0.45),
		"asa": Color(1.0, 0.75, 0.85, 0.9), "cabelo": Color(1.0, 0.85, 0.4),
		"brilho": Color(1.0, 0.55, 0.65), "pausa_mult": 0.6, "raio_bonus": 100.0, "vel_mult": 1.2},
	{"id": "amanhecer", "nome": "Vestido do Amanhecer", "missao": "Missao dificil: abra o Bosque do Amanhecer", "dica_curta": "Abra o Amanhecer",
		"efeito": "Coleta 45% mais rapido e +120px de raio", "vestido": Color(1.0, 0.8, 0.35),
		"asa": Color(1.0, 0.92, 0.7, 0.9), "cabelo": Color(0.95, 0.6, 0.25),
		"brilho": Color(1.0, 0.85, 0.4), "pausa_mult": 0.55, "raio_bonus": 120.0, "vel_mult": 1.2},
	{"id": "coruja", "nome": "Manto da Coruja", "missao": "Missao dificil: derrote a Coruja do Amanhecer", "dica_curta": "Derrote a Coruja",
		"efeito": "Voa 30% mais rapido e enxerga +140px", "vestido": Color(0.55, 0.4, 0.7),
		"asa": Color(0.8, 0.7, 1.0, 0.9), "cabelo": Color(0.35, 0.25, 0.5),
		"brilho": Color(0.85, 0.7, 1.0), "pausa_mult": 0.6, "raio_bonus": 140.0, "vel_mult": 1.3},
	{"id": "guardia_mor", "nome": "Uniforme da Guardia-Mor", "missao": "Missao dificil: monte 8 Guardioes", "dica_curta": "Monte 8 Guardioes",
		"efeito": "Coleta 50% mais rapido", "vestido": Color(0.3, 0.55, 0.85),
		"asa": Color(0.75, 0.9, 1.0, 0.9), "cabelo": Color(0.9, 0.9, 0.95),
		"brilho": Color(0.6, 0.85, 1.0), "pausa_mult": 0.5, "raio_bonus": 80.0, "vel_mult": 1.15},
]
var skin_equipada: String = "folha"
var _timer_skins: float = 0.0

## Slot da Luma: item que ela prioriza coletar (configuravel no
## painel do companion). Regra do Nicolas: ela so coleta tipo que
## ja esta na mochila do Espirito (empilha) ou o item do slot dela
## quando cabe; mochila cheia de tipos, ela nao traz tipo novo pra
## jogar no chao — espera e explica no balaozinho.
const ITENS_SLOT := ["", "wood", "stone", "comida", "essencia", "ferro", "cristal", "tabua", "fibra", "cogumelo", "mel"]
var slot_item: String = ""
var _avisou_mochila_cheia: bool = false

func definir_slot_item(item_id: String) -> void:
	slot_item = item_id
	_avisou_mochila_cheia = false
	if _inventario:
		var atual = _conta("luma_slot_indice")
		if atual > 0:
			_inventario.remover("luma_slot_indice", atual)
		var indice = ITENS_SLOT.find(item_id)
		if indice > 0:
			_inventario.adicionar("luma_slot_indice", indice)
	falar("Meu slot agora e: " + (item_id if item_id != "" else "o que couber na sua mochila") + "!", 3.0)

func _restaurar_slot_item() -> void:
	var indice = _conta("luma_slot_indice")
	slot_item = str(ITENS_SLOT[indice]) if indice > 0 and indice < ITENS_SLOT.size() else ""

func pode_coletar_tipo(item_id: String) -> bool:
	if not _inventario:
		_conta("luma_slot_indice")
	if not _inventario:
		return true
	var tipos = _inventario.tipos_na_mochila()
	if item_id in tipos:
		return true  # ja esta no seu slot: empilha
	var tem_vaga = tipos.size() < _inventario.slots_mochila()
	if not tem_vaga:
		return false  # mochila cheia: nao traz tipo novo pro chao
	return slot_item == "" or item_id == slot_item

func _explicar_espera() -> void:
	if _avisou_mochila_cheia:
		return
	_avisou_mochila_cheia = true
	falar("Sua mochila ta cheia de tipos! So trago o que ja tem nela ou meu slot. Guarda ou joga algo fora que eu volto.", 4.5)

func _conta(chave: String) -> int:
	if not _inventario:
		var main = get_parent()
		_inventario = main.get_node_or_null("InventarioSystem") if main else null
	return _inventario.consultar(chave) if _inventario else 0

func _ponte_aberta(building_id: String) -> bool:
	var main = get_parent()
	if not main:
		return false
	for c in main.get_children():
		if str(c.get("building_id")) == building_id and not c.is_queued_for_deletion():
			return true
	return false

func skin_def(skin_id: String) -> Dictionary:
	for skin in SKINS:
		if str(skin["id"]) == skin_id:
			return skin
	return SKINS[0]

func skin_desbloqueada(skin_id: String) -> bool:
	return skin_id == "folha" or _conta("skin_luma_" + skin_id) > 0

func _condicao_skin(skin_id: String) -> bool:
	match skin_id:
		"folha": return true
		"ferrugem": return _conta("sombras_derrotadas") >= 10
		"mel": return _conta("criaturas_alimentadas") >= 15 and _conta("comida_colhida") >= 50
		"cristal": return _conta("chefe_derrotado") > 0
		"geada": return _ponte_aberta("ponte3") and _conta("sombras_derrotadas") >= 20
		"cinzas": return _ponte_aberta("ponte4") and _conta("robo_montado") >= 3
		"coracao": return _conta("chefe_final_derrotado") > 0
		"amanhecer": return _ponte_aberta("ponte6")
		"coruja": return _conta("chefe_amanhecer_derrotado") > 0
		"guardia_mor": return _conta("robo_montado") >= 8
	return false

## Confere as missoes dificeis e desbloqueia a roupa na hora.
## Retorna quantas skins novas entraram.
func verificar_skins() -> int:
	if not _inventario:
		_conta("skin_luma_folha")
	if not _inventario:
		return 0
	var novas = 0
	for skin in SKINS:
		var skin_id = str(skin["id"])
		if skin_id == "folha" or skin_desbloqueada(skin_id):
			continue
		if _condicao_skin(skin_id):
			_inventario.adicionar("skin_luma_" + skin_id, 1)
			novas += 1
			falar("Missao dificil cumprida! Ganhei roupa nova: " + str(skin["nome"]) + "!", 5.0)
			var construcao = get_parent().get_node_or_null("ConstrucaoSystem") if get_parent() else null
			if construcao and construcao.has_signal("aviso_exibido"):
				construcao.emit_signal("aviso_exibido", "Nova skin da Luma: " + str(skin["nome"]) + " — equipe no Menu > Equipamento > Companion.")
	return novas

func equipar_skin(skin_id: String) -> bool:
	if not skin_desbloqueada(skin_id):
		return false
	skin_equipada = skin_id
	if _inventario:
		var atual = _conta("skin_luma_equipada")
		if atual > 0:
			_inventario.remover("skin_luma_equipada", atual)
		var indice = 0
		for i in SKINS.size():
			if str(SKINS[i]["id"]) == skin_id:
				indice = i
		_inventario.adicionar("skin_luma_equipada", indice + 1)
	queue_redraw()
	return true

func _restaurar_skin_equipada() -> void:
	var indice = _conta("skin_luma_equipada") - 1
	if indice >= 0 and indice < SKINS.size() and skin_desbloqueada(str(SKINS[indice]["id"])):
		skin_equipada = str(SKINS[indice]["id"])
	else:
		skin_equipada = "folha"
	queue_redraw()

func skins_desbloqueadas() -> int:
	var total = 0
	for skin in SKINS:
		if skin_desbloqueada(str(skin["id"])):
			total += 1
	return total

const RAIO_AJUDA := 280.0  # só ajuda no que está perto do Espírito
const PAUSA_ENTRE_COLETAS := 2.5
const VELOCIDADE := 340.0

func _ready() -> void:
	add_to_group("fada")
	z_index = 50
	var main = get_parent()
	if main:
		_player = main.get_node_or_null("Player")
		_inventario = main.get_node_or_null("InventarioSystem")
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		if construcao and construcao.has_signal("construcao_criada"):
			construcao.construcao_criada.connect(_on_construcao_criada)
	if _player:
		global_position = _player.global_position + Vector2(56, -44)
	_restaurar_skin_equipada()
	_restaurar_slot_item()
	verificar_skins()
	_falar_uma_vez("inicio", "Oi! Eu sou a Luma. Coleto pertinho de você, tá?", 5.0)

func estado_atual() -> String:
	return maquina.atual

func definir_estado(novo_estado: String) -> bool:
	return maquina.definir(novo_estado)

var _timer_redesenho: float = 0.0

func _redesenhar_se_visivel(delta: float, intervalo: float = 0.083) -> void:
	_timer_redesenho -= delta
	if _timer_redesenho > 0.0:
		return
	_timer_redesenho = intervalo
	if get_viewport_rect().grow(160.0).has_point(get_canvas_transform() * global_position):
		queue_redraw()

func falar(texto: String, duracao: float = 3.5) -> void:
	_fala_texto = texto
	_fala_timer = minf(duracao, 3.2)
	queue_redraw()

func _falar_uma_vez(chave: String, texto: String, duracao: float = 3.5) -> void:
	if falas_vistas.has(chave):
		return
	falas_vistas.append(chave)
	falar(texto, duracao)

func _on_construcao_criada(id: String, _posicao: Vector2) -> void:
	match id:
		"deposito":
			_falar_uma_vez("deposito", "Celeiro pronto! Os Guardiões entregam aqui e cabe mais na vila.")
		"fazenda":
			_falar_uma_vez("horta", "Horta plantada! Comida vira Essência na Fogueira.")
		"fogueira":
			_falar_uma_vez("fogueira", "Queima Comida aqui e respira Essência, chama!")
		"ponte":
			_falar_uma_vez("ponte", "A Ponte de Raízes! O Bosque do Ferro espera...")
		"oficina":
			_falar_uma_vez("oficina", "Ateliê pronto! Falta o Ninho pra montar um Guardião.")
		"casa":
			_falar_uma_vez("ninho", "Ninho pronto! Agora sim, monta nosso primeiro Guardião!")

func _process(delta: float) -> void:
	_tempo += delta
	_timer_skins -= delta
	if _timer_skins <= 0.0:
		_timer_skins = 1.0
		verificar_skins()
	maquina.avancar(delta)
	if _fala_timer > 0.0:
		_fala_timer -= delta
		if _fala_timer <= 0.0:
			_fala_texto = ""
	if not _player or not is_instance_valid(_player):
		var main = get_parent()
		_player = main.get_node_or_null("Player") if main else null
		if not _player:
			return
	_pausa_coleta = maxf(_pausa_coleta - delta, 0.0)
	_busca_timer -= delta
	# Luma pega drop pertinho do Espirito e traz aos pes dele.
	if _carregando_drop_id != "":
		definir_estado("carregando")
		var destino_pe = _player.global_position + Vector2(30, 18)
		global_position = global_position.move_toward(destino_pe, VELOCIDADE * float(skin_def(skin_equipada)["vel_mult"]) * delta)
		if global_position.distance_to(destino_pe) < 24.0:
			if _inventario:
				_inventario.dropar_no_chao(_carregando_drop_id, _carregando_drop_qtd, _player.global_position + Vector2(26, 30), null, "luma_entregue")
			_carregando_drop_id = ""
			_carregando_drop_qtd = 0
			_carregando = ""
			_pausa_coleta = 0.8
		_redesenhar_se_visivel(delta)
		return
	if _drop_alvo != null and is_instance_valid(_drop_alvo) and not _drop_alvo.is_queued_for_deletion():
		definir_estado("perseguindo")
		var destino_drop = _drop_alvo.global_position + Vector2(0, -24)
		global_position = global_position.move_toward(destino_drop, VELOCIDADE * float(skin_def(skin_equipada)["vel_mult"]) * delta)
		if global_position.distance_to(destino_drop) < 26.0:
			_carregando_drop_id = str(_drop_alvo.item_id)
			_carregando_drop_qtd = int(_drop_alvo.quantidade)
			_carregando = _carregando_drop_id
			_drop_alvo.queue_free()
			_drop_alvo = null
		_redesenhar_se_visivel(delta)
		return
	_drop_alvo = null
	if _alvo == null and _pausa_coleta <= 0.0 and _busca_timer <= 0.0:
		_busca_timer = 0.4
		_drop_alvo = _drop_perto()
		if _drop_alvo == null:
			_alvo = _recurso_perto()
	var destino: Vector2
	if _alvo != null and is_instance_valid(_alvo) and _alvo.quantidade_restante > 0:
		definir_estado("perseguindo")
		destino = _alvo.global_position + Vector2(0, -30)
		if global_position.distance_to(destino) < 26.0:
			definir_estado("coletando")
			_coletar_alvo()
	else:
		_alvo = null
		definir_estado("seguindo" if _pausa_coleta <= 0.0 else "esperando")
		# Flutua em órbita suave ao lado do Espírito.
		var angulo = _tempo * 1.4
		destino = _player.global_position + Vector2(56.0 + cos(angulo) * 14.0, -46.0 + sin(angulo * 1.7) * 10.0)
	if global_position.distance_to(_player.global_position) > 700.0:
		global_position = _player.global_position + Vector2(56, -44)
		_alvo = null
	else:
		global_position = global_position.move_toward(destino, VELOCIDADE * float(skin_def(skin_equipada)["vel_mult"]) * delta)
	_redesenhar_se_visivel(delta)

func _drop_perto():
	if not _player:
		return null
	var melhor = null
	var menor := RAIO_AJUDA + float(skin_def(skin_equipada)["raio_bonus"])
	for item in get_tree().get_nodes_in_group("itens_chao"):
		if not is_instance_valid(item) or item.is_queued_for_deletion() or item.reservado():
			continue
		if str(item.origem) == "luma_entregue":
			continue
		if not pode_coletar_tipo(str(item.item_id)):
			continue
		var d = _player.global_position.distance_to(item.global_position)
		# Pertinho com auto-coleta ligada o Espirito pega sozinho.
		if d < 80.0 and _inventario and _inventario.auto_coleta():
			continue
		if d < menor:
			menor = d
			melhor = item
	return melhor

func _recurso_perto():
	if _inventario and not _inventario.auto_coleta():
		return null
	var melhor = null
	var menor := RAIO_AJUDA + float(skin_def(skin_equipada)["raio_bonus"])
	var bloqueado_perto = false
	for node in get_tree().get_nodes_in_group("recursos"):
		if node.get("resource_id") == null or node.quantidade_restante <= 0:
			continue
		if not pode_coletar_tipo(str(node.resource_id)):
			if _player.global_position.distance_to(node.global_position) < RAIO_AJUDA:
				bloqueado_perto = true
			continue
		# Tipo ja esperando no chao perto do Espirito: nao derruba outro
		# por cima (mochila cheia ou auto-coleta desligada depois).
		var ja_no_chao = false
		for item_chao in get_tree().get_nodes_in_group("itens_chao"):
			if is_instance_valid(item_chao) and str(item_chao.item_id) == str(node.resource_id) and not item_chao.reservado() and _player.global_position.distance_to(item_chao.global_position) < 240.0:
				ja_no_chao = true
				break
		if ja_no_chao:
			continue
		var d = _player.global_position.distance_to(node.global_position)
		if d < menor:
			menor = d
			melhor = node
	if melhor == null and bloqueado_perto:
		_explicar_espera()
	elif melhor != null:
		_avisou_mochila_cheia = false
	return melhor

func _coletar_alvo() -> void:
	if not is_instance_valid(_alvo):
		_alvo = null
		return
	var alvo_coleta = _alvo
	var colhido = alvo_coleta.coletar(1)
	if colhido > 0:
		if not _inventario:
			var main = get_parent()
			_inventario = main.get_node_or_null("InventarioSystem") if main else null
		if _inventario:
			# A Luma derruba o item no chao: quem pega e o Espirito
			# (auto-coleta ao encostar, ou [E] com ela desligada).
			_inventario.dropar_no_chao(str(alvo_coleta.resource_id), colhido,
				alvo_coleta.global_position + Vector2(0, 20), null, "luma")
			_inventario.adicionar("fada_coletas", 1)
		coletas += colhido
		_carregando = str(alvo_coleta.resource_id)
		_falar_uma_vez("primeira_coleta", "Derrubei um pra você! Encosta que a auto-coleta pega.")
	_pausa_coleta = PAUSA_ENTRE_COLETAS * float(skin_def(skin_equipada)["pausa_mult"])
	_alvo = null

# --- Save / Load ---
func salvar_estado() -> Dictionary:
	return {"coletas": coletas, "falas": falas_vistas.duplicate(), "skin_equipada": skin_equipada, "slot_item": slot_item,
		"x": global_position.x, "y": global_position.y}

func carregar_estado(dados: Dictionary) -> void:
	coletas = int(dados.get("coletas", 0))
	falas_vistas.clear()
	for chave in dados.get("falas", []):
		falas_vistas.append(str(chave))
	if dados.has("x") and dados.has("y"):
		global_position = Vector2(float(dados["x"]), float(dados["y"]))
	_fala_texto = ""
	_fala_timer = 0.0
	if dados.has("skin_equipada") and skin_desbloqueada(str(dados["skin_equipada"])):
		skin_equipada = str(dados["skin_equipada"])
	else:
		_restaurar_skin_equipada()
	_restaurar_slot_item()
	slot_item = str(dados.get("slot_item", slot_item))
	verificar_skins()
	queue_redraw()

func zerar() -> void:
	skin_equipada = "folha"
	slot_item = ""
	_avisou_mochila_cheia = false
	coletas = 0
	falas_vistas.clear()
	_alvo = null
	_pausa_coleta = 0.0
	if _player and is_instance_valid(_player):
		global_position = _player.global_position + Vector2(56, -44)
	_falar_uma_vez("inicio", "Oi! Eu sou a Luma. Coleto pertinho de você, tá?", 5.0)

## Acessorio que diferencia cada roupa no mundo.
func _desenhar_acessorio_skin(centro: Vector2, skin: Dictionary) -> void:
	match str(skin["id"]):
		"folha":
			draw_colored_polygon(PackedVector2Array([centro + Vector2(2, -19), centro + Vector2(13, -26), centro + Vector2(11, -15)]), Color(0.35, 0.75, 0.35))
		"ferrugem":
			draw_arc(centro + Vector2(0, -12), 9.5, PI, TAU, 14, Color(0.6, 0.35, 0.2), 5.0)
			draw_circle(centro + Vector2(-9, -2), 4.5, Color(0.65, 0.38, 0.22))
			draw_circle(centro + Vector2(9, -2), 4.5, Color(0.65, 0.38, 0.22))
		"mel":
			draw_line(centro + Vector2(-6, 4), centro + Vector2(6, 4), Color(0.4, 0.28, 0.08), 3.0)
			draw_line(centro + Vector2(-7, 10), centro + Vector2(7, 10), Color(0.4, 0.28, 0.08), 3.0)
			draw_circle(centro + Vector2(0, -21), 3.5, Color(1.0, 0.8, 0.25))
		"cristal":
			for dx in [-7.0, 0.0, 7.0]:
				draw_colored_polygon(PackedVector2Array([centro + Vector2(dx - 3, -18), centro + Vector2(dx, -29), centro + Vector2(dx + 3, -18)]), Color(0.65, 0.92, 1.0))
		"geada":
			for dx in [-12.0, 12.0]:
				draw_circle(centro + Vector2(dx, -14), 2.2, Color.WHITE)
				draw_circle(centro + Vector2(dx, -6), 1.8, Color.WHITE)
			draw_arc(centro + Vector2(0, -12), 10.0, PI, TAU, 14, Color.WHITE, 3.0)
		"cinzas":
			draw_colored_polygon(PackedVector2Array([centro + Vector2(-8, -4), centro + Vector2(-16, 18), centro + Vector2(-4, 14)]), Color(0.22, 0.2, 0.26))
			draw_circle(centro + Vector2(0, 6), 3.0, Color(1.0, 0.5, 0.22))
		"coracao":
			draw_circle(centro + Vector2(-3.5, -22), 4.0, Color(0.95, 0.3, 0.45))
			draw_circle(centro + Vector2(3.5, -22), 4.0, Color(0.95, 0.3, 0.45))
			draw_colored_polygon(PackedVector2Array([centro + Vector2(-7, -21), centro + Vector2(7, -21), centro + Vector2(0, -13)]), Color(0.95, 0.3, 0.45))

func _draw() -> void:
	var bob = sin(_tempo * 5.0) * 3.0
	var centro = Vector2(0, bob)
	var skin = skin_def(skin_equipada)
	var cor_brilho: Color = skin["brilho"]
	# Brilho da roupa equipada
	draw_circle(centro, 26, Color(cor_brilho, 0.18))
	draw_circle(centro, 17, Color(cor_brilho, 0.25))
	# Asinhas batendo
	var asa = sin(_tempo * 18.0) * 6.0
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(-4, -4), centro + Vector2(-26, -16 - asa), centro + Vector2(-20, 2)]),
		skin["asa"])
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(4, -4), centro + Vector2(26, -16 + asa), centro + Vector2(20, 2)]),
		skin["asa"])
	# Vestidinho de folha e cabecinha
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(-8, 14), centro + Vector2(8, 14), centro + Vector2(4, -4), centro + Vector2(-4, -4)]),
		skin["vestido"])
	draw_circle(centro + Vector2(0, -11), 9.5, Color(0.35, 0.25, 0.12, 1))
	draw_circle(centro + Vector2(0, -11), 8, Color(1.0, 0.88, 0.72, 1))
	draw_circle(centro + Vector2(-5.5, -8), 2.2, Color(1.0, 0.65, 0.6, 0.85))  # bochechas
	draw_circle(centro + Vector2(5.5, -8), 2.2, Color(1.0, 0.65, 0.6, 0.85))
	draw_arc(centro + Vector2(0, -13), 8.5, PI, TAU, 12, skin["cabelo"], 4.0)
	_desenhar_acessorio_skin(centro, skin)
	draw_circle(centro + Vector2(-3, -11), 1.6, Color(0.15, 0.2, 0.15, 1))
	draw_circle(centro + Vector2(3, -11), 1.6, Color(0.15, 0.2, 0.15, 1))
	# Itemzinho carregado nas maos, com a cor do recurso
	if _carregando != "" and _pausa_coleta > 0.0:
		var cores_item = {"wood": Color(0.55, 0.38, 0.2), "stone": Color(0.6, 0.6, 0.65),
			"comida": Color(0.9, 0.45, 0.3), "essencia": Color(0.55, 0.9, 0.75)}
		var cor_item = cores_item.get(_carregando, Color(0.95, 0.8, 0.4))
		draw_circle(centro + Vector2(12, 8), 7, Color(0, 0, 0, 0.2))
		draw_circle(centro + Vector2(12, 6), 6, cor_item)
		draw_circle(centro + Vector2(10, 4), 2.5, cor_item.lightened(0.55))
	for i in 3:
		var ang = _tempo * 3.0 + float(i) * TAU / 3.0
		draw_circle(centro + Vector2(cos(ang) * 20.0, sin(ang) * 14.0), 2.0, Color(1, 0.95, 0.6, 0.9))
	# Balãozinho de fala
	if _fala_texto != "":
		var fonte = ThemeDB.fallback_font
		var largura = clampf(_fala_texto.length() * 6.1 + 24.0, 140.0, 300.0)
		var caixa = Rect2(-largura / 2.0, -78, largura, 34)
		draw_rect(caixa, Color(1.0, 0.98, 0.9, 0.92))
		draw_rect(caixa, Color(0.45, 0.32, 0.16, 1), false, 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-6, -46), Vector2(6, -46), Vector2(0, -34)]), Color(1.0, 0.98, 0.9, 0.96))
		draw_string(fonte, Vector2(-largura / 2.0 + 10, -62), nome_fada + ":",
			HORIZONTAL_ALIGNMENT_LEFT, largura - 20, 11, Color(0.45, 0.32, 0.16, 1))
		draw_string(fonte, Vector2(-largura / 2.0 + 10, -48), _fala_texto,
			HORIZONTAL_ALIGNMENT_LEFT, largura - 20, 11, Color(0.2, 0.16, 0.1, 1))
