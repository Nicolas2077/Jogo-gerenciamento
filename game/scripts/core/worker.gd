extends CharacterBody2D
class_name AutonomousWorker
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")
const MaquinaEstados = preload("res://scripts/systems/maquina_estados.gd")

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
var _base_pos: Vector2 = Vector2(1920, 1920)
var _indo_base: bool = false

enum State { IDLE, GOING_TO_RESOURCE, COLLECTING, GOING_TO_BASE, DELIVERING, PICKING_DROP }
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
# Guardiao Lutador: lutar_seguir, lutar_proteger, lutar_cacar.
var ordem: String = "coletar"
## Papel do Guardiao (familia de bichinhos automaticos): cada um
## com funcao, cor de faixa e efeito mecanico proprio.
const PAPEIS := {
	"coletor": {"nome": "Coletor", "ordem": "coletar", "cor": Color(0.35, 0.75, 0.35),
		"descricao": "Coleta 2 por vez e 40% mais rapido; dropa e entrega."},
	"carregador": {"nome": "Carregador", "ordem": "guardar", "cor": Color(0.95, 0.7, 0.25),
		"descricao": "Mochila grande: pega drops do chao e deposita, carrega 5."},
	"transportador": {"nome": "Transportador", "ordem": "transportar", "cor": Color(0.4, 0.7, 0.95),
		"descricao": "Rapido entre Celeiros e ilhas, carrega 4 por viagem."},
	"cacador": {"nome": "Lutador Cacador", "ordem": "lutar_cacar", "cor": Color(0.85, 0.3, 0.25),
		"descricao": "Caca o inimigo da ilha com dano maior."},
	"defensor": {"nome": "Defensor", "ordem": "lutar_proteger", "cor": Color(0.55, 0.45, 0.85),
		"descricao": "Fica no posto protegendo construcoes e Guardioes; vida maior."},
	"construtor": {"nome": "Construtor", "ordem": "guardar", "cor": Color(0.8, 0.55, 0.3),
		"descricao": "Perto de producao, acelera o ciclo em 50%."},
	"cuidador": {"nome": "Cuidador", "ordem": "coletar", "cor": Color(0.95, 0.55, 0.75),
		"descricao": "Horta perto cresce 60% mais rapido; colhe e cuida das criaturas."},
}
var papel: String = "coletor"

func nome_papel() -> String:
	return str(PAPEIS.get(papel, PAPEIS["coletor"])["nome"])

func cor_papel() -> Color:
	return PAPEIS.get(papel, PAPEIS["coletor"])["cor"]

func capacidade_carga() -> int:
	match papel:
		"carregador": return 5
		"transportador": return 4
		"coletor": return 2
	return 1

func definir_papel(novo_papel: String) -> bool:
	if novo_papel not in PAPEIS:
		return false
	papel = novo_papel
	eh_lutador = papel in ["cacador", "defensor"]
	if papel == "defensor":
		vida_maxima = maxi(vida_maxima, 90)
		vida = vida_maxima
	definir_ordem(str(PAPEIS[papel]["ordem"]))
	var visual = get_node_or_null("CharacterVisual")
	if visual:
		visual.set("papel_cor", cor_papel())
		visual.queue_redraw()
	return true
var eh_lutador: bool = false
var maquina = MaquinaEstados.new("parado")
var _tarefa: Dictionary = {}
var _tarefa_fase: String = ""
var _alvo_luta = null
var _posto_protecao: Vector2 = Vector2(1920, 1980)
var _ultimo_destino_luta: Vector2 = Vector2.INF
var experiencia: Dictionary = {}
var _carregando_qtd: int = 1
var _carregando_id: String = ""
var _cooldown_defesa: float = 0.0
var _tempo_coleta: float = 0.0
var _tempo_coleta_total: float = 1.0
var _idle_timer: float = 0.0
var _drop_reservado = null
var _timer_pegar_drop: float = 0.0
var _drop_eh_comida: bool = false

## Coletou = derrubou no chao. O drop nasce reservado para este
## Guardiao, fica visivel um instante e so entao ele pega e carrega
## ate o Celeiro. Se ele cair/mudar de ordem, a reserva e liberada.
func _derrubar_e_pegar(item_id: String, qtd: int, pos: Vector2, eh_comida: bool) -> void:
	_drop_eh_comida = eh_comida
	_timer_pegar_drop = 0.55
	_state = State.PICKING_DROP
	definir_estado("coletando")
	_drop_reservado = _inventario.dropar_no_chao(item_id, qtd, pos, self, "guardiao") if _inventario else null
	if _drop_reservado == null:
		# Sem inventario/drop: carrega direto para nao perder o item.
		if eh_comida:
			_comida_para_entregar = qtd
		else:
			_carregando_id = item_id
			_carregando_qtd = qtd
		_ir_para_base()

