extends CharacterBody2D

## Criatura da floresta: bichinho vivo (nao e robo disfarcado).
## Vaga pela Clareira, coleta recurso pertinho e deposita, sente
## fome (barrinha visivel), come Comida do Comedouro e depois
## produz Adubo da Floresta, que acelera a Horta. Com medo de
## sombra, foge; se cair, descansa e levanta perto do Comedouro.

const MaquinaEstados = preload("res://scripts/systems/maquina_estados.gd")
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

var nome_criatura: String = "Esquilo da Clareira"
var especie: String = "esquilo"
var vida_maxima: int = 30
var vida: int = 30
var fome: float = 80.0
var maquina = MaquinaEstados.new("vagando")
var carregando_id: String = ""
var carregando_qtd: int = 0

var _movement_system: Node
var _inventario = null
var _alvo = null
var _timer_decisao: float = 0.0
var _timer_comer: float = 0.0
var _timer_caido: float = 0.0
var _tempo: float = 0.0
var _drop_reservado = null
var _timer_pegar_drop: float = 0.0
var _casa: Vector2 = Vector2(1920, 2020)

func estado_atual() -> String:
	return maquina.atual

func definir_estado(novo_estado: String) -> bool:
	return maquina.definir(novo_estado)

func get_speed() -> float:
	return 150.0 if fome > 15.0 else 95.0

func _ready() -> void:
	add_to_group("criaturas")
	if not get_node_or_null("CollisionShape2D"):
		var col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect = RectangleShape2D.new()
		rect.size = Vector2(24, 24)
		col.shape = rect
		add_child(col)
	_movement_system = get_node_or_null("/root/Main/MovementSystem")
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_casa = global_position
	if _movement_system:
		if not _movement_system.is_connected("chegou", _on_chegou):
			_movement_system.chegou.connect(_on_chegou)
		if not _movement_system.is_connected("travado", _on_travado):
			_movement_system.travado.connect(_on_travado)

func receber_dano(qtd: int, _atacante = null) -> void:
	if maquina.atual == "caido":
		return
	vida -= qtd
	if vida <= 0:
		vida = 1
		_timer_caido = 4.0
		carregando_id = ""
		carregando_qtd = 0
		definir_estado("caido")
		if _movement_system:
			_movement_system.parar(self)
	else:
		definir_estado("fugindo")
		_timer_decisao = 0.0

func _comedouro():
	var main = get_parent()
	if not main:
		return null
	var melhor = null
	var menor = INF
	for c in main.get_children():
		if c.get("building_id") == "comedouro" and not c.is_queued_for_deletion():
			var d = global_position.distance_to(c.global_position)
			if d < menor:
				menor = d
				melhor = c
	return melhor

func _horta():
	var main = get_parent()
	if not main:
		return null
	for c in main.get_children():
		if c.get("building_id") == "fazenda" and not c.is_queued_for_deletion():
			if c.has_method("esta_pronta") and not c.esta_pronta():
				return c
	return null

func _physics_process(delta: float) -> void:
	_tempo += delta
	maquina.avancar(delta)
	var main = get_parent()
	var tec = main.get_node_or_null("TecnologiaSystem") if main else null
	var ritmo_fome = 0.55 if tec and tec.pesquisada("trato_criaturas") else 1.1
	if maquina.atual not in ["caido", "comendo"]:
		fome = maxf(fome - ritmo_fome * delta, 0.0)
	if not _movement_system:
		_movement_system = get_node_or_null("/root/Main/MovementSystem")
	if not _inventario:
		_inventario = get_node_or_null("/root/Main/InventarioSystem")
	match maquina.atual:
		"coletando":
			_timer_pegar_drop -= delta
			if _timer_pegar_drop <= 0.0:
				if is_instance_valid(_drop_reservado):
					carregando_id = str(_drop_reservado.item_id)
					carregando_qtd = int(_drop_reservado.quantidade)
					_drop_reservado.queue_free()
				_drop_reservado = null
				definir_estado("entregando")
				_timer_decisao = 0.2
		"caido":
			_timer_caido -= delta
			if _timer_caido <= 0.0:
				vida = vida_maxima
				fome = maxf(fome, 40.0)
				var comedouro = _comedouro()
				global_position = (comedouro.global_position + Vector2(70, 50)) if comedouro else _casa
				definir_estado("descansando")
				_timer_decisao = 1.0
		"comendo":
			_timer_comer -= delta
			if _timer_comer <= 0.0:
				_terminar_de_comer()
		"fugindo":
			var sombra = _sombra_perto(260.0)
			if sombra:
				var fuga = global_position + (global_position - sombra.global_position).normalized() * 220.0
				fuga.x = clampf(fuga.x, 80.0, 1200.0)
				fuga.y = clampf(fuga.y, 90.0, 640.0)
				if _movement_system:
					_movement_system.ir_para(self, fuga)
			else:
				definir_estado("vagando")
				_timer_decisao = 0.5
		_:
			_timer_decisao -= delta
			if _timer_decisao <= 0.0:
				_timer_decisao = 1.2
				_decidir()
	_redesenhar_se_visivel(delta)

