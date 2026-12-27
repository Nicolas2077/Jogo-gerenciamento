extends CharacterBody2D
class_name AutonomousWorker
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

@export var speed: float = 180.0
@export var worker_color: Color = Color(0.55, 0.42, 0.28, 1.0) # Madeira do Guardiao

var _movement_system: Node
var _inventario
var _ferramenta_sys: Node
var _alvo_recurso: Node2D = null
var _alvo_base: Node2D = null
var _alvo_eh_fazenda: bool = false
var _comida_para_entregar: int = 0
var _timer_entrega: float = 0.0

enum State { IDLE, GOING_TO_RESOURCE, COLLECTING, GOING_TO_BASE, DELIVERING }
var _state: State = State.IDLE

var vida_maxima: int = 50
var vida: int = 50
# Guardiao de Madeira animado pela Essencia: bebe Essencia para
# trabalhar e desliga (sem morrer) quando ela acaba.
# Guardiao so nasce montado no Atelie dos Guardioes.
var eh_robo: bool = true  # nome interno antigo; todo worker e Guardiao
var desligado: bool = false
var _timer_essencia: float = 0.0
# Ordens rapidas: coletar, transportar, guardar, defender.
var ordem: String = "coletar"
var experiencia: Dictionary = {}
var _carregando_qtd: int = 1
var _carregando_id: String = ""
var _cooldown_defesa: float = 0.0
var _tempo_coleta: float = 0.0
var _tempo_coleta_total: float = 1.0
var _idle_timer: float = 0.0

func _ready() -> void:
	add_to_group("workers")
	# Guardiao criado em codigo (montado no Atelie ou vindo do save) nao tem os
	# filhos da cena: sem isto ele nasce invisivel e sem colisao.
	if not get_node_or_null("CharacterVisual"):
		var visual_novo = Node2D.new()
		visual_novo.name = "CharacterVisual"
		visual_novo.set_script(preload("res://scripts/visuals/character_visual.gd"))
		visual_novo.set("body_color", worker_color)
		add_child(visual_novo)
	if not get_node_or_null("CollisionShape2D"):
		var col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect = RectangleShape2D.new()
		rect.size = Vector2(32, 32)
		col.shape = rect
		add_child(col)
	_movement_system = get_node_or_null("/root/Main/MovementSystem")
	_inventario = get_node_or_null("/root/Main/InventarioSystem")

	if _movement_system:
		if not _movement_system.is_connected("chegou", _on_chegou):
			_movement_system.chegou.connect(_on_chegou)
		if not _movement_system.is_connected("travado", _on_travado):
			_movement_system.travado.connect(_on_travado)

	var visual = get_node_or_null("CharacterVisual")
	if visual and visual.has_method("set") and "body_color" in visual:
		visual.body_color = worker_color
	if not get_node_or_null("ItemCarregado"):
		var item_visual = Node2D.new()
		item_visual.name = "ItemCarregado"
		item_visual.set_script(preload("res://scripts/visuals/item_carregado_visual.gd"))
		item_visual.z_index = 10
		item_visual.visible = false
		add_child(item_visual)

func nivel_especializacao(ordem_consulta: String = "") -> int:
	var chave = ordem if ordem_consulta == "" else ordem_consulta
	return int(experiencia.get(chave, 0))

func _bonus_especializacao() -> float:
	return 1.0 + minf(0.5, float(nivel_especializacao()) * 0.02)

func definir_ordem(nova_ordem: String) -> void:
	if nova_ordem not in ["coletar", "transportar", "guardar", "defender"]:
		return
	ordem = nova_ordem
	_alvo_recurso = null
	_alvo_eh_fazenda = false
	_state = State.IDLE
	_idle_timer = 1.0
	if _movement_system:
		_movement_system.parar(self)

