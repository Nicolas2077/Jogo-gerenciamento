extends Resource
class_name BuildingDefinition

@export var id: String = ""
@export var nome: String = ""
@export var descricao: String = ""  # Descricao curta do que a construcao faz
@export var efeito: String = ""  # Efeito numerico (ex: "+1 limite de Guardioes")
@export var custo: Dictionary = {}  # Dictionary of resource_id -> quantity
@export var tamanho: Vector2i = Vector2i(2, 2)  # Tamanho em tiles (ex: 2x2)
@export var cor: Color = Color.WHITE  # Cor para o visual do fantasma
@export var producao_id: String = ""  # recurso gerado sozinho (Serraria/Pedreira)
@export var producao_qtd: int = 1
@export var producao_intervalo: float = 10.0  # segundos por ciclo
@export var consome_id: String = ""  # insumo opcional do ciclo (ex: Serraria consome madeira)
@export var consome_qtd: int = 0
@export var producao_alternativa_id: String = ""  # gerado quando falta o insumo
@export var raio_efeito: float = 0.0  # ex: Moinho dobra Fazendas neste raio

@export var bonus_limite_guardioes: int = 0  # Ninho +1, Estabulo +2
@export var bonus_capacidade: int = 0  # Tronco-Celeiro +100, Bau +200 de armazenamento da vila
@export var raio_folego: float = 0.0  # Fogueira/Tocha/Altar recarregam Folego perto
@export var dano_defesa: int = 0  # Torre/Muralha/Tocha ferem sombras perto
@export var raio_defesa: float = 0.0
@export var conversao_comida_qtd: int = 0  # Fogueira/Moinho: Comida que entra
@export var conversao_essencia_qtd: int = 0  # Essencia que sai
@export var conversao_folego: float = 0.0  # Folego que a chama ganha por queima
@export var conversao_intervalo: float = 6.0
@export var conversao_meta_essencia: int = 0  # (sem uso) queima e so manual, por interacao
@export var categoria: String = "producao"  # moradia/producao/pontes/especial
@export var nivel_clareira: int = 1  # nivel da Arvore Ancia que libera