func _liberar_drop_reservado() -> void:
	if _drop_reservado != null and is_instance_valid(_drop_reservado):
		_drop_reservado.liberar_reserva()
	_drop_reservado = null
	_drop_eh_comida = false

func _ir_para_base() -> void:
	_indo_base = true
	_state = State.GOING_TO_BASE
	definir_estado("entregando")
	var main = get_tree().get_root().find_child("Main", true, false)
	var base_pos = Vector2(1920, 1920)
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
	var offset = Vector2(-56, 88) if get_instance_id() % 2 == 0 else Vector2(56, 88)
	_base_pos = base_pos
	if _movement_system:
		_movement_system.ir_para(self, base_pos + offset)

func _ready() -> void:
	add_to_group("workers")
	# Guardiao criado em codigo (montado no Atelie ou vindo do save) nao tem os
	# filhos da cena: sem isto ele nasce invisivel e sem colisao.
	if not get_node_or_null("CharacterVisual"):
		var visual_novo = AnimatedSprite2D.new()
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
	if visual:
		visual.body_color = worker_color
		visual.set("papel_cor", cor_papel())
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

func estado_atual() -> String:
	return maquina.atual

func definir_estado(novo_estado: String) -> bool:
	return maquina.definir(novo_estado)

func modo_luta() -> String:
	return ordem if ordem.begins_with("lutar_") else ""

func nome_modo() -> String:
	match ordem:
		"lutar_seguir": return "Seguir o Espirito"
		"lutar_proteger": return "Proteger a clareira"
		"lutar_cacar": return "Cacar nas outras ilhas"
		"coletar": return "Coletar"
		"transportar": return "Transportar"
		"guardar": return "Guardar"
		"defender": return "Defender"
	return ordem

func _logistica():
	var main = get_tree().get_root().find_child("Main", true, false) if is_inside_tree() else null
	return main.get_node_or_null("LogisticaSystem") if main else null

func _devolver_tarefa() -> void:
	if not _tarefa.is_empty():
		var logistica = _logistica()
		if logistica:
			logistica.devolver(_tarefa, "guardiao liberado")
		_tarefa = {}
		_tarefa_fase = ""

func _concluir_tarefa() -> void:
	if not _tarefa.is_empty():
		var logistica = _logistica()
		if logistica:
			logistica.concluir(_tarefa)
		_tarefa = {}
		_tarefa_fase = ""

func custo_reparo() -> int:
	var faltando = vida_maxima - vida
	if faltando <= 0:
		return 0
	var custo = maxi(1, int(ceil(float(faltando) / 15.0)))
	var main = get_tree().get_root().find_child("Main", true, false) if is_inside_tree() else null
	var tec = main.get_node_or_null("TecnologiaSystem") if main else null
	if tec and tec.pesquisada("guarda_floresta"):
		custo = maxi(1, custo / 2)
	return custo

func reparar() -> bool:
	if vida >= vida_maxima:
		return false
	if not _inventario:
		_inventario = get_node_or_null("/root/Main/InventarioSystem")
	var custo = custo_reparo()
	if not _inventario or _inventario.consultar("essencia") < custo:
		return false
	_inventario.remover("essencia", custo)
	vida = vida_maxima
	desligado = false
	modulate = Color.WHITE
	definir_estado("descansando")
	_idle_timer = 0.5
	return true

func _bonus_especializacao() -> float:
	return 1.0 + minf(0.5, float(nivel_especializacao()) * 0.02)

func definir_ordem(nova_ordem: String) -> void:
	if nova_ordem not in ["coletar", "transportar", "guardar", "defender",
			"lutar_seguir", "lutar_proteger", "lutar_cacar"]:
		return
	if nova_ordem.begins_with("lutar_"):
		eh_lutador = true
	_devolver_tarefa()
	_liberar_drop_reservado()
	ordem = nova_ordem
	_alvo_luta = null
	_posto_protecao = global_position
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
	if papel == "transportador":
		resultado *= 1.35
	elif papel == "carregador":
		resultado *= 1.15
	var tec = main.get_node_or_null("TecnologiaSystem") if main else null
	if tec and tec.pesquisada("coleta_eficiente"):
		resultado *= 1.4
	var hab = main.get_node_or_null("HabilidadesSystem") if main else null
	if hab and hab.tem("raiz1"):
		resultado *= 1.2
	if hab and hab.tem("raiz5"):
		resultado *= 1.15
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
	if hab and hab.tem("raiz7"):
		intervalo *= 1.5
	if _timer_essencia >= intervalo:
		_timer_essencia = 0.0
		if _inventario and _inventario.consultar("essencia") > 0:
			_inventario.remover("essencia", 1)
		else:
			desligado = true
			definir_estado("esperando")
			_devolver_tarefa()
			_state = State.IDLE
			_alvo_recurso = null
			if _movement_system:
				_movement_system.parar(self)
			velocity = Vector2.ZERO
			modulate = Color(0.45, 0.45, 0.5, 1.0)

