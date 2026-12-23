extends Node
class_name InventarioSystem

signal mudou(item_id: String, quantidade_atual: int)

var _itens: Dictionary = {}

func adicionar(item_id: String, qtd: int) -> void:
	if qtd <= 0:
		return
	if not _itens.has(item_id):
		_itens[item_id] = 0
	_itens[item_id] += qtd
	emit_signal("mudou", item_id, _itens[item_id])

func remover(item_id: String, qtd: int) -> bool:
	if qtd <= 0:
		return true
	if not _itens.has(item_id) or _itens[item_id] < qtd:
		return false
	_itens[item_id] -= qtd
	if _itens[item_id] <= 0:
		_itens.erase(item_id)
		emit_signal("mudou", item_id, 0)
	else:
		emit_signal("mudou", item_id, _itens[item_id])
	return true

func consultar(item_id: String) -> int:
	return _itens.get(item_id, 0)

func limpar() -> void:
	var chaves = _itens.keys()
	_itens.clear()
	for k in chaves:
		emit_signal("mudou", k, 0)
