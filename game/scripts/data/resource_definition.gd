extends Resource
class_name ResourceDefinition

@export var id: String = ""
@export var nome: String = ""
@export var tempo_coleta: float = 1.0
@export var quantidade_padrao: int = 5
@export var quantidade_maxima: int = 5
@export var tempo_regen: float = 10.0 # segundos para renascer apos esgotar
@export var cor: Color = Color.WHITE
