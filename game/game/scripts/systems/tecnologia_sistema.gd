extends Node
class_name TecnologiaSystem

## Arvore de tecnologias simples: pesquisar com recursos
## desbloqueia melhorias permanentes (salvas no inventario).

signal aviso_exibido(msg: String)

var definicoes: Dictionary = {}
var _inventario
var _pesquisando_id: String = ""
var _timer_pesquisa: float = 0.0
const TEMPO_PESQUISA := 6.0

func _init() -> void:
	_carregar_definicoes()

func _ready() -> void:
	_inventario = get_node_or_null("/root/Main/InventarioSystem")
func _carregar_definicoes() -> void:
	for nome_tec in ["coleta", "defesa", "agricultura", "herbalismo", "metalurgia", "pesca_avancada", "guardioes_leves", "fogueira_viva", "cartografia", "logistica_viva", "trato_criaturas", "guarda_floresta"]:
		var def = load("res://scripts/data/tec_" + nome_tec + ".tres")
		if def:
			definicoes[def.id] = def

func pesquisada(tec_id: String) -> bool:
	return _inventario != null and _inventario.consultar("tec_" + tec_id) > 0

func custo_efetivo(tec_id: String) -> Dictionary:
	# Biblioteca da Floresta: saberes custam metade.
	var custo: Dictionary = {}
	if not definicoes.has(tec_id):
		return custo
	var construcao = get_node_or_null("/root/Main/ConstrucaoSystem")
	var metade = construcao != null and construcao.tem_construcao("biblioteca")
	for res_id in definicoes[tec_id].custo.keys():
		var qtd = int(definicoes[tec_id].custo[res_id])
		custo[res_id] = maxi(1, qtd / 2) if metade else qtd
	return custo

func pode_pesquisar(tec_id: String) -> bool:
	if _pesquisando_id != "":
		return false
	if pesquisada(tec_id) or not definicoes.has(tec_id) or not _inventario:
		return false
	var custo = custo_efetivo(tec_id)
	for res_id in custo.keys():
		if _inventario.consultar(res_id) < custo[res_id]:
			return false
	return true

func pesquisar(tec_id: String) -> bool:
	if not definicoes.has(tec_id):
		return false
	var def = definicoes[tec_id]
	if pesquisada(tec_id):
		emit_signal("aviso_exibido", def.nome + " ja pesquisada")
		return false
	if not pode_pesquisar(tec_id):
		emit_signal("aviso_exibido", "Recursos insuficientes para " + def.nome + ": " + def.descricao)
		return false
	var custo = custo_efetivo(tec_id)
	for res_id in custo.keys():
		_inventario.remover(res_id, custo[res_id])
	_pesquisando_id = tec_id
	_timer_pesquisa = 0.0
	emit_signal("aviso_exibido", "Pesquisando " + def.nome + "...")
	return true

func _process(delta: float) -> void:
	if _pesquisando_id == "":
		return
	_timer_pesquisa += delta
	if _timer_pesquisa >= TEMPO_PESQUISA:
		var tec_id = _pesquisando_id
		_pesquisando_id = ""
		_timer_pesquisa = 0.0
		if _inventario:
			_inventario.adicionar("tec_" + tec_id, 1)
		var def = definicoes.get(tec_id)
		if def:
			emit_signal("aviso_exibido", "Sabedoria aprendida: " + def.nome + " - " + def.efeito)

func avancar_pesquisa(segundos: float) -> void:
	_process(segundos)

## Progresso da pesquisa em andamento, para a barrinha.
func progresso_item() -> Dictionary:
	if _pesquisando_id == "":
		return {}
	return {"item": "tec_" + _pesquisando_id, "fracao": clampf(_timer_pesquisa / TEMPO_PESQUISA, 0.0, 1.0)}

## Bonus numerico claro do saber, para o painel mostrar numero.
func bonus_texto(tec_id: String) -> String:
	match tec_id:
		"coleta_eficiente": return "Guardioes +40% de velocidade"
		"defesa": return "Espada de Espinho +15 de dano"
		"agricultura": return "Horta +40% de velocidade de crescimento"
		"herbalismo": return "Pocoes e sopas +50% de efeito"
		"metalurgia": return "Forja e Forno 2x mais rapidos"
		"pesca_avancada": return "Pesca gera 2 Comida em vez de 1"
		"guardioes_leves": return "Guardioes +20% de velocidade"
		"fogueira_viva": return "Cada queima manual rende +1 Essencia"
		"cartografia": return "Folego drena 20% mais devagar; mochila +2 slots"
		"logistica_viva": return "Desbloqueia o Tronco Flutuante; tronco 170 -> 260 de velocidade (+53%)"
		"trato_criaturas": return "Fome das criaturas 50% mais devagar; 2 Adubos por refeicao"
		"guarda_floresta": return "Guardiao Lutador +50% de dano; reparo com metade da Essencia"
	return ""
