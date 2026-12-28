extends CharacterBody2D
class_name Player
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")
const MaquinaEstados = preload("res://scripts/systems/maquina_estados.gd")

@export var speed: float = 300.0

# Vida (inimigos tiram; morte renasce na base sem perder o save)
var vida_maxima: int = 100
var vida: int = 100

# Espirito da Floresta: a chama interna respira Essencia (dados em espirito.tres)
var folego: float = 100.0
var _espirito = null
var _timer_sem_folego: float = 0.0

var _alvo_ataque = null
var _cooldown_ataque: float = 0.0

var _movement_system: Node
var _inventario
var _ferramenta_sys: Node
var _alvo_coleta = null
var _esta_coletando: bool = false
var _tempo_coleta: float = 0.0
var _tempo_coleta_total: float = 0.0
var maquina = MaquinaEstados.new("parado")
var _timer_caido: float = 0.0
var _tempo_interagir: float = 0.0
var _interagir_segurado_disparou: bool = false

## Progresso da coleta em andamento, para a barrinha sobre o recurso.
func progresso_coleta() -> Dictionary:
	if not _esta_coletando or not is_instance_valid(_alvo_coleta) or _tempo_coleta_total <= 0.0:
		return {}
	return {"item": str(_alvo_coleta.get("resource_id")), "fracao": clampf(_tempo_coleta / _tempo_coleta_total, 0.0, 1.0), "alvo": _alvo_coleta}

func estado_atual() -> String:
	return maquina.atual

func definir_estado(novo_estado: String) -> bool:
	return maquina.definir(novo_estado)

func _ready() -> void:
	_movement_system = get_node_or_null("/root/Main/MovementSystem")
	if _movement_system:
		if not _movement_system.chegou.is_connected(_on_chegou):
			_movement_system.chegou.connect(_on_chegou)
		if not _movement_system.travado.is_connected(_on_travado):
			_movement_system.travado.connect(_on_travado)

	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	_espirito = load("res://scripts/data/espirito.tres")
	if _espirito:
		folego = folego_maximo()

func _hab(id_hab: String) -> bool:
	var hab = get_node_or_null("/root/Main/HabilidadesSystem")
	return hab != null and hab.tem(id_hab)

func _colecao(chave: String) -> bool:
	return _inventario != null and _inventario.consultar(chave) > 0

func folego_maximo() -> float:
	var base = _espirito.folego_maximo if _espirito else 100.0
	var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
	var bonus_equip = equipamentos.bonus_folego_total() if equipamentos else 0.0
	var bonus_colecao = 0.0
	if _colecao("emblema_ponte_raizes"):
		bonus_colecao += 10.0
	if _colecao("emblema_fogueira_acesa"):
		bonus_colecao += 15.0
	if _colecao("reliquia_gelo_eterno_puro"):
		bonus_colecao += 30.0
	if _colecao("reliquia_essencia_primordial"):
		bonus_colecao += 30.0
	if _colecao("emblema_amanhecer"):
		bonus_colecao += 20.0
	if _colecao("reliquia_orvalho_primordial"):
		bonus_colecao += 40.0
	return base + (50.0 if _hab("vento1") else 0.0) + (40.0 if _hab("vento5") else 0.0) + (30.0 if _hab("vento7") else 0.0) + bonus_equip + bonus_colecao

func get_speed() -> float:
	var resultado = speed * (1.25 if _hab("vento2a") else 1.0) * (1.15 if _hab("vento4") else 1.0) * (1.10 if _hab("vento7") else 1.0)
	if _colecao("emblema_amigo_bichinhos"):
		resultado *= 1.05
	if _colecao("reliquia_biblioteca_viva"):
		resultado *= 1.10
	if _colecao("emblema_quatro_estacoes"):
		resultado *= 1.08
	var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
	if equipamentos and equipamentos.equipado_id("botas") == "botas_fibra":
		resultado *= 1.2  # Botas de Fibra
	if _espirito and folego <= 0.0:
		return resultado * _espirito.multiplicador_lento
	return resultado