func receber_dano(qtd: int, _atacante = null) -> void:
	vida -= qtd
	if vida > 0 and vida <= vida_maxima / 4 and not eh_lutador:
		definir_estado("fugindo")
	if vida <= 0:
		definir_estado("caido")
		_devolver_tarefa()
		# Cai e renasce na Clareira, sem perder o save nem a ordem.
		vida = vida_maxima
		_alvo_recurso = null
		_alvo_eh_fazenda = false
		_comida_para_entregar = 0
		_state = State.IDLE
		if _movement_system:
			_movement_system.parar(self)
		global_position = Vector2(1920, 1960)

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
	maquina.avancar(delta)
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

	if ordem.begins_with("lutar_"):
		_executar_luta(delta)
		return
	if maquina.atual == "fugindo" and vida > vida_maxima / 4:
		definir_estado("parado")
	match _state:
		State.IDLE:
			definir_estado("parado")
			_idle_timer += delta
			if _idle_timer >= 1.0:
				_idle_timer = 0.0
				if _carregando_id != "" or _comida_para_entregar > 0:
					_ir_para_base()  # carregando nunca fica parado
				elif ordem == "guardar" or ordem == "defender":
					_executar_guarda()
				else:
					_procurar_recurso()

		State.GOING_TO_RESOURCE:
			definir_estado("movendo")
			if not _tarefa.is_empty() and str(_tarefa.get("tipo", "")) == "depositar" and _tarefa_fase == "origem":
				var alvo_drop = _tarefa.get("alvo")
				if is_instance_valid(alvo_drop) and global_position.distance_to(alvo_drop.global_position) < 110.0:
					_chegou_tarefa()
			if not is_instance_valid(_alvo_recurso):
				_devolver_tarefa()
				_state = State.IDLE

		State.COLLECTING:
			definir_estado("coletando")
			if not is_instance_valid(_alvo_recurso):
				_state = State.IDLE
				return

			_tempo_coleta += delta
			if _tempo_coleta >= _tempo_coleta_total:
				_finalizar_coleta()

		State.PICKING_DROP:
			definir_estado("coletando")
			_timer_pegar_drop -= delta
			if _drop_reservado == null or not is_instance_valid(_drop_reservado):
				_drop_reservado = null
				_devolver_tarefa()
				_state = State.IDLE
			elif _timer_pegar_drop <= 0.0:
				if _drop_eh_comida:
					_comida_para_entregar = int(_drop_reservado.quantidade)
				else:
					_carregando_id = str(_drop_reservado.item_id)
					_carregando_qtd = int(_drop_reservado.quantidade)
				_drop_reservado.queue_free()
				_drop_reservado = null
				_drop_eh_comida = false
				_ir_para_base()

		State.GOING_TO_BASE:
			definir_estado("entregando")
			if _indo_base and global_position.distance_to(_base_pos) < 280.0:
				_state = State.DELIVERING
				_timer_entrega = 0.0
				if _movement_system:
					_movement_system.parar(self)

		State.DELIVERING:
			_indo_base = false
			definir_estado("entregando")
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
				definir_estado("esperando")
				return  # segurando a entrega ate abrir slot
			experiencia[ordem] = nivel_especializacao() + 1
			_concluir_tarefa()
			_alvo_recurso = null
			_alvo_eh_fazenda = false
			_state = State.IDLE

func _executar_guarda() -> void:
	# Guardar: fica perto do Deposito/base. Defender: perto do jogador.
	# Os dois atacam inimigo que chegar perto (dano de ferramenta simples).
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return
	var posto = Vector2(1920, 1980)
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
				definir_estado("atacando")
				inimigo.receber_dano(8, self)
				experiencia[ordem] = nivel_especializacao() + 1
			return
	if global_position.distance_to(posto) > 48.0 and _movement_system:
		_movement_system.ir_para(self, posto)