func get_speed() -> float:
	if desligado:
		return 0.0
	var main = get_tree().get_root().find_child("Main", true, false) if is_inside_tree() else null
	var resultado = speed * _bonus_especializacao()
	var tec = main.get_node_or_null("TecnologiaSystem") if main else null
	if tec and tec.pesquisada("coleta_eficiente"):
		resultado *= 1.4
	var hab = main.get_node_or_null("HabilidadesSystem") if main else null
	if hab and hab.tem("raiz1"):
		resultado *= 1.2
	var tec2 = main.get_node_or_null("TecnologiaSystem") if main else null
	if tec2 and tec2.pesquisada("guardioes_leves"):
		resultado *= 1.2
	return resultado

func _atualizar_energia(delta: float) -> void:
	# Guardiao bebe Essencia: sem ela desliga, com ela reabastece e volta.
	if not _inventario:
		_inventario = get_node_or_null("/root/Main/InventarioSystem")
	if desligado:
		# Reabastece sozinho quando houver Essencia e volta a trabalhar.
		if _inventario and _inventario.consultar("essencia") > 0:
			_inventario.remover("essencia", 1)
			desligado = false
			_timer_essencia = 0.0
			_state = State.IDLE
			_idle_timer = 1.0
			modulate = Color.WHITE
		return
	_timer_essencia += delta
	var def = load("res://scripts/data/robo.tres")
	var intervalo = def.intervalo_essencia
	var main = get_tree().get_root().find_child("Main", true, false)
	var hab = main.get_node_or_null("HabilidadesSystem") if main else null
	if hab and hab.tem("raiz2a"):
		intervalo *= 2.0
	if _timer_essencia >= intervalo:
		_timer_essencia = 0.0
		if _inventario and _inventario.consultar("essencia") > 0:
			_inventario.remover("essencia", 1)
		else:
			desligado = true
			_state = State.IDLE
			_alvo_recurso = null
			if _movement_system:
				_movement_system.parar(self)
			velocity = Vector2.ZERO
			modulate = Color(0.45, 0.45, 0.5, 1.0)

func receber_dano(qtd: int) -> void:
	vida -= qtd
	if vida <= 0:
		# Cai e renasce na Clareira, sem perder o save nem a ordem.
		vida = vida_maxima
		_alvo_recurso = null
		_alvo_eh_fazenda = false
		_comida_para_entregar = 0
		_state = State.IDLE
		if _movement_system:
			_movement_system.parar(self)
		global_position = Vector2(640, 400)

func item_carregado_id() -> String:
	if _carregando_id != "":
		return _carregando_id
	if _comida_para_entregar > 0:
		return "comida"
	return ""

func _atualizar_item_carregado() -> void:
	var item_visual = get_node_or_null("ItemCarregado")
	if item_visual:
		var qtd = _carregando_qtd if _carregando_id != "" else _comida_para_entregar
		if item_visual.item_id != item_carregado_id() or item_visual.quantidade != qtd:
			item_visual.definir(item_carregado_id(), qtd)

func _physics_process(delta: float) -> void:
	_atualizar_item_carregado()
	_atualizar_energia(delta)
	if desligado:
		velocity = Vector2.ZERO
		return
	if not _movement_system or not _inventario:
		_movement_system = get_node_or_null("/root/Main/MovementSystem")
		_inventario = get_node_or_null("/root/Main/InventarioSystem")
	if not _ferramenta_sys:
		_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
	if not _movement_system or not _inventario:
		return

	match _state:
		State.IDLE:
			_idle_timer += delta
			if _idle_timer >= 1.0:
				_idle_timer = 0.0
				if ordem == "guardar" or ordem == "defender":
					_executar_guarda()
				else:
					_procurar_recurso()

		State.GOING_TO_RESOURCE:
			if not is_instance_valid(_alvo_recurso):
				_state = State.IDLE

		State.COLLECTING:
			if not is_instance_valid(_alvo_recurso):
				_state = State.IDLE
				return

			_tempo_coleta += delta
			if _tempo_coleta >= _tempo_coleta_total:
				_finalizar_coleta()

		State.GOING_TO_BASE:
			pass

		State.DELIVERING:
			# Entregar no Celeiro (slots) ou na capacidade geral.
			# Celeiro cheio de tipo novo: segura o item e espera,
			# sem perder nada, tentando de novo a cada 2 segundos.
			_timer_entrega -= delta
			if _timer_entrega > 0.0:
				return
			_timer_entrega = 2.0
			var entregou = 0
			if _comida_para_entregar > 0:
				entregou = _inventario.entregar_guardiao("comida", _comida_para_entregar)
				if entregou > 0:
					_comida_para_entregar = 0
			elif _carregando_id != "":
				entregou = _inventario.entregar_guardiao(_carregando_id, _carregando_qtd)
				if entregou > 0:
					_carregando_id = ""
					_carregando_qtd = 1
			elif is_instance_valid(_alvo_recurso):
				entregou = _inventario.entregar_guardiao(_alvo_recurso.resource_id, 1)
			else:
				entregou = 1
			if entregou <= 0:
				return  # segurando a entrega ate abrir slot
			experiencia[ordem] = nivel_especializacao() + 1
			_alvo_recurso = null
			_alvo_eh_fazenda = false
			_state = State.IDLE