func receber_dano(qtd: int, _atacante = null) -> void:
	var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
	var defesa = equipamentos.defesa_total() if equipamentos else 0
	if _colecao("emblema_primeiro_guardiao"):
		defesa += 1
	if _colecao("reliquia_coracao_madeira_antiga"):
		defesa += 2
	if _colecao("reliquia_obsidiana_viva"):
		defesa += 3
	if _colecao("reliquia_lingote_coracao"):
		defesa += 4
	if _hab("chama6"):
		defesa += 2
	vida -= maxi(1, qtd - defesa)
	if vida <= 0:
		definir_estado("caido")
		# A chama apaga e reacende na base: renasce sem perder o save.
		vida = vida_maxima
		if _espirito:
			folego = folego_maximo()
		_cancelar_coleta_atual()
		_alvo_ataque = null
		if _movement_system:
			_movement_system.parar(self)
		global_position = Vector2(1920, 1920)
		var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
		if construcao:
			construcao.emit_signal("aviso_exibido", "Sua chama apagou... voce renasceu na base.")

func _perto_da_base() -> bool:
	if not _espirito:
		return true
	var raio = _espirito.raio_base * (2.0 if _hab("raiz3") else 1.0)
	if global_position.distance_to(Vector2(1920, 1920)) <= raio:
		return true
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		for c in main.get_children():
			if (c.get("building_id") != null) and not c.is_queued_for_deletion():
				var raio_c = raio
				if construcao and construcao.building_definitions.has(c.building_id):
					var def_c = construcao.building_definitions[c.building_id]
					if def_c.raio_folego > 0.0:
						raio_c = def_c.raio_folego
					elif c.building_id != "deposito":
						continue
				elif c.building_id != "deposito":
					continue
				if global_position.distance_to(c.global_position) <= raio_c:
					return true
	return false

func _atualizar_folego(delta: float) -> void:
	if not _espirito:
		return
	if _perto_da_base():
		folego = minf(folego + _espirito.recarga_base_por_segundo * delta, folego_maximo())
	else:
		var dreno = _espirito.dreno_por_segundo
		# Quanto mais longe (ilha mais avancada), mais o Folego aperta.
		dreno *= 1.0 + 0.25 * float(maxi(IlhaSystemScript.lado(global_position), 0))
		if _hab("vento3"):
			dreno *= 0.5
		if _hab("vento6"):
			dreno *= 0.75
		var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
		if equipamentos and equipamentos.equipado_id("acessorio") == "amuleto_essencia":
			dreno *= 0.75
		var clima = get_node_or_null("/root/Main/ClimaSystem")
		if clima:
			dreno *= clima.mult_folego()  # estacao: inverno aperta, verao rende
			if clima.chovendo:
				dreno *= 1.8  # a chuva apaga a chama mais rapido
		if equipamentos and equipamentos.equipado_id("acessorio") == "tocha_mao":
			dreno *= 0.8  # Tocha de Mao ilumina e protege a chama
		var tec = get_node_or_null("/root/Main/TecnologiaSystem")
		if tec and tec.pesquisada("cartografia"):
			dreno *= 0.8
		var eventos = get_node_or_null("/root/Main/EventosSystem")
		if eventos and eventos.ativo("eclipse"):
			dreno *= 1.6  # eclipse: a chama respira com dificuldade
		folego = maxf(folego - dreno * delta, 0.0)
		# Respira Essencia do inventario quando o folego aperta.
		if folego < _espirito.limiar_consumo and _inventario and _inventario.consultar("essencia") > 0:
			_inventario.remover("essencia", 1)
			folego = minf(folego + _espirito.essencia_folego, folego_maximo())
	if folego <= 0.0:
		_timer_sem_folego += delta
		modulate = Color(1, 0.55, 0.55, 0.75 + 0.25 * sin(Time.get_ticks_msec() / 150.0))
		if _timer_sem_folego >= _espirito.dano_sem_folego_intervalo:
			_timer_sem_folego = 0.0
			receber_dano(1)
	else:
		_timer_sem_folego = 0.0
		modulate = Color.WHITE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		handle_click(get_global_mouse_position())