func _procurar_recurso() -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return
	var logistica = _logistica()
	if logistica and _tarefa.is_empty() and _carregando_id == "" and _comida_para_entregar <= 0:
		var tarefa = logistica.atribuir(self)
		if not tarefa.is_empty():
			_tarefa = tarefa
			if _iniciar_tarefa(tarefa):
				return
			_devolver_tarefa()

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
	if not _tarefa.is_empty() and _tarefa_fase != "":
		_chegou_tarefa()
		return

	if _state == State.GOING_TO_RESOURCE:
		if is_instance_valid(_alvo_recurso):
			if _alvo_eh_fazenda:
				# Colheu a Horta: a Comida cai no chao (drop reservado),
				# ele pega e leva para entregar. Nada direto no estoque.
				var comida_qtd = _alvo_recurso.colher()
				var pos_fazenda = _alvo_recurso.global_position
				_alvo_recurso = null
				_alvo_eh_fazenda = false
				if comida_qtd > 0:
					_derrubar_e_pegar("comida", comida_qtd, pos_fazenda + Vector2(0, 64), true)
				else:
					_state = State.IDLE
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
				var clima_coleta = get_node_or_null("/root/Main/ClimaSystem")
				if clima_coleta:
					_tempo_coleta_total /= clima_coleta.mult_coleta()
				if papel == "coletor" and eh_robo:
					_tempo_coleta_total *= 0.6
		else:
			_state = State.IDLE

	elif _state == State.GOING_TO_BASE:
		_state = State.DELIVERING

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		_movement_system.parar(self)
		_alvo_recurso = null
		_alvo_luta = null
		_devolver_tarefa()
		definir_estado("esperando")
		_state = State.IDLE

func _finalizar_coleta() -> void:
	if not is_instance_valid(_alvo_recurso):
		_state = State.IDLE
		return
	var desejado = capacidade_carga()
	var recurso_coletado = _alvo_recurso
	var colhido = recurso_coletado.coletar(desejado)
	_alvo_recurso = null
	if colhido > 0:
		# O recurso cai no chao na frente do Guardiao (drop reservado
		# e visivel); ele pega em seguida e carrega ate o Celeiro.
		var dir_drop = (global_position - recurso_coletado.global_position).normalized()
		if dir_drop == Vector2.ZERO:
			dir_drop = Vector2.DOWN
		_derrubar_e_pegar(str(recurso_coletado.resource_id), colhido,
			recurso_coletado.global_position + dir_drop * 34.0 + Vector2(0, 14), false)
	else:
		_state = State.IDLE


## --- Tarefas da logistica (abastecer/depositar/coletar/colher) ---
func _iniciar_tarefa(tarefa: Dictionary) -> bool:
	var tipo = str(tarefa["tipo"])
	if tipo in ["coletar", "colher_horta"]:
		var alvo_tarefa = tarefa["alvo"]
		if not is_instance_valid(alvo_tarefa):
			return false
		_alvo_recurso = alvo_tarefa
		_alvo_eh_fazenda = tipo == "colher_horta"
		_state = State.GOING_TO_RESOURCE
		definir_estado("movendo")
		var dir_t = (global_position - alvo_tarefa.global_position).normalized()
		if dir_t == Vector2.ZERO:
			dir_t = Vector2.RIGHT
		var distancia = 84.0 if _alvo_eh_fazenda else 48.0
		_movement_system.ir_para(self, alvo_tarefa.global_position + dir_t * distancia)
		return true
	_tarefa_fase = "origem"
	_state = State.GOING_TO_RESOURCE
	definir_estado("movendo")
	var origem = tarefa["origem"]
	if not is_instance_valid(origem):
		return false
	_movement_system.ir_para(self, origem.global_position + Vector2(0, 76))
	return true

