extends Resource
class_name NpcDefinition

## NPC com fala: nome, papel e dialogos nos dados, fora da cena.
## Falas mudam com a progressao: antes da missao, durante e depois
## de entregar. Ambiente: falas curtas ao passar perto.

@export var id: String = ""
@export var nome: String = ""
@export var papel: String = ""
@export var cor: Color = Color.WHITE
@export var falas_antes: Array[String] = []
@export var falas_durante: Array[String] = []
@export var falas_depois: Array[String] = []
@export var falas_ambiente: Array[String] = []
@export var missao_titulo: String = ""
@export var entrega_id: String = ""
@export var entrega_qtd: int = 0
@export var recompensa: Dictionary = {}