func handle_click(mouse_pos: Vector2) -> void:
	var dialogo = get_node_or_null("/root/Main/DialogoSystem")
	if dialogo and dialogo.aberto():
		dialogo.avancar()
		return
	if true:
		# Clique num Guardiao: abre ordens rapidas.
		var guardiao_perto = null
		var menor_dist_guardiao := 64.0
		for guardiao in get_tree().get_nodes_in_group("workers"):
			if is_instance_valid(guardiao):
				var d_trab = mouse_pos.distance_to(guardiao.global_position)
				if d_trab < menor_dist_guardiao:
					menor_dist_guardiao = d_trab
					guardiao_perto = guardiao
		if guardiao_perto:
			var hud = get_node_or_null("/root/Main/HUD")
			if hud and hud.has_method("mostrar_ordens"):
				hud.mostrar_ordens(guardiao_perto)
			return

		# Clique em inimigo: ataca com a Espada (ou avisa que falta ela).
		var inimigo_perto = null
		var menor_dist_inimigo := 80.0
		for inimigo in get_tree().get_nodes_in_group("inimigos"):
			if is_instance_valid(inimigo):
				var d_inimigo = mouse_pos.distance_to(inimigo.global_position)
				if d_inimigo < menor_dist_inimigo:
					menor_dist_inimigo = d_inimigo
					inimigo_perto = inimigo
		if inimigo_perto:
			atacar_inimigo(inimigo_perto)
			return

		# Clique num NPC: conversa (missao aceita/entregue pela fala).
		var npc_perto = null
		var menor_dist_npc := 80.0
		for npc in get_tree().get_nodes_in_group("npcs"):
			if is_instance_valid(npc):
				var d_npc = mouse_pos.distance_to(npc.global_position)
				if d_npc < menor_dist_npc:
					menor_dist_npc = d_npc
					npc_perto = npc
		if npc_perto:
			if global_position.distance_to(npc_perto.global_position) <= 200.0:
				if dialogo:
					dialogo.iniciar(npc_perto.npc_id)
			elif _movement_system:
				_movement_system.ir_para(self, npc_perto.global_position + Vector2(-56, 0))
			return
		# Clique na agua perto da margem: pescar.
		if IlhaSystemScript.lado(mouse_pos) == -1 and global_position.distance_to(mouse_pos) <= 220.0:
			_pescar()
			return

		var click_marker = get_tree().get_root().find_child("ClickMarker", true, false)
		if click_marker and click_marker.has_method("add_marker"):
			click_marker.add_marker(mouse_pos)

		var space_state = get_world_2d().direct_space_state
		var query = PhysicsPointQueryParameters2D.new()
		query.position = mouse_pos
		query.collide_with_bodies = true
		query.collide_with_areas = true
		var results = space_state.intersect_point(query)

		for result in results:
			var collider = result.collider
			if (collider.get("resource_id") != null):
				ir_para_recurso(collider)
				return
			if (collider.get("building_id") != null) and collider.building_id == "fazenda" and collider.has_method("esta_pronta") and collider.esta_pronta():
				ir_para_fazenda(collider)
				return

		var mais_perto: Node2D = null
		var menor_dist := 72.0
		for node in get_tree().get_nodes_in_group("recursos"):
			if (node.get("resource_id") != null):
				var d := mouse_pos.distance_to(node.global_position)
				if d < menor_dist:
					menor_dist = d
					mais_perto = node
		if mais_perto:
			ir_para_recurso(mais_perto)
			return

		# Procura tambem por fazenda pronta mais proxima
		var main = get_tree().get_root().find_child("Main", true, false)
		if main:
			var fazenda_perto = null
			var menor_dist_f := 72.0
			for child in main.get_children():
				if (child.get("building_id") != null) and child.building_id == "fazenda" and child.has_method("esta_pronta") and child.esta_pronta():
					var d := mouse_pos.distance_to(child.global_position)
					if d < menor_dist_f:
						menor_dist_f = d
						fazenda_perto = child
			if fazenda_perto:
				ir_para_fazenda(fazenda_perto)
				return

		_cancelar_coleta_atual()
		if _movement_system:
			_movement_system.ir_para(self, mouse_pos)

func atacar_inimigo(inimigo) -> void:
	if not is_instance_valid(inimigo):
		return
	if not _ferramenta_sys:
		_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
	var tem_arma = equipamentos and equipamentos.equipado("arma") != null
	if not tem_arma and (not _ferramenta_sys or not _ferramenta_sys.tem("espada")):
		var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
		if construcao:
			construcao.emit_signal("aviso_exibido", "Voce precisa de uma arma para lutar com as sombras! (Espada de Espinho, Arco ou Cajado)")
		return
	_cancelar_coleta_atual()
	_alvo_ataque = inimigo
	_tentar_golpe()