func _chegou_tarefa() -> void:
	if _tarefa_fase == "origem":
		var tipo = str(_tarefa["tipo"])
		var item_id = str(_tarefa["item"])
		var qtd = int(_tarefa["qtd"])
		if tipo == "depositar":
			var item_chao = _tarefa["alvo"]
			if not is_instance_valid(item_chao):
				_devolver_tarefa()
				_state = State.IDLE
				return
			_carregando_id = str(item_chao.item_id)
			_carregando_qtd = int(item_chao.quantidade)
			item_chao.queue_free()
		else:
			var disponivel = _inventario.consultar_celeiro(item_id) if _inventario else 0
			var pega = mini(qtd, disponivel)
			if pega <= 0:
				_devolver_tarefa()
				_state = State.IDLE
				return
			_inventario._celeiro[item_id] = disponivel - pega
			if int(_inventario._celeiro[item_id]) <= 0:
				_inventario._celeiro.erase(item_id)
			_carregando_id = item_id
			_carregando_qtd = pega
		_tarefa_fase = "destino"
		_state = State.GOING_TO_BASE
		definir_estado("entregando")
		var destino = _tarefa["destino"]
		var pos_destino = Vector2(1920, 1996)
		if is_instance_valid(destino):
			pos_destino = destino.global_position + Vector2(0, 76)
		_movement_system.ir_para(self, pos_destino)
	elif _tarefa_fase == "destino":
		var tipo_d = str(_tarefa["tipo"])
		var destino_d = _tarefa["destino"]
		if tipo_d == "depositar":
			_state = State.DELIVERING
			_timer_entrega = 0.0
			return
		if is_instance_valid(destino_d):
			if tipo_d in ["abastecer_essencia", "abastecer_comedouro"]:
				destino_d.estoque_comida = int(destino_d.estoque_comida) + _carregando_qtd
			else:
				destino_d.estoque[_carregando_id] = int(destino_d.estoque.get(_carregando_id, 0)) + _carregando_qtd
		_carregando_id = ""
		_carregando_qtd = 1
		experiencia[ordem] = nivel_especializacao() + 1
		_concluir_tarefa()
		_state = State.IDLE
		definir_estado("parado")
		_idle_timer = 0.5

## --- Guardiao Lutador: seguir / proteger / cacar ---
func _executar_luta(delta: float) -> void:
	_cooldown_defesa = maxf(_cooldown_defesa - delta, 0.0)
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return
	var player = main.get_node_or_null("Player")
	if vida <= vida_maxima / 5:
		definir_estado("fugindo")
		if global_position.distance_to(_posto_protecao) > 60.0:
			_ir_luta(_posto_protecao)
		return
	var ancora = global_position
	var raio_busca = 460.0
	match ordem:
		"lutar_seguir":
			ancora = player.global_position if player else global_position
			raio_busca = 480.0
		"lutar_proteger":
			ancora = _posto_protecao
			raio_busca = 720.0
		"lutar_cacar":
			ancora = global_position
			raio_busca = 100000.0
	var melhor = null
	var menor = INF
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if not is_instance_valid(inimigo) or inimigo.is_queued_for_deletion():
			continue
		if ordem != "lutar_cacar" and ancora.distance_to(inimigo.global_position) > raio_busca:
			continue
		if not IlhaSystemScript.alcancavel(global_position, inimigo.global_position, main):
			continue
		var d = global_position.distance_to(inimigo.global_position)
		if d < menor:
			menor = d
			melhor = inimigo
	_alvo_luta = melhor
	if melhor:
		if menor <= 68.0:
			definir_estado("atacando")
			if _movement_system:
				_movement_system.parar(self)
			velocity = Vector2.ZERO
			if _cooldown_defesa <= 0.0:
				_cooldown_defesa = 0.8
				var dano_luta = 14 + nivel_especializacao()
				if papel == "cacador":
					dano_luta = int(round(float(dano_luta) * 1.6))
				var tec = main.get_node_or_null("TecnologiaSystem")
				if tec and tec.pesquisada("guarda_floresta"):
					dano_luta = int(round(float(dano_luta) * 1.5))
				melhor.receber_dano(dano_luta, self)
				experiencia[ordem] = nivel_especializacao() + 1
		else:
			definir_estado("perseguindo")
			_ir_luta(melhor.global_position)
		return
	var posto = _posto_protecao
	if ordem == "lutar_seguir" and player:
		posto = player.global_position + Vector2(64, 44)
	elif ordem == "lutar_cacar":
		var centros = IlhaSystemScript.CENTROS
		var ilha_alvo = 0
		for i in IlhaSystemScript.PONTES.size():
			if IlhaSystemScript.tem_ponte(main, IlhaSystemScript.PONTES[i]):
				ilha_alvo = i + 1
		posto = centros[ilha_alvo] + Vector2(0, 120)
	if global_position.distance_to(posto) > 56.0:
		definir_estado("voltando" if ordem != "lutar_seguir" else "seguindo")
		_ir_luta(posto)
	else:
		definir_estado("esperando")
		velocity = Vector2.ZERO


## Ir sem resetar a rota das pontes a cada frame (resetar trava o
## Guardiao na entrada da ponte: ele nunca passa do primeiro ponto).
func _ir_luta(destino: Vector2) -> void:
	if not _movement_system:
		return
	if _ultimo_destino_luta.distance_to(destino) < 48.0 and self in _movement_system._targets:
		return
	_ultimo_destino_luta = destino
	_movement_system.ir_para(self, destino)
