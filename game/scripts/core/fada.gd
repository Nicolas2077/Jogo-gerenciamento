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
	_fala_timer = duracao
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
	if _alvo == null and _pausa_coleta <= 0.0 and _busca_timer <= 0.0:
		_busca_timer = 0.4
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
		global_position = global_position.move_toward(destino, VELOCIDADE * delta)
	_redesenhar_se_visivel(delta)

func _recurso_perto():
	if _inventario and not _inventario.auto_coleta():
		return null
	var melhor = null
	var menor := RAIO_AJUDA
	for node in get_tree().get_nodes_in_group("recursos"):
		if node.get("resource_id") == null or node.quantidade_restante <= 0:
			continue
		if _inventario and not _inventario.pode_pegar(str(node.resource_id)):
			continue
		var d = _player.global_position.distance_to(node.global_position)
		if d < menor:
			menor = d
			melhor = node
	return melhor

func _coletar_alvo() -> void:
	if not is_instance_valid(_alvo):
		_alvo = null
		return
	if _inventario and not _inventario.pode_pegar(str(_alvo.resource_id)):
		_inventario.emit_signal("mochila_cheia", str(_alvo.resource_id))
		_alvo = null
		_pausa_coleta = PAUSA_ENTRE_COLETAS
		return
	var colhido = _alvo.coletar(1)
	if colhido > 0:
		if not _inventario:
			var main = get_parent()
			_inventario = main.get_node_or_null("InventarioSystem") if main else null
		if _inventario:
			_inventario.adicionar(_alvo.resource_id, colhido)
			_inventario.adicionar("fada_coletas", 1)
		coletas += colhido
		_carregando = _alvo.resource_id
		_falar_uma_vez("primeira_coleta", "Peguei um pra você! Perto de mim eu ajudo sempre.")
	_pausa_coleta = PAUSA_ENTRE_COLETAS
	_alvo = null

# --- Save / Load ---
func salvar_estado() -> Dictionary:
	return {"coletas": coletas, "falas": falas_vistas.duplicate(),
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

func zerar() -> void:
	coletas = 0
	falas_vistas.clear()
	_alvo = null
	_pausa_coleta = 0.0
	if _player and is_instance_valid(_player):
		global_position = _player.global_position + Vector2(56, -44)
	_falar_uma_vez("inicio", "Oi! Eu sou a Luma. Coleto pertinho de você, tá?", 5.0)

func _draw() -> void:
	var bob = sin(_tempo * 5.0) * 3.0
	var centro = Vector2(0, bob)
	# Brilho
	draw_circle(centro, 26, Color(1.0, 0.95, 0.55, 0.18))
	draw_circle(centro, 17, Color(1.0, 0.95, 0.6, 0.25))
	# Asinhas batendo
	var asa = sin(_tempo * 18.0) * 6.0
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(-4, -4), centro + Vector2(-26, -16 - asa), centro + Vector2(-20, 2)]),
		Color(0.75, 0.95, 1.0, 0.75))
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(4, -4), centro + Vector2(26, -16 + asa), centro + Vector2(20, 2)]),
		Color(0.75, 0.95, 1.0, 0.75))
	# Vestidinho de folha e cabecinha
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(-8, 14), centro + Vector2(8, 14), centro + Vector2(4, -4), centro + Vector2(-4, -4)]),
		Color(0.45, 0.85, 0.45, 1))
	draw_circle(centro + Vector2(0, -11), 9.5, Color(0.35, 0.25, 0.12, 1))
	draw_circle(centro + Vector2(0, -11), 8, Color(1.0, 0.88, 0.72, 1))
	draw_circle(centro + Vector2(-5.5, -8), 2.2, Color(1.0, 0.65, 0.6, 0.85))  # bochechas
	draw_circle(centro + Vector2(5.5, -8), 2.2, Color(1.0, 0.65, 0.6, 0.85))
	draw_arc(centro + Vector2(0, -13), 8.5, PI, TAU, 12, Color(0.95, 0.8, 0.3, 1), 4.0)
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
		var largura = clampf(_fala_texto.length() * 6.2 + 24.0, 150.0, 320.0)
		var caixa = Rect2(-largura / 2.0, -86, largura, 40)
		draw_rect(caixa, Color(1.0, 0.98, 0.9, 0.96))
		draw_rect(caixa, Color(0.45, 0.32, 0.16, 1), false, 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-6, -46), Vector2(6, -46), Vector2(0, -34)]), Color(1.0, 0.98, 0.9, 0.96))
		draw_string(fonte, Vector2(-largura / 2.0 + 10, -68), nome_fada + ":",
			HORIZONTAL_ALIGNMENT_LEFT, largura - 20, 11, Color(0.45, 0.32, 0.16, 1))
		draw_string(fonte, Vector2(-largura / 2.0 + 10, -52), _fala_texto,
			HORIZONTAL_ALIGNMENT_LEFT, largura - 20, 12, Color(0.2, 0.16, 0.1, 1))
