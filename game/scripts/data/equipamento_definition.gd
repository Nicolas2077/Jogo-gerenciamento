extends Resource
class_name EquipamentoDefinition
@export var id: String = ""
@export var nome: String = ""
@export var tipo: String = "" # arma, armadura, acessorio
@export var descricao: String = ""
@export var custo: Dictionary = {}
@export var dano: int = 0
@export var alcance: float = 0.0
@export var defesa: int = 0
@export var bonus_folego: float = 0.0
@export var cor: Color = Color.WHITE
