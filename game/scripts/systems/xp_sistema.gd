extends Node

## XP do Espirito: a barra fina no topo da HUD. Coletar, construir,
## completar objetivo e derrotar sombra enchem a barra; subir de
## nivel libera 1 ponto para a Arvore de Habilidades.
## Sem class_name: nada de depender do cache de classes.

signal xp_mudou(nivel: int, xp: int, necessario: int, pontos: int)
signal subiu_nivel(nivel: int, pontos: int)
signal aviso_exibido(mensagem: String)

const XP_POR_UNIDADE_COLETADA := 1
const XP_CONSTRUIR := 10
const XP_OBJETIVO := 15
const XP_SOMBRA := 8
const XP_CHEFE := 40
const RECURSOS_QUE_DAO_XP := ["wood", "stone", "comida", "ferro", "tabua",
	"cristal", "essencia", "essencia_concentrada", "gelo_eterno", "obsidiana",
	"resina", "cogumelo", "mel", "fibra", "argila", "areia", "vidro",
	"carvao", "ouro", "prata", "perola", "erva_medicinal", "semente",
	"flor_luminosa", "osso", "couro_casca", "ambar", "sal", "agua_pura"]

var nivel: int = 1
var xp: int = 0
var pontos: int = 0
var _suspenso: bool = false
var _anterior: Dictionary = {}

func xp_necessario() -> int:
	return 20 * nivel

func _ready() -> void:
	call_deferred("_conectar")

func _conectar() -> void:
	var main = get_parent()
	if not main:
		return
	var inventario = main.get_node_or_null("InventarioSystem")
	if inventario and inventario.has_signal("mudou"):
		for res_id in RECURSOS_QUE_DAO_XP:
			_anterior[res_id] = inventario.consultar(res_id)
		inventario.mudou.connect(_on_inventario_mudou)
	var construcao = main.get_node_or_null("ConstrucaoSystem")
	if construcao and construcao.has_signal("construcao_criada"):
		construcao.construcao_criada.connect(func(_id, _pos): ganhar(XP_CONSTRUIR, "construir"))
	var objetivos = main.get_node_or_null("ObjetivoSystem")
	if objetivos and objetivos.has_signal("objetivo_concluido"):
		objetivos.objetivo_concluido.connect(func(_id, _rec): ganhar(XP_OBJETIVO, "objetivo"))

func _on_inventario_mudou(item_id: String, quantidade_atual: int) -> void:
	if item_id in RECURSOS_QUE_DAO_XP:
		var antes = int(_anterior.get(item_id, 0))
		_anterior[item_id] = quantidade_atual
		if quantidade_atual > antes:
			ganhar((quantidade_atual - antes) * XP_POR_UNIDADE_COLETADA, "coletar")

func ganhar(qtd: int, _motivo: String = "") -> void:
	if _suspenso or qtd <= 0:
		return
	xp += qtd
	while xp >= xp_necessario():
		xp -= xp_necessario()
		nivel += 1
		pontos += 1
		emit_signal("subiu_nivel", nivel, pontos)
		emit_signal("aviso_exibido", "Nível " + str(nivel) + "! +1 ponto para a Árvore do Espírito.")
	emit_signal("xp_mudou", nivel, xp, xp_necessario(), pontos)

func tem_ponto() -> bool:
	return pontos > 0

func consumir_ponto() -> bool:
	if pontos <= 0:
		return false
	pontos -= 1
	emit_signal("xp_mudou", nivel, xp, xp_necessario(), pontos)
	return true

func definir_suspenso(valor: bool) -> void:
	_suspenso = valor
	if not valor:
		# Ressincroniza o retrato do inventario: carregar o save nao da XP.
		var main = get_parent()
		var inventario = main.get_node_or_null("InventarioSystem") if main else null
		if inventario:
			for res_id in RECURSOS_QUE_DAO_XP:
				_anterior[res_id] = inventario.consultar(res_id)

func salvar_estado() -> Dictionary:
	return {"nivel": nivel, "xp": xp, "pontos": pontos}

func carregar_estado(dados: Dictionary) -> void:
	nivel = maxi(1, int(dados.get("nivel", 1)))
	xp = maxi(0, int(dados.get("xp", 0)))
	pontos = maxi(0, int(dados.get("pontos", 0)))
	emit_signal("xp_mudou", nivel, xp, xp_necessario(), pontos)

func zerar() -> void:
	nivel = 1
	xp = 0
	pontos = 0
	emit_signal("xp_mudou", nivel, xp, xp_necessario(), pontos)
