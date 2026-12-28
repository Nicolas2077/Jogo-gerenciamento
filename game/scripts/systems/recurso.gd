extends StaticBody2D
class_name ResourceNode
const IlhaSystemScript = preload("res://scripts/systems/ilha_sistema.gd")

@export var resource_id: String = "wood"
@export var quantidade_restante: int = 10
@export var definition: Resource

signal esgotado(node)
signal coletado(qtd: int, resource_name: String)
signal renasceu(node)

var _timer_regen: float = 0.0
var _esta_esgotado: bool = false

func _ready() -> void:
	add_to_group("recursos")
	if definition == null:
		if resource_id == "wood":
			definition = load("res://scripts/data/wood.tres")
		elif resource_id == "stone":
			definition = load("res://scripts/data/stone.tres")
		elif resource_id == "ferro":
			definition = load("res://scripts/data/ferro.tres")
		elif resource_id == "cristal":
			definition = load("res://scripts/data/cristal.tres")
		else:
			definition = load("res://scripts/data/" + resource_id + ".tres")

	if definition != null:
		if quantidade_restante <= 0:
			quantidade_restante = definition.quantidade_maxima

func _process(delta: float) -> void:
	if _esta_esgotado:
		_timer_regen += delta
		var tempo = definition.tempo_regen if definition else 10.0
		if _timer_regen >= tempo:
			_renascer()

func coletar(qtd: int = 1) -> int:
	if _esta_esgotado or quantidade_restante <= 0:
		return 0

	var colhido = min(qtd, quantidade_restante)
	quantidade_restante -= colhido

	if colhido > 0:
		var res_name = definition.nome if definition else resource_id
		emit_signal("coletado", colhido, res_name)
		var sons_coleta = get_node_or_null("/root/Main/SonsSystem")
		if sons_coleta:
			sons_coleta.tocar("coleta")
		if resource_id == "orvalho_dourado":
			var main_orv = get_tree().get_root().find_child("Main", true, false)
			var inv_orv = main_orv.get_node_or_null("InventarioSystem") if main_orv else null
			if inv_orv:
				inv_orv.adicionar("orvalho_coletado", colhido)
		# Arvores da ilha nova exalam Essencia: o Espirito respira dela.
		if resource_id == "essencia_concentrada":
			var main_ess = get_tree().get_root().find_child("Main", true, false)
			if main_ess:
				var inv_ess = main_ess.get_node_or_null("InventarioSystem")
				if inv_ess:
					inv_ess.dropar_no_chao("essencia", 3 * colhido, global_position + Vector2(26, 18), null, "recurso")
		if resource_id == "wood" and IlhaSystemScript.lado(global_position) > 0:
			var main = get_tree().get_root().find_child("Main", true, false)
			if main:
				var inventario = main.get_node_or_null("InventarioSystem")
				if inventario:
					inventario.dropar_no_chao("essencia", colhido, global_position + Vector2(26, 18), null, "recurso")

	if quantidade_restante <= 0:
		quantidade_restante = 0
		_esta_esgotado = true
		_esconder()
		emit_signal("esgotado", self)

	return colhido

## Usado pelo save/load e pelo novo jogo: ajusta a quantidade e o visual.
func definir_quantidade(qtd: int) -> void:
	quantidade_restante = max(qtd, 0)
	if quantidade_restante <= 0:
		_esta_esgotado = true
		_timer_regen = 0.0
		_esconder()
	else:
		_esta_esgotado = false
		_timer_regen = 0.0
		_mostrar()

func _renascer() -> void:
	_esta_esgotado = false
	_timer_regen = 0.0
	if definition != null:
		quantidade_restante = definition.quantidade_maxima
	else:
		quantidade_restante = 5
	_mostrar()
	emit_signal("renasceu", self)

func _esconder() -> void:
	var visual = get_node_or_null("ResourceVisual")
	if visual:
		visual.visible = false
	collision_layer = 0
	collision_mask = 0

func _mostrar() -> void:
	var visual = get_node_or_null("ResourceVisual")
	if visual:
		visual.visible = true
	collision_layer = 1
	collision_mask = 1
	add_to_group("recursos")
