extends CanvasLayer

@onready var _label: Label = $InventoryLabel
var _inventario: InventarioSystem

func _ready() -> void:
	_inventario = get_node("/root/Main/InventarioSystem")
	_inventario.mudou.connect(_on_inventario_mudou)
	_atualizar_label()

func _on_inventario_mudou(item_id: String, quantidade: int) -> void:
	_atualizar_label()

func _atualizar_label() -> void:
	var wood = _inventario.consultar("wood")
	var stone = _inventario.consultar("stone")
	_label.text = "Inventário: Madeira " + str(wood) + " | Pedra " + str(stone)
