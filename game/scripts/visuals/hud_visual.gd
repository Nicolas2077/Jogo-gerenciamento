extends CanvasLayer

## Clean HUD: top panel with wood and stone icons + counts
## Updates via InventarioSystem.mudou signal

@onready var _wood_label: Label = $WoodLabel
@onready var _stone_label: Label = $StoneLabel

var _inventario: InventarioSystem

func _ready() -> void:
	_inventario = get_node("/root/Main/InventarioSystem")
	_inventario.mudou.connect(_on_inventario_mudou)
	_atualizar_labels()

func _on_inventario_mudou(item_id: String, quantidade: int) -> void:
	_atualizar_labels()

func _atualizar_labels() -> void:
	_wood_label.text = str(_inventario.consultar("wood"))
	_stone_label.text = str(_inventario.consultar("stone"))