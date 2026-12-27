extends Node
class_name MissoesSystem

## Missoes da Arvore Ancia: fale com ela para aceitar, fale de
## novo com a entrega pronta para receber a recompensa.
## Progresso salvo no inventario (missao_indice / missao_ativa).

var missoes: Array = []
var _inventario

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	for caminho in ["res://scripts/data/missao_comida.tres", "res://scripts/data/missao_cogumelo.tres", "res://scripts/data/missao_mel.tres", "res://scripts/data/missao_flor.tres", "res://scripts/data/missao_cristal.tres"]:
		var def = load(caminho)
		if def:
			missoes.append(def)

func indice() -> int:
	return _inventario.consultar("missao_indice") if _inventario else 0

func ativa() -> bool:
	return _inventario != null and _inventario.consultar("missao_ativa") > 0

func missao_atual():
	var i = indice()
	return missoes[i] if i < missoes.size() else null

func texto_hud() -> String:
	var m = missao_atual()
	if not m:
		return "Missoes da Arvore Ancia: concluidas"
	if ativa():
		return "Missao: " + m.descricao + " (%d/%d)" % [_inventario.consultar(m.entrega_id), m.entrega_qtd]
	return "Fale com a Arvore Ancia: " + m.titulo

func interagir() -> void:
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	var m = missao_atual()
	if not m:
		if construcao:
			construcao.emit_signal("aviso_exibido", "Arvore Ancia: voce ja fez tudo por esta floresta, pequena chama. Obrigada!")
		return
	if not ativa():
		_inventario.adicionar("missao_ativa", 1)
		if construcao:
			construcao.emit_signal("aviso_exibido", "Missao aceita: " + m.descricao)
		return
	if _inventario.consultar(m.entrega_id) < m.entrega_qtd:
		if construcao:
			construcao.emit_signal("aviso_exibido", "Arvore Ancia: ainda falta. " + m.descricao)
		return
	_inventario.remover(m.entrega_id, m.entrega_qtd)
	_inventario.remover("missao_ativa", 1)
	_inventario.adicionar("missao_indice", 1)
	for res_id in m.recompensa.keys():
		_inventario.dropar_recompensa(res_id, int(m.recompensa[res_id]), "missao")
	if construcao:
		construcao.emit_signal("aviso_exibido", "Missao concluida: " + m.titulo + "! Recompensa entregue.")
