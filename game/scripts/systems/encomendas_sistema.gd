extends Node
class_name EncomendasSystem

## Encomendas com prazo da Arvore Ancia e dos visitantes: aceitar, entregar no
## prazo paga Essencia/Cristal; vencer sem entregar so perde a encomenda.
## Estado no inventario (encomenda_indice/ativa/prazo) = save e Novo jogo.

signal aviso_exibido(mensagem: String)

var encomendas: Array = []
var _inventario
var _timer: float = 0.0

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	for nome in ["ferramentas", "tabuas", "vidro", "pocoes", "gelo", "ouro_ambar", "obsidiana", "coracao"]:
		var def = load("res://scripts/data/encomenda_" + nome + ".tres")
		if def:
			encomendas.append(def)

func indice() -> int:
	return _inventario.consultar("encomenda_indice") if _inventario else 0

func ativa() -> bool:
	return _inventario != null and _inventario.consultar("encomenda_ativa") > 0

func prazo_restante() -> int:
	return _inventario.consultar("encomenda_prazo") if _inventario else 0

func atual():
	if encomendas.is_empty():
		return null
	return encomendas[indice() % encomendas.size()]

func texto_hud() -> String:
	var e = atual()
	if not e:
		return ""
	if ativa():
		var partes: Array[String] = []
		for res_id in e.entrega.keys():
			partes.append("%s %d/%d" % [res_id, _inventario.consultar(res_id), int(e.entrega[res_id])])
		return "Encomenda: " + e.titulo + " (" + ", ".join(partes) + ") prazo " + str(prazo_restante()) + "s"
	return "Encomenda disponivel: " + e.titulo + " - " + e.descricao

func interagir() -> bool:
	var e = atual()
	if not e or not _inventario:
		return false
	if not ativa():
		_inventario.adicionar("encomenda_ativa", 1)
		var bonus_bau = 0
		var main = get_parent()
		if main:
			for c in main.get_children():
				if (c.get("building_id") != null) and c.building_id == "bau_grande" and not c.is_queued_for_deletion():
					bonus_bau += 30
		var falta_prazo = e.prazo_segundos + bonus_bau - prazo_restante()
		if falta_prazo > 0:
			_inventario.adicionar("encomenda_prazo", falta_prazo)
		emit_signal("aviso_exibido", "Encomenda aceita: " + e.descricao + " em " + str(e.prazo_segundos) + "s")
		return true
	for res_id in e.entrega.keys():
		if _inventario.consultar(res_id) < int(e.entrega[res_id]):
			emit_signal("aviso_exibido", "Encomenda: ainda falta " + res_id)
			return false
	for res_id in e.entrega.keys():
		_inventario.remover(res_id, int(e.entrega[res_id]))
	for res_id in e.recompensa.keys():
		_inventario.dropar_recompensa(res_id, int(e.recompensa[res_id]), "encomenda")
	_avancar()
	emit_signal("aviso_exibido", "Encomenda entregue: " + e.titulo + "! Recompensa paga.")
	return true

func _avancar() -> void:
	_inventario.remover("encomenda_ativa", _inventario.consultar("encomenda_ativa"))
	_inventario.remover("encomenda_prazo", prazo_restante())
	_inventario.adicionar("encomenda_indice", 1)

func _process(delta: float) -> void:
	if not ativa():
		return
	_timer += delta
	if _timer >= 1.0:
		_timer = 0.0
		avancar_prazo(1)

func avancar_prazo(segundos: int) -> void:
	if not ativa() or not _inventario:
		return
	var restante = prazo_restante() - segundos
	if restante <= 0:
		var e = atual()
		_avancar()
		emit_signal("aviso_exibido", "Encomenda vencida: " + (e.titulo if e else "") + " (sem punicao, outra chegou)")
	else:
		_inventario.remover("encomenda_prazo", segundos)
