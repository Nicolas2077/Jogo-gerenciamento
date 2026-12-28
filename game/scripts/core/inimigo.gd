extends CharacterBody2D
class_name Inimigo
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")
const MaquinaEstados = preload("res://scripts/systems/maquina_estados.gd")

## Sombra da floresta: persegue a chama ou o Guardiao mais perto,
## ataca tirando vida. Ao morrer, dropa os recursos dos dados.

@export var vida_maxima: int = 30
@export var dano: int = 5
@export var speed: float = 95.0
@export var alcance_ataque: float = 48.0
@export var intervalo_ataque: float = 1.0

var vida: int = 30
var eh_chefe: bool = false
var tipo_id: String = "gosma_ferro"
var definicao = null
var _cooldown_cuspe: float = 0.0
var _alvo: Node2D = null
var _cooldown: float = 0.0
var _morto: bool = false
var maquina = MaquinaEstados.new("vagando")
var comportamento: String = "agressivo"
var fase_atual: int = 1  # chefe final: 1 -> 2 (66%) -> 3 (33%)
var origem: Vector2 = Vector2.ZERO
var _ameacas: Dictionary = {}
var _timer_patrolha: float = 0.0
var _destino_patrolha: Vector2 = Vector2.ZERO

func estado_atual() -> String:
	return maquina.atual

func definir_estado(novo_estado: String) -> bool:
	return maquina.definir(novo_estado)