func _tentar_golpe() -> void:
	if not is_instance_valid(_alvo_ataque) or _cooldown_ataque > 0.0:
		return
	var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
	var arma = equipamentos.equipado("arma") if equipamentos else null
	var def = _ferramenta_sys.definicoes.get("espada") if _ferramenta_sys else null
	var alcance = arma.alcance if arma else (def.alcance if def else 110.0)
	if global_position.distance_to(_alvo_ataque.global_position) <= alcance:
		_cooldown_ataque = 0.5
		var dano_golpe = arma.dano if arma else (def.dano if def else 15)
		if arma and arma.id == "arco" and _inventario and _inventario.consultar("flechas_buff") > 0:
			_inventario.remover("flechas_buff", 1)
			dano_golpe += 8  # Flechas de Cristal
		var tec = get_node_or_null("/root/Main/TecnologiaSystem")
		if tec and tec.pesquisada("defesa"):
			dano_golpe += 15
		if _hab("chama1"):
			dano_golpe += 10
		if _hab("chama4"):
			dano_golpe += 8
		var alvo_golpe = _alvo_ataque
		definir_estado("atacando")
		if _colecao("emblema_chama_valente"):
			dano_golpe += 3
		if _colecao("reliquia_cristal_anciao"):
			dano_golpe += 8
		if _colecao("reliquia_essencia_primordial"):
			dano_golpe += 12
		if _colecao("emblema_coruja"):
			dano_golpe += 5
		if _colecao("reliquia_orvalho_primordial"):
			dano_golpe += 8
		alvo_golpe.receber_dano(dano_golpe, self)
		if (arma and arma.id == "cajado") or (_hab("chama2b") and is_instance_valid(alvo_golpe)):
			for outro in get_tree().get_nodes_in_group("inimigos"):
				if outro != alvo_golpe and is_instance_valid(outro) and outro.global_position.distance_to(alvo_golpe.global_position) <= 100.0:
					outro.receber_dano(dano_golpe / 2)
		if not is_instance_valid(_alvo_ataque) or _alvo_ataque.is_queued_for_deletion():
			_alvo_ataque = null
	elif _movement_system:
		_movement_system.ir_para(self, _alvo_ataque.global_position)

var _pescando: bool = false
var _timer_pesca: float = 0.0

func _pescar() -> void:
	if _pescando:
		return
	_pescando = true
	_timer_pesca = 0.0
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	if construcao:
		construcao.emit_signal("aviso_exibido", "Pescando...")

func _on_chegou(alvo: Node2D) -> void:
	if alvo != self:
		return

	if _alvo_coleta != null and is_instance_valid(_alvo_coleta):
		if _movement_system:
			_movement_system.parar(self)

		if (_alvo_coleta.get("building_id") != null) and _alvo_coleta.building_id == "fazenda":
			# Colheita instantanea da fazenda
			var comida_qtd = _alvo_coleta.colher()
			if comida_qtd > 0 and _inventario:
				_inventario.dropar_no_chao("comida", comida_qtd, _alvo_coleta.global_position + Vector2(0, 52), null, "espirito")
				if _espirito:
					folego = minf(folego + _espirito.bonus_por_coleta * 2.0, folego_maximo())
			_alvo_coleta = null
			_esta_coletando = false
			_tempo_coleta = 0.0
		else:
			_iniciar_coleta(_alvo_coleta)

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		_cancelar_coleta_atual()