var _timer_redesenho: float = 0.0

func _redesenhar_se_visivel(delta: float, intervalo: float = 0.083) -> void:
	_timer_redesenho -= delta
	if _timer_redesenho > 0.0:
		return
	_timer_redesenho = intervalo
	if get_viewport_rect().grow(160.0).has_point(get_canvas_transform() * global_position):
		queue_redraw()

func _sombra_perto(raio: float):
	var melhor = null
	var menor = raio
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if is_instance_valid(inimigo):
			var d = global_position.distance_to(inimigo.global_position)
			if d < menor:
				menor = d
				melhor = inimigo
	return melhor

func _decidir() -> void:
	if _sombra_perto(170.0):
		definir_estado("fugindo")
		return
	if carregando_id == "adubo":
		var horta = _horta()
		_alvo = horta
		definir_estado("entregando")
		if _movement_system:
			var destino_adubo = (horta.global_position + Vector2(0, 84)) if horta else _casa
			_movement_system.ir_para(self, destino_adubo)
		return
	if carregando_id != "":
		_alvo = null
		definir_estado("entregando")
		if _movement_system:
			_movement_system.ir_para(self, _posicao_entrega())
		return
	if fome < 45.0:
		var comedouro = _comedouro()
		if comedouro and int(comedouro.estoque_comida) > 0:
			_alvo = comedouro
			definir_estado("movendo")
			if _movement_system:
				_movement_system.ir_para(self, comedouro.global_position + Vector2(0, 64))
			return
		definir_estado("esperando")
		return
	var recurso = _recurso_perto()
	if recurso:
		_alvo = recurso
		definir_estado("movendo")
		if _movement_system:
			var dir = (global_position - recurso.global_position).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.DOWN
			_movement_system.ir_para(self, recurso.global_position + dir * 40.0)
		return
	definir_estado("vagando")
	if _movement_system:
		var passeio = _casa + Vector2(randf_range(-260, 260), randf_range(-150, 150))
		passeio.x = clampf(passeio.x, 90.0, 1190.0)
		passeio.y = clampf(passeio.y, 100.0, 630.0)
		_movement_system.ir_para(self, passeio)

func _recurso_perto():
	var melhor = null
	var menor = 520.0
	for node in get_tree().get_nodes_in_group("recursos"):
		if node.get("resource_id") == null or node.quantidade_restante <= 0:
			continue
		if IlhaSystemScript.lado(node.global_position) != 0:
			continue
		var ocupado = false
		for outra in get_tree().get_nodes_in_group("criaturas"):
			if outra != self and outra._alvo == node:
				ocupado = true
		if ocupado:
			continue
		var d = global_position.distance_to(node.global_position)
		if d < menor:
			menor = d
			melhor = node
	return melhor

func _posicao_entrega() -> Vector2:
	var main = get_parent()
	if main:
		for id_procurado in ["deposito", "celeiro", "bau_grande", "casa", "fogueira"]:
			for c in main.get_children():
				if c.get("building_id") == id_procurado and not c.is_queued_for_deletion():
					return c.global_position + Vector2(0, 76)
	return _casa

func _on_chegou(alvo: Node2D) -> void:
	if alvo != self:
		return
	match maquina.atual:
		"movendo":
			if is_instance_valid(_alvo) and _alvo.get("building_id") == "comedouro":
				_comecar_a_comer(_alvo)
			elif is_instance_valid(_alvo) and _alvo.get("resource_id") != null:
				definir_estado("coletando")
				var colhido = _alvo.coletar(1)
				if colhido > 0 and _inventario:
					# Cai no chao reservado pra ela, ela pega e entrega.
					_drop_reservado = _inventario.dropar_no_chao(str(_alvo.resource_id), colhido, _alvo.global_position + Vector2(0, 24), self, "criatura")
					_timer_pegar_drop = 0.55
				else:
					definir_estado("parado")
					_timer_decisao = 0.5
				_alvo = null
			else:
				definir_estado("parado")
				_timer_decisao = 0.5
		"entregando":
			_entregar()
		"vagando", "fugindo":
			definir_estado("parado")
			_timer_decisao = 0.6

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		_alvo = null
		definir_estado("esperando")
		_timer_decisao = 1.0

func _comecar_a_comer(comedouro) -> void:
	if int(comedouro.estoque_comida) <= 0:
		definir_estado("esperando")
		_timer_decisao = 1.5
		return
	comedouro.estoque_comida = int(comedouro.estoque_comida) - 1
	definir_estado("comendo")
	_timer_comer = 1.6

