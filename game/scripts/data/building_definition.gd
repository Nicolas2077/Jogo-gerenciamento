extends Resource
class_name BuildingDefinition

@export var id: String = ""
@export var nome: String = ""
@export var descricao: String = ""  # Descricao curta do que a construcao faz
@export var efeito: String = ""  # Efeito numerico (ex: "+1 limite de trabalhadores")
@export var custo: Dictionary = {}  # Dictionary of resource_id -> quantity
@export var tamanho: Vector2i = Vector2i(2, 2)  # Tamanho em tiles (ex: 2x2)
@export var cor: Color = Color.WHITE  # Cor para o visual do fantasma