func ir_para_recurso(recurso) -> void:
	if not is_instance_valid(recurso):
		return

	_cancelar_coleta_atual()
	_alvo_coleta = recurso
	if _movement_system:
		var dir = (global_position - recurso.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		_movement_system.ir_para(self, recurso.global_position + dir * 44.0)

func ir_para_fazenda(fazenda) -> void:
	if not is_instance_valid(fazenda):
		return

	_cancelar_coleta_atual()
	_alvo_coleta = fazenda
	if _movement_system:
		var dir = (global_position - fazenda.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		_movement_system.ir_para(self, fazenda.global_position + dir * 84.0) # fazenda 3x2: 44px e dentro da colisao

func _iniciar_coleta(recurso) -> void:
	if _esta_coletando:
		return

	if not is_instance_valid(recurso):
		_alvo_coleta = null
		return

	_esta_coletando = true
	_tempo_coleta = 0.0
	var visual_recurso = recurso.get_node_or_null("ResourceVisual")
	if visual_recurso and visual_recurso.has_method("balancar"):
		visual_recurso.balancar()

	if recurso.definition != null:
		_tempo_coleta_total = recurso.definition.tempo_coleta
	else:
		_tempo_coleta_total = 1.0
	var clima_coleta = get_node_or_null("/root/Main/ClimaSystem")
	if clima_coleta:
		_tempo_coleta_total /= clima_coleta.mult_coleta()  # estacao mexe na coleta

	# Aplica bonus da ferramenta (coleta mais rapida) - sempre, independente de ter definicao
	if not _ferramenta_sys:
		_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	if _ferramenta_sys and _ferramenta_sys.has_method("bonus_multiplicador"):
		_tempo_coleta_total *= _ferramenta_sys.bonus_multiplicador(recurso.resource_id)
	if _hab("raiz4"):
		_tempo_coleta_total *= 0.75

func _cancelar_coleta_atual() -> void:
	if _esta_coletando or _alvo_coleta != null:
		_esta_coletando = false
		_tempo_coleta = 0.0
		_alvo_coleta = null

func _acao_controle(delta: float = 0.0) -> void:
	var dialogo = get_node_or_null("/root/Main/DialogoSystem")
	if dialogo and dialogo.aberto():
		if Input.is_action_just_pressed("interagir") or Input.is_action_just_pressed("coletar_atacar"):
			dialogo.avancar()
		elif Input.is_action_just_pressed("cancelar"):
			dialogo.fechar()
		return
	# Controle: X coleta/ataca o alvo mais perto, A interage, LB troca arma.
	if Input.is_action_just_pressed("coletar_atacar"):
		var melhor_pos = global_position + Vector2(90, 0)
		var menor = 240.0
		for inimigo in get_tree().get_nodes_in_group("inimigos"):
			if is_instance_valid(inimigo) and global_position.distance_to(inimigo.global_position) < menor:
				menor = global_position.distance_to(inimigo.global_position)
				melhor_pos = inimigo.global_position
		for recurso in get_tree().get_nodes_in_group("recursos"):
			if (recurso.get("resource_id") != null) and recurso.quantidade_restante > 0 and global_position.distance_to(recurso.global_position) < menor:
				menor = global_position.distance_to(recurso.global_position)
				melhor_pos = recurso.global_position
		handle_click(melhor_pos)
	# E/A: toque rapido faz a acao contextual do alvo perto;
	# segurar faz a secundaria (mover construcao), como no balaozinho.
	var hud = get_node_or_null("/root/Main/HUD")
	if Input.is_action_just_pressed("interagir"):
		_tempo_interagir = 0.0
		_interagir_segurado_disparou = false
	if Input.is_action_pressed("interagir") and not _interagir_segurado_disparou:
		_tempo_interagir += delta
		if _tempo_interagir >= 0.55:
			_interagir_segurado_disparou = true
			if hud and hud.has_method("executar_contextual"):
				hud.executar_contextual(true)
	if Input.is_action_just_released("interagir") and not _interagir_segurado_disparou:
		var fez = false
		if hud and hud.has_method("executar_contextual"):
			fez = hud.executar_contextual(false)
		if not fez:
			var encomendas = get_node_or_null("/root/Main/EncomendasSystem")
			if encomendas:
				encomendas.interagir()
	if Input.is_action_just_pressed("auto_coleta"):
		if _inventario:
			var ligada = _inventario.alternar_auto_coleta()
			var hud2 = get_node_or_null("/root/Main/HUD")
			if hud2 and hud2.has_method("_on_aviso_exibido"):
				hud2._on_aviso_exibido("AUTO COLETA DE ITENS " + ("LIGADO" if ligada else "DESLIGADO"))
	if Input.is_action_just_pressed("trocar_equipamento"):
		var equipamentos = get_node_or_null("/root/Main/EquipamentosSystem")
		if equipamentos:
			var armas = ["espada", "arco", "cajado"].filter(func(id_arma): return equipamentos.tem(id_arma))
			if not armas.is_empty():
				var atual = armas.find(equipamentos.equipado_id("arma"))
				equipamentos.equipar(armas[(atual + 1) % armas.size()])

func _physics_process(delta: float) -> void:
	maquina.avancar(delta)
	_acao_controle(delta)
	_atualizar_estado()
	_atualizar_folego(delta)
	if _pescando:
		_timer_pesca += delta
		if _timer_pesca >= (0.5 if _hab("vento2b") else 3.0):
			_pescando = false
			var qtd_pesca = 1
			var tec_pesca = get_node_or_null("/root/Main/TecnologiaSystem")
			if tec_pesca and tec_pesca.pesquisada("pesca_avancada"):
				qtd_pesca = 2
			if _inventario:
				_inventario.pegar_ou_chao("comida", qtd_pesca, global_position, "pesca")
			if _espirito:
				folego = minf(folego + _espirito.bonus_por_coleta, folego_maximo())
			var construcao_pesca = get_node_or_null("/root/Main/ConstrucaoSystem")
			if construcao_pesca:
				construcao_pesca.emit_signal("aviso_exibido", "Pescou " + str(qtd_pesca) + " Comida! (Comida vira Essencia na Fogueira)")
	_cooldown_ataque = maxf(_cooldown_ataque - delta, 0.0)
	if is_instance_valid(_alvo_ataque):
		_tentar_golpe()
	elif _alvo_ataque != null:
		_alvo_ataque = null
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length() > 0.1:
		_cancelar_coleta_atual()
		if _movement_system:
			_movement_system.parar(self)
		# Fluidez: acelera suave, sem tranco nem deslize.
		velocity = velocity.move_toward(input_dir * get_speed(), 3400.0 * delta)
		move_and_slide()
	elif not (_movement_system and self in _movement_system._moving_nodes) and velocity.length() > 1.0:
		velocity = velocity.move_toward(Vector2.ZERO, 2800.0 * delta)
		move_and_slide()
	elif not (_movement_system and self in _movement_system._moving_nodes):
		if _esta_coletando and is_instance_valid(_alvo_coleta):
			_tempo_coleta += delta
			if _tempo_coleta >= _tempo_coleta_total:
				_finalizar_coleta()
		elif _esta_coletando and not is_instance_valid(_alvo_coleta):
			_cancelar_coleta_atual()

func _finalizar_coleta() -> void:
	if not is_instance_valid(_alvo_coleta):
		_cancelar_coleta_atual()
		return

	# Coletar SEMPRE derruba o item no chao (mesmo com a mochila
	# cheia: o drop fica esperando). Nada entra direto na HUD.
	var recurso_coletado = _alvo_coleta
	var colhido = recurso_coletado.coletar(1)
	if colhido > 0 and _inventario:
		var dir_drop = (global_position - recurso_coletado.global_position).normalized()
		if dir_drop == Vector2.ZERO:
			dir_drop = Vector2.DOWN
		_inventario.dropar_no_chao(str(recurso_coletado.resource_id), colhido,
			recurso_coletado.global_position + dir_drop * 30.0 + Vector2(0, 14), null, "espirito")
		if _espirito:
			folego = minf(folego + _espirito.bonus_por_coleta, folego_maximo())

	if not is_instance_valid(recurso_coletado) or recurso_coletado.quantidade_restante <= 0:
		_alvo_coleta = null
		_esta_coletando = false
		_tempo_coleta = 0.0
		# Coleta fluindo: segurando o clique, emenda no proximo recurso
		# perto sem parar o personagem nem pedir outro clique.
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var proximo = null
			var menor = 260.0
			for node in get_tree().get_nodes_in_group("recursos"):
				if node.get("resource_id") != null and node.quantidade_restante > 0:
					var d = global_position.distance_to(node.global_position)
					if d < menor:
						menor = d
						proximo = node
			if proximo:
				ir_para_recurso(proximo)
	else:
		# Ciclo continuo: mal soltou o drop, ja comeca o proximo.
		_tempo_coleta = 0.0
		_esta_coletando = false
		_iniciar_coleta(_alvo_coleta)


func _atualizar_estado() -> void:
	var dialogo = get_node_or_null("/root/Main/DialogoSystem")
	if dialogo and dialogo.aberto():
		definir_estado("esperando")
		return
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	if construcao and construcao.modo_construcao_ativo != "":
		definir_estado("construindo")
		return
	if _esta_coletando:
		definir_estado("coletando")
		return
	if is_instance_valid(_alvo_ataque):
		definir_estado("atacando" if global_position.distance_to(_alvo_ataque.global_position) <= 140.0 else "perseguindo")
		return
	if _pescando:
		definir_estado("esperando")
		return
	if velocity.length() > 8.0:
		var sombra_perto = false
		for inimigo in get_tree().get_nodes_in_group("inimigos"):
			if is_instance_valid(inimigo) and global_position.distance_to(inimigo.global_position) < 190.0:
				sombra_perto = true
		if sombra_perto and (vida <= vida_maxima / 3 or folego <= 5.0):
			definir_estado("fugindo")
		else:
			definir_estado("movendo")
	else:
		definir_estado("parado")
