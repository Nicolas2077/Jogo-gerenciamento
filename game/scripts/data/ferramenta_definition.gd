extends Resource
class_name FerramentaDefinition

@export var id: String = ""
@export var nome: String = ""
@export var descricao: String = ""
@export var efeito: String = ""
@export var custo: Dictionary = {}
@export var tipo_recurso_afetado: String = ""
@export var bonus_velocidade: float = 0.5
@export var dano: int = 0  # Espada: dano por golpe
@export var alcance: float = 0.0  # Espada: alcance do golpe
@export var requer_construcao: String = ""  # ex: forja
