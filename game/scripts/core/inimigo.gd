extends CharacterBody2D
class_name Inimigo
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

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

func aplicar_definicao(def) -> void:
	definicao = def
	tipo_id = def.id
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

func receber_dano(qtd: int) -> void:
	if _morto:
		return
	vida -= qtd
	if vida <= 0:
		_morrer()

func _morrer() -> void:
	_morto = true
	var main = get_tree().get_root().find_child("Main", true, false)
	if main:
		var inventario = main.get_node_or_null("InventarioSystem")
		if inventario:
			var drop = definicao.drop if definicao else {"ferro": 1, "comida": 1, "essencia": 2}
			for res_id in drop.keys():
				inventario.pegar_ou_chao(res_id, int(drop[res_id]), global_position)
			var hab = main.get_node_or_null("HabilidadesSystem")
			if hab and hab.tem("chama3"):
				inventario.pegar_ou_chao("essencia", 2, global_position)
			if eh_chefe:
				inventario.pegar_ou_chao("cristal", 3, global_position)
				inventario.pegar_ou_chao("essencia", 3, global_position)
				inventario.adicionar("chefe_derrotado", 1)
				if has_meta("chefe_final"):
					inventario.adicionar("chefe_final_derrotado", 1)
					inventario.pegar_ou_chao("essencia_concentrada", 3, global_position)
		var xp_sys = main.get_node_or_null("XpSystem")
		if xp_sys:
			xp_sys.ganhar(40 if eh_chefe else 8, "sombra")
		var construcao = main.get_node_or_null("ConstrucaoSystem")
		if construcao:
			construcao.emit_signal("aviso_exibido", "Sombra derrotada: " + (definicao.nome if definicao else tipo_id) + "! Drop coletado.")
	queue_free()

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not is_instance_valid(_alvo):
		_alvo = _procurar_alvo()
	if not is_instance_valid(_alvo):
		velocity = Vector2.ZERO
		return
	var dist = global_position.distance_to(_alvo.global_position)
	_cooldown_cuspe = maxf(_cooldown_cuspe - delta, 0.0)
	if definicao and definicao.cospe and dist > alcance_ataque and dist <= definicao.alcance_cuspe:
		velocity = Vector2.ZERO
		if _cooldown_cuspe <= 0.0:
			_cooldown_cuspe = 2.0
			if _alvo.has_method("receber_dano"):
				_alvo.receber_dano(dano)
		return
	if dist <= alcance_ataque:
		velocity = Vector2.ZERO
		if _cooldown <= 0.0:
			_cooldown = intervalo_ataque
			if _alvo.has_method("receber_dano"):
				_alvo.receber_dano(dano)
		return
	# Persegue; atravessando a agua, passa pela faixa da Ponte
	# (sem Ponte a parede da agua barra, como barra todo mundo).
	var destino = _alvo.global_position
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
	var melhor: Node2D = null
	var menor = INF
	for c in candidatos:
		var d = global_position.distance_to(c.global_position)
		if d < menor:
			menor = d
			melhor = c
	return melhor