func registrar_ameaca(alvo, qtd: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	_ameacas[alvo] = float(_ameacas.get(alvo, 0.0)) + qtd

func ameaca_de(alvo) -> float:
	return float(_ameacas.get(alvo, 0.0))

func alvo_atual():
	return _alvo

func aplicar_definicao(def) -> void:
	definicao = def
	tipo_id = def.id
	if tipo_id in ["cogumelo_ambulante", "sapo_venenoso"]:
		comportamento = "passivo"
	elif tipo_id in ["javali_corrompido", "corvo_sombra"]:
		comportamento = "passivo_agressivo"
	else:
		comportamento = "agressivo"
	vida_maxima = def.vida_maxima
	vida = def.vida_maxima
	dano = def.dano
	speed = def.velocidade

func _ready() -> void:
	if definicao == null:
		var def = load("res://scripts/data/inimigo_" + tipo_id + ".tres")
		if def:
			aplicar_definicao(def)
	vida = vida_maxima
	origem = global_position
	_destino_patrolha = origem
	add_to_group("inimigos")
	if not get_node_or_null("InimigoVisual"):
		var visual = Node2D.new()
		visual.name = "InimigoVisual"
		visual.set_script(preload("res://scripts/visuals/inimigo_visual.gd"))
		add_child(visual)
	if not get_node_or_null("CollisionShape2D"):
		var col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect = RectangleShape2D.new()
		rect.size = Vector2(32, 32)
		col.shape = rect
		add_child(col)

func get_speed() -> float:
	return speed

func receber_dano(qtd: int, atacante = null) -> void:
	if _morto:
		return
	vida -= qtd
	_verificar_fase_chefe()
	if atacante != null:
		registrar_ameaca(atacante, float(qtd) * 2.0)
	if vida <= 0:
		definir_estado("caido")
		_morrer()

## Chefe final em fases: metade da luta muda de verdade.
## Fase 2 (<=66%): mais rapido e chama 2 sombras do Coracao.
## Fase 3 (<=33%): cospe Essencia, dano maior, chama vermelha.
func _verificar_fase_chefe() -> void:
	if not has_meta("chefe_final") or vida <= 0:
		return
	var fracao = float(vida) / float(maxi(vida_maxima, 1))
	var nova_fase = 3 if fracao <= 0.33 else (2 if fracao <= 0.66 else 1)
	if nova_fase <= fase_atual:
		return
	fase_atual = nova_fase
	var main = get_tree().get_root().find_child("Main", true, false)
	var construcao = main.get_node_or_null("ConstrucaoSystem") if main else null
	var sons_chefe = main.get_node_or_null("SonsSystem") if main else null
	if sons_chefe:
		sons_chefe.tocar("chefe")
	if fase_atual == 2:
		speed *= 1.35
		modulate = Color(1.15, 0.8, 0.9)
		var inimigos = main.get_node_or_null("InimigosSystem") if main else null
		if inimigos:
			inimigos.spawn_da_ilha(5, global_position + Vector2(-150, 60))
			inimigos.spawn_da_ilha(5, global_position + Vector2(150, 60))
		if construcao:
			construcao.emit_signal("aviso_exibido", "A SOMBRA DO CORACAO entrou na FASE 2: chamou sombras e acelerou!")
	elif fase_atual == 3:
		dano += 8
		speed *= 1.2
		modulate = Color(1.3, 0.55, 0.55)
		if definicao:
			definicao.cospe = true
			definicao.alcance_cuspe = 320.0
		if construcao:
			construcao.emit_signal("aviso_exibido", "FASE 3: a Sombra cospe Essencia e bate mais forte. Aguenta, chama!")

func _morrer() -> void:
	_morto = true
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		var inventario = main.get_node_or_null("InventarioSystem")
		if inventario:
			var drop = definicao.drop if definicao else {"ferro": 1, "comida": 1, "essencia": 2}
			for res_id in drop.keys():
				inventario.pegar_ou_chao(res_id, int(drop[res_id]), global_position, "inimigo")
			var hab = main.get_node_or_null("HabilidadesSystem")
			if hab and hab.tem("chama3"):
				inventario.pegar_ou_chao("essencia", 2, global_position, "inimigo")
			if hab and hab.tem("chama7"):
				inventario.pegar_ou_chao("essencia", 2, global_position, "inimigo")
			if eh_chefe:
				inventario.pegar_ou_chao("cristal", 3, global_position, "inimigo")
				inventario.pegar_ou_chao("essencia", 3, global_position, "inimigo")
				inventario.adicionar("sombras_derrotadas", 1)
				inventario.adicionar("chefe_derrotado", 1)
				if has_meta("chefe_final"):
					inventario.adicionar("chefe_final_derrotado", 1)
				if has_meta("chefe_amanhecer"):
					inventario.adicionar("chefe_amanhecer_derrotado", 1)
					inventario.pegar_ou_chao("orvalho_dourado", 4, global_position, "inimigo")
					inventario.pegar_ou_chao("essencia_concentrada", 3, global_position, "inimigo")
		var inv_contador = main.get_node_or_null("InventarioSystem")
		if inv_contador and not eh_chefe:
			inv_contador.adicionar("sombras_derrotadas", 1)
		var xp_sys = main.get_node_or_null("XpSystem")
		if xp_sys:
			xp_sys.ganhar(40 if eh_chefe else 8, "sombra")
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		if construcao:
			construcao.emit_signal("aviso_exibido", "Sombra derrotada: " + (definicao.nome if definicao else tipo_id) + "! Drop no chão.")
	queue_free()

func _physics_process(delta: float) -> void:
	if _morto:
		return
	maquina.avancar(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)
	_cooldown_cuspe = maxf(_cooldown_cuspe - delta, 0.0)
	for alvo_ameaca in _ameacas.keys():
		if not is_instance_valid(alvo_ameaca):
			_ameacas.erase(alvo_ameaca)
		else:
			_ameacas[alvo_ameaca] = maxf(float(_ameacas[alvo_ameaca]) - delta * 1.5, 0.0)
			if float(_ameacas[alvo_ameaca]) <= 0.0:
				_ameacas.erase(alvo_ameaca)
	_alvo = _procurar_alvo()
	if not is_instance_valid(_alvo):
		var dist_origem = global_position.distance_to(origem)
		if dist_origem > 90.0:
			definir_estado("voltando")
			_mover_para(origem, delta)
		else:
			definir_estado("vagando")
			_timer_patrolha -= delta
			if _timer_patrolha <= 0.0:
				_timer_patrolha = randf_range(2.5, 5.0)
				_destino_patrolha = origem + Vector2(randf_range(-130, 130), randf_range(-90, 90))
			if global_position.distance_to(_destino_patrolha) > 24.0:
				_mover_para(_destino_patrolha, delta)
			else:
				velocity = Vector2.ZERO
		return
	var dist = global_position.distance_to(_alvo.global_position)
	if definicao and definicao.cospe and dist > alcance_ataque and dist <= definicao.alcance_cuspe:
		definir_estado("atacando")
		velocity = Vector2.ZERO
		if _cooldown_cuspe <= 0.0:
			_cooldown_cuspe = 2.0
			if _alvo.has_method("receber_dano"):
				_alvo.receber_dano(dano, self)
		return
	if dist <= alcance_ataque:
		definir_estado("atacando")
		velocity = Vector2.ZERO
		if _cooldown <= 0.0:
			_cooldown = intervalo_ataque
			if _alvo.has_method("receber_dano"):
				_alvo.receber_dano(dano, self)
		return
	definir_estado("perseguindo")
	_mover_para(_alvo.global_position, delta)

func _mover_para(destino: Vector2, _delta: float) -> void:
	var main = get_tree().get_root().find_child("Main", true, false)
	var rota = IlhaSystemScript.rota_com_pontes(global_position, destino, IlhaSystemScript.pontes_estado(main))
	var ponto = rota[0] if rota.size() > 0 else destino
	if global_position.distance_to(ponto) < 24.0 and rota.size() > 1:
		ponto = rota[1]
	var direcao = (ponto - global_position).normalized()
	velocity = direcao * speed
	move_and_slide()

func _procurar_alvo() -> Node2D:
	var main = get_tree().get_root().find_child("Main", true, false)
	if not main:
		return null
	var candidatos: Array[Node2D] = []
	var player = main.get_node_or_null("Player")
	if player:
		candidatos.append(player)
	for w in get_tree().get_nodes_in_group("workers"):
		if is_instance_valid(w):
			candidatos.append(w)
	for criatura in get_tree().get_nodes_in_group("criaturas"):
		if is_instance_valid(criatura):
			candidatos.append(criatura)
	var melhor_ameaca: Node2D = null
	var maior_ameaca = 0.0
	for c in candidatos:
		var ameaca = ameaca_de(c)
		if ameaca > maior_ameaca and global_position.distance_to(c.global_position) < 760.0:
			maior_ameaca = ameaca
			melhor_ameaca = c
	if melhor_ameaca:
		return melhor_ameaca
	if comportamento == "passivo":
		return null
	var raio_aggro = 150.0 if comportamento == "passivo_agressivo" else 430.0
	if eh_chefe:
		raio_aggro = 620.0
	var melhor: Node2D = null
	var menor = raio_aggro
	for c in candidatos:
		var d = global_position.distance_to(c.global_position)
		if d < menor:
			menor = d
			melhor = c
	return melhor
