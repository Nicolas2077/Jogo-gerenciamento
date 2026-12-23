extends StaticBody2D
class_name ResourceNode

@export var resource_id: String = "wood"
@export var quantidade_restante: int = 10
@export var definition: ResourceDefinition

signal esgotado(node: ResourceNode)
signal coletado(qtd: int, resource_name: String)

func _ready() -> void:
	add_to_group("recursos")
	if definition == null:
		if resource_id == "wood":
			definition = load("res://scripts/data/wood.tres")
		elif resource_id == "stone":
			definition = load("res://scripts/data/stone.tres")

	if definition != null:
		if quantidade_restante <= 0:
			quantidade_restante = definition.quantidade_padrao

func coletar(qtd: int = 1) -> int:
	if quantidade_restante <= 0:
		return 0
	var colhido = min(qtd, quantidade_restante)
	quantidade_restante -= colhido

	if colhido > 0:
		var res_name = definition.nome if definition else resource_id
		emit_signal("coletado", colhido, res_name)

	if quantidade_restante <= 0:
		emit_signal("esgotado", self)
		queue_free()

	return colhido