func _executar_guarda() -> void:
	# Guardar: fica perto do Deposito/base. Defender: perto do jogador.
	# Os dois atacam inimigo que chegar perto (dano de ferramenta simples).
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return
	var posto = Vector2(640, 420)
	if ordem == "defender":
		var player = main.get_node_or_null("Player")
		if player:
			posto = player.global_position + Vector2(56, 40)
	else:
		for c in main.get_children():
			if (c.get("building_id") != null) and c.building_id == "deposito":
				posto = c.global_position + Vector2(72, 40)
				break
	_cooldown_defesa = maxf(_cooldown_defesa - 1.0, 0.0)
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if is_instance_valid(inimigo) and global_position.distance_to(inimigo.global_position) <= 110.0:
			if _cooldown_defesa <= 0.0:
				_cooldown_defesa = 1.0
				inimigo.receber_dano(8)
				experiencia[ordem] = nivel_especializacao() + 1
			return
	if global_position.distance_to(posto) > 48.0 and _movement_system:
		_movement_system.ir_para(self, posto)

func _procurar_recurso() -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return

	var recursos = main.get_children().filter(func(c): return (c.get("resource_id") != null) and is_instance_valid(c) and c.quantidade_restante > 0 and IlhaSystemScript.alcancavel(global_position, c.global_position, main))
	var fazendas = main.get_children().filter(func(c): return (c.get("building_id") != null) and c.building_id == "fazenda" and is_instance_valid(c) and c.has_method("esta_pronta") and c.esta_pronta() and IlhaSystemScript.alcancavel(global_position, c.global_position, main))

	# Lista unificada de alvos: recursos e fazendas prontas
	var alvos = []
	for r in recursos:
		alvos.append({"node": r, "tipo": "recurso"})
	for f in fazendas:
		alvos.append({"node": f, "tipo": "fazenda"})

	if alvos.is_empty():
		return

	# Escolher o mais próximo disponível que não esteja sendo visado por outro Guardiao
	var mais_proximo = null
	var tipo_proximo = ""
	var menor_dist = INF

	var ocupados = []
	for outro in get_tree().get_nodes_in_group("workers"):
		if outro != self and outro._alvo_recurso != null:
			ocupados.append(outro._alvo_recurso)

	# Horta pronta tem prioridade sobre arvore/pedra: sem isto o
	# Guardiao sempre escolhe o recurso mais perto, os recursos
	# renascem sem parar e a Comida nunca e colhida.
	var tem_fazenda_livre = alvos.any(func(a): return a["tipo"] == "fazenda" and not (a["node"] in ocupados))
	for alvo in alvos:
		var node = alvo["node"]
		var tipo = alvo["tipo"]
		if tem_fazenda_livre and tipo != "fazenda":
			continue
		if node in ocupados and alvos.size() > 1:
			continue
		var d = global_position.distance_to(node.global_position)
		if d < menor_dist:
			menor_dist = d
			mais_proximo = node
			tipo_proximo = tipo

	if mais_proximo:
		_alvo_recurso = mais_proximo
		_alvo_eh_fazenda = (tipo_proximo == "fazenda")
		_state = State.GOING_TO_RESOURCE
		# Ir para um ponto ao lado do alvo (offset de 35px para nao ficar em cima)
		var dir = (global_position - mais_proximo.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		# Fazenda ocupa 3x2 tiles: parar a 48px do centro e dentro da colisao,
		# a chegada nunca dispara. Fazenda pede distancia maior.
		var distancia_parada = 84.0 if tipo_proximo == "fazenda" else 48.0
		var dest = mais_proximo.global_position + dir * distancia_parada
		_movement_system.ir_para(self, dest)

func _on_chegou(alvo: Node2D) -> void:
	if alvo != self:
		return

	if _state == State.GOING_TO_RESOURCE:
		if is_instance_valid(_alvo_recurso):
			if _alvo_eh_fazenda:
				# Colheita instantanea da fazenda pronta
				var comida_qtd = _alvo_recurso.colher()
				if comida_qtd > 0 and _inventario:
					_comida_para_entregar = comida_qtd
				else:
					_comida_para_entregar = 0
				_alvo_recurso = null
				_alvo_eh_fazenda = false
				_state = State.GOING_TO_BASE
				# Vai ate a base entregar a comida
				var main = get_tree().get_root().find_child("Main", true, false)
				var base_pos = Vector2(640, 360)
				if main:
					for id_procurado in ["deposito", "casa", "fogueira"]:
						var min_d = INF
						var achou = false
						for e in main.get_children():
							if (e.get("building_id") != null) and e.building_id == id_procurado:
								var d = global_position.distance_to(e.global_position)
								if d < min_d:
									min_d = d
									base_pos = e.global_position
									achou = true
						if achou:
							break
				var offset = Vector2(-56, 40) if get_instance_id() % 2 == 0 else Vector2(56, 40)
				_movement_system.ir_para(self, base_pos + offset)
			else:
				_state = State.COLLECTING
				_tempo_coleta = 0.0
				if _alvo_recurso.definition != null:
					_tempo_coleta_total = _alvo_recurso.definition.tempo_coleta
				# Aplica bonus da ferramenta (coleta mais rapida) - sempre, independente de ter definicao
				if not _ferramenta_sys:
					_ferramenta_sys = get_node_or_null("/root/Main/FerramentaSystem")
				if _ferramenta_sys and _ferramenta_sys.has_method("bonus_multiplicador"):
					_tempo_coleta_total *= _ferramenta_sys.bonus_multiplicador(_alvo_recurso.resource_id)
				_tempo_coleta_total /= _bonus_especializacao()
		else:
			_state = State.IDLE

	elif _state == State.GOING_TO_BASE:
		_state = State.DELIVERING

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		_movement_system.parar(self)
		_alvo_recurso = null
		_state = State.IDLE

func _finalizar_coleta() -> void:
	if not is_instance_valid(_alvo_recurso):
		_state = State.IDLE
		return

	var desejado = 2 if ordem == "transportar" else 1
	var colhido = _alvo_recurso.coletar(desejado)
	if colhido > 0:
		_carregando_id = _alvo_recurso.resource_id
		_carregando_qtd = colhido
		# Coletou, agora leva para o Tronco-Celeiro, Ninho ou Clareira
		_state = State.GOING_TO_BASE

		# Tronco-Celeiro e o ponto de entrega oficial; sem ele, entrega no
		# Ninho mais proximo; sem nenhum, no ponto de partida.
		var main = get_tree().get_root().find_child("Main", true, false)
		var base_pos = Vector2(640, 360) # Ponto padrão / Player start
		if main:
			for id_procurado in ["deposito", "casa", "fogueira"]:
				var min_d = INF
				var achou = false
				for e in main.get_children():
					if (e.get("building_id") != null) and e.building_id == id_procurado:
						var d = global_position.distance_to(e.global_position)
						if d < min_d:
							min_d = d
							base_pos = e.global_position
							achou = true
				if achou:
					break

		var offset = Vector2(-56, 40) if get_instance_id() % 2 == 0 else Vector2(56, 40)
		_movement_system.ir_para(self, base_pos + offset)
	else:
		_alvo_recurso = null
		_state = State.IDLE
