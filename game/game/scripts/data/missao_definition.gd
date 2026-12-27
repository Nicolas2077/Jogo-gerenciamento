extends Resource
class_name MissaoDefinition

@export var id: String = ""
@export var titulo: String = ""
@export var descricao: String = ""
@export var entrega_id: String = ""  # recurso entregue a Arvore Ancia
@export var entrega_qtd: int = 0
@export var recompensa: Dictionary = {}