func _terminar_de_comer() -> void:
	fome = 100.0
	vida = mini(vida + 8, vida_maxima)
	if _inventario:
		_inventario.adicionar("criaturas_alimentadas", 1)
	var main = get_parent()
	var tec = main.get_node_or_null("TecnologiaSystem") if main else null
	var qtd_adubo = 2 if tec and tec.pesquisada("trato_criaturas") else 1
	_alvo = null
	if _inventario:
		_drop_reservado = _inventario.dropar_no_chao("adubo", qtd_adubo, global_position + Vector2(0, 24), self, "criatura")
		_timer_pegar_drop = 0.55
		definir_estado("coletando")
	else:
		carregando_id = "adubo"
		carregando_qtd = qtd_adubo
		definir_estado("entregando")
		_timer_decisao = 0.2

func _entregar() -> void:
	if carregando_id == "adubo":
		var horta = _horta()
		if horta and global_position.distance_to(horta.global_position) < 190.0 and horta.has_method("aplicar_adubo"):
			for i in carregando_qtd:
				horta.aplicar_adubo()
		elif _inventario:
			_inventario.entregar_guardiao("adubo", carregando_qtd)
	elif carregando_id != "" and _inventario:
		var entregou = _inventario.entregar_guardiao(carregando_id, carregando_qtd)
		if entregou <= 0:
			_inventario.dropar_no_chao(carregando_id, carregando_qtd, global_position)
	carregando_id = ""
	carregando_qtd = 0
	_alvo = null
	definir_estado("parado")
	_timer_decisao = 0.6

func salvar_estado() -> Dictionary:
	return {"especie": especie, "nome": nome_criatura,
		"x": global_position.x, "y": global_position.y,
		"fome": fome, "vida": vida}

func _draw() -> void:
	var bob = sin(_tempo * 7.0) * 2.0
	var caido = maquina.atual == "caido"
	draw_circle(Vector2(0, 14), 13, Color(0, 0, 0, 0.25))
	if especie == "tatu":
		draw_circle(Vector2(0, 2 + bob), 15, Color(0.45, 0.5, 0.3, 1))
		draw_arc(Vector2(0, 2 + bob), 11, PI, TAU, 14, Color(0.35, 0.42, 0.24, 1), 3.0)
		draw_arc(Vector2(0, 2 + bob), 6, PI, TAU, 12, Color(0.35, 0.42, 0.24, 1), 3.0)
		draw_circle(Vector2(15, 6 + bob), 6, Color(0.62, 0.5, 0.36, 1))
		draw_circle(Vector2(17, 4 + bob), 1.8, Color(0.15, 0.12, 0.08, 1))
		draw_circle(Vector2(-6, -12 + bob), 4, Color(0.4, 0.75, 0.35, 1))
	else:
		draw_circle(Vector2(-14, -8 + bob), 10, Color(0.72, 0.45, 0.22, 1))
		draw_circle(Vector2(-18, -18 + bob), 8, Color(0.8, 0.52, 0.26, 1))
		draw_circle(Vector2(0, 3 + bob), 12, Color(0.78, 0.5, 0.26, 1))
		draw_circle(Vector2(3, 6 + bob), 7, Color(0.95, 0.85, 0.68, 1))
		draw_circle(Vector2(10, -8 + bob), 8, Color(0.82, 0.55, 0.3, 1))
		draw_colored_polygon(PackedVector2Array([Vector2(5, -14 + bob), Vector2(7, -24 + bob), Vector2(11, -15 + bob)]), Color(0.72, 0.45, 0.22, 1))
		draw_colored_polygon(PackedVector2Array([Vector2(12, -14 + bob), Vector2(16, -23 + bob), Vector2(17, -13 + bob)]), Color(0.72, 0.45, 0.22, 1))
		draw_circle(Vector2(13, -9 + bob), 2.0, Color(0.15, 0.1, 0.06, 1))
	if caido:
		draw_string(ThemeDB.fallback_font, Vector2(-8, -26), "z z",
			HORIZONTAL_ALIGNMENT_LEFT, 40, 14, Color(0.6, 0.7, 0.95, 1))
	if carregando_id != "":
		var cor_item = Color(0.45, 0.65, 0.3, 1) if carregando_id == "adubo" else Color(0.8, 0.62, 0.38, 1)
		draw_circle(Vector2(0, -26 + bob), 7, cor_item)
		draw_circle(Vector2(-2, -28 + bob), 2.5, cor_item.lightened(0.5))
	var largura = 36.0
	draw_rect(Rect2(-largura / 2, -40, largura, 6), Color(0.12, 0.1, 0.08, 0.85))
	var cor_fome = Color(0.95, 0.55, 0.25, 1) if fome < 45.0 else Color(0.45, 0.85, 0.4, 1)
	draw_rect(Rect2(-largura / 2, -40, largura * clampf(fome / 100.0, 0.0, 1.0), 6), cor_fome)
