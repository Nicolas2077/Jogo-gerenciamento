extends StaticBody2D
class_name BuildingNode

@export var building_id: String = ""

## Estoque local da construcao: Comida do Comedouro/Fogueira e
## itens da Estacao do Tronco Flutuante/insumos de receita.
var estoque_comida: int = 0
var estoque: Dictionary = {}

func estoque_total() -> int:
	var total = estoque_comida
	for item_id in estoque.keys():
		total += int(estoque[item_id])
	return total
