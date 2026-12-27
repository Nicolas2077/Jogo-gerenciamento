extends Node
class_name FerramentaSystem

signal aviso_exibido(msg: String)

var _inventario
var definicoes: Dictionary = {}

func _init() -> void:
	_carregar_definicoes()

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
	# Carrega definicoes das ferramentas a partir dos .tres (dados fora do codigo)
func _carregar_definicoes() -> void:
	for id_ferramenta in ["machadinha", "picareta", "espada", "machado_ouro", "picareta_cristal"]:
		var def = load("res://scripts/data/" + id_ferramenta + ".tres")
		if def:
			definicoes[def.id] = def

# Retorna true se o jogador ja possui a ferramenta (guardada no inventario como item qtd 1)
func tem(tool_id: String) -> bool:
	if not _inventario:
		return false
	return _inventario.consultar(tool_id) > 0

# Multiplicador do tempo de coleta para o recurso dado (1.0 = sem bonus)
# Se tem a ferramenta que afeta esse recurso, reduz o tempo (ex: 0.5 = 50% mais rapido)
func bonus_multiplicador(recurso_id: String) -> float:
	var mult = 1.0
	for def in definicoes.values():
		if def.tipo_recurso_afetado == recurso_id and tem(def.id):
			mult = minf(mult, 1.0 - def.bonus_velocidade)
	return mult

# Retorna o dicionario de custo da ferramenta (ou vazio se nao existir)
func custo_de(tool_id: String) -> Dictionary:
	var def = definicoes.get(tool_id)
	return def.custo if def else {}

# Retorna true se pode comprar (nao tem ainda e tem recursos suficientes)
func pode_comprar(tool_id: String) -> bool:
	if tem(tool_id):
		return false
	var def = definicoes.get(tool_id)
	if not def or not _inventario:
		return false
	if def.requer_construcao != "":
		var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
		if not construcao or not construcao.tem_construcao(def.requer_construcao):
			return false
	var custo = def.custo
	for res_id in custo.keys():
		if _inventario.consultar(res_id) < custo[res_id]:
			return false
	return true

# Compra a ferramenta: desconta recursos e marca como comprada no inventario
func comprar(tool_id: String) -> bool:
	if not _inventario:
		return false
	if tem(tool_id):
		push_warning("Ja possui " + tool_id)
		aviso_exibido.emit("Ja possui " + tool_id)
		return false
	var def = definicoes.get(tool_id)
	if not def:
		return false
	var custo = def.custo
	for res_id in custo.keys():
		var qtd_necessaria = custo[res_id]
		var qtd_tem = _inventario.consultar(res_id)
		if qtd_tem < qtd_necessaria:
			push_warning("Recursos insuficientes para " + def.nome)
			aviso_exibido.emit("Recursos insuficientes para " + def.nome)
			return false
	# Desconta os recursos do custo
	for res_id in custo.keys():
		_inventario.remover(res_id, custo[res_id])
	# Marca a ferramenta como comprada (item com qtd 1 no inventario, salvo automaticamente)
	_inventario.dropar_recompensa(tool_id, 1, "ferramenta")
	push_warning("Comprou " + def.nome + "!")
	aviso_exibido.emit("Comprou " + def.nome + "!")
	return true
