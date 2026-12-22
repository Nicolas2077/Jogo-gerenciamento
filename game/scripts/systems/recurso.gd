extends StaticBody2D
class_name ResourceNode

@export var resource_id: String = "wood"
@export var quantidade_restante: int = 10
@export var definition: ResourceDefinition

signal esgotado(node: ResourceNode)

func _ready() -> void:
	if definition == null:
		if resource_id == "wood":
			definition = load("res://scripts/data/wood.tres")
		elif resource_id == "stone":
			definition = load("res://scripts/data/stone.tres")

	if definition != null:
		if quantidade_restante <= 0:
			quantidade_restante = definition.quantidade_padrao
		var sprite = $Sprite2D
		if sprite:
			sprite.modulate = definition.cor
		var label = $Label
		if label:
			label.text = definition.nome + ": " + str(quantidade_restante)

func coletar(qtd: int = 1) -> int:
	if quantidade_restante <= 0:
		return 0
	var colhido = min(qtd, quantidade_restante)
	quantidade_restante -= colhido

	var label = $Label
	if label and definition:
		label.text = definition.nome + ": " + str(quantidade_restante)

	if quantidade_restante <= 0:
		emit_signal("esgotado", self)
		queue_free()

	return colhido
