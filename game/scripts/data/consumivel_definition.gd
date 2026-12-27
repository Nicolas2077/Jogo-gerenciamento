extends Resource
class_name ConsumivelDefinition

## Consumivel da Mochila: craft na Fogueira/Laboratorio/Atelie,
## usar aplica o efeito na hora (vida/folego/buff de tiros).

@export var id: String = ""
@export var nome: String = ""
@export var descricao: String = ""
@export var efeito: String = ""
@export var custo: Dictionary = {}
@export var requer_construcao: String = ""  # fogueira, laboratorio, oficina...
@export var cura_vida: int = 0
@export var recarga_folego: float = 0.0
@export var ganha_essencia: int = 0
@export var buff_dano_tiros: int = 0  # tiros de arco com +8 de dano
@export var cor: Color = Color.WHITE
