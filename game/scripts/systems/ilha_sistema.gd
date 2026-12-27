extends Node
class_name IlhaSystem

## Clareira + 5 bosques da floresta antiga em sequencia, separados
## por agua: Ferro, Cristal, Gelado, Cinzas, Coracao da Floresta.
## Sem a ponte da faixa, a agua e parede; com ela, abre a passagem em y=360.

const AGUA_X0 := 1280.0
const AGUA_X1 := 1472.0
const AGUA2_X0 := 2560.0
const AGUA2_X1 := 2752.0
const PONTE_CENTRO := Vector2(1376, 360)
const PONTE2_CENTRO := Vector2(2656, 360)
const PONTE_MEIA_ALTURA := 48.0
const MAPA_LARGURA := 7680.0
const MAPA_ALTURA := 720.0
const PONTES := ["ponte", "ponte2", "ponte3", "ponte4", "ponte5"]
const FAIXAS := [Vector2(1280, 1472), Vector2(2560, 2752), Vector2(3840, 4032), Vector2(5120, 5312), Vector2(6400, 6592)]
const NOMES_ILHAS := ["Clareira", "Bosque do Ferro", "Bosque do Cristal", "Bosque Gelado", "Bosque das Cinzas", "Coracao da Floresta"]

var _paredes: Array[StaticBody2D] = []
var _estado_pontes: String = ""
var _timer: float = 0.0

static func lado(pos: Vector2) -> int:
	for i in FAIXAS.size():
		if pos.x < FAIXAS[i].x:
			return i
		if pos.x < FAIXAS[i].y:
			return -1
	return FAIXAS.size()

static func nome_ilha(indice: int) -> String:
	return NOMES_ILHAS[clampi(indice, 0, NOMES_ILHAS.size() - 1)]

static func centro_ponte(building_id: String) -> Vector2:
	var i = PONTES.find(building_id)
	if i < 0:
		return PONTE_CENTRO
	return Vector2((FAIXAS[i].x + FAIXAS[i].y) / 2.0, 360.0)

static func tem_ponte(main: Node, building_id: String = "ponte") -> bool:
	if not main:
		return false
	for c in main.get_children():
		if (c.get("building_id") != null) and c.building_id == building_id and not c.is_queued_for_deletion():
			return true
	return false

static func pontes_estado(main: Node) -> Array:
	var estado: Array = []
	for id_ponte in PONTES:
		estado.append(tem_ponte(main, id_ponte))
	return estado

static func alcancavel(origem: Vector2, destino: Vector2, main: Node) -> bool:
	var lo = lado(origem)
	var ld = lado(destino)
	if lo < 0 or ld < 0 or lo == ld:
		return true
	var estado = pontes_estado(main)
	var passo = 1 if ld > lo else -1
	var atual = lo
	while atual != ld:
		var faixa_indice = atual if passo > 0 else atual - 1
		if faixa_indice < 0 or faixa_indice >= estado.size() or not estado[faixa_indice]:
			return false
		atual += passo
	return true

static func rota(origem: Vector2, destino: Vector2, com_ponte: bool, com_ponte2: bool = false) -> Array[Vector2]:
	return rota_com_pontes(origem, destino, [com_ponte, com_ponte2, false, false, false])

static func rota_com_pontes(origem: Vector2, destino: Vector2, pontes: Array) -> Array[Vector2]:
	var pontos: Array[Vector2] = []
	var lo = lado(origem)
	var ld = lado(destino)
	if lo < 0 or ld < 0 or lo == ld:
		pontos.append(destino)
		return pontos
	var passo = 1 if ld > lo else -1
	var atual = lo
	while atual != ld:
		var faixa_indice = atual if passo > 0 else atual - 1
		var faixa = FAIXAS[faixa_indice]
		var tem = faixa_indice < pontes.size() and bool(pontes[faixa_indice])
		if not tem:
			var margem_x = faixa.x - 40.0 if passo > 0 else faixa.y + 40.0
			pontos.append(Vector2(margem_x, clampf(destino.y, 64.0, MAPA_ALTURA - 64.0)))
			return pontos
		var entrada_x = faixa.x - 40.0 if passo > 0 else faixa.y + 40.0
		var saida_x = faixa.y + 40.0 if passo > 0 else faixa.x - 40.0
		pontos.append(Vector2(entrada_x, 360.0))
		pontos.append(Vector2(saida_x, 360.0))
		atual += passo
	pontos.append(destino)
	return pontos

func _ready() -> void:
	_atualizar_paredes()

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.5:
		_timer = 0.0
		if _estado_atual() != _estado_pontes:
			_atualizar_paredes()

func _estado_atual() -> String:
	var partes: Array[String] = []
	for estado in pontes_estado(get_parent()):
		partes.append(str(estado))
	return "/".join(partes)

func _atualizar_paredes() -> void:
	for p in _paredes:
		if is_instance_valid(p):
			p.queue_free()
	_paredes.clear()
	_estado_pontes = _estado_atual()
	var estado = pontes_estado(get_parent())
	for i in FAIXAS.size():
		_parede_da_faixa(i, bool(estado[i]))

func _parede_da_faixa(indice: int, com_ponte: bool) -> void:
	var faixa = FAIXAS[indice]
	var centro_x = (faixa.x + faixa.y) / 2.0
	var largura = faixa.y - faixa.x
	if com_ponte:
		var topo_h = 360.0 - PONTE_MEIA_ALTURA
		var baixo_y0 = 360.0 + PONTE_MEIA_ALTURA
		_criar_parede(Vector2(centro_x, topo_h / 2.0), Vector2(largura, topo_h))
		_criar_parede(Vector2(centro_x, (baixo_y0 + MAPA_ALTURA) / 2.0), Vector2(largura, MAPA_ALTURA - baixo_y0))
	else:
		_criar_parede(Vector2(centro_x, MAPA_ALTURA / 2.0), Vector2(largura, MAPA_ALTURA))

func _criar_parede(centro: Vector2, tamanho: Vector2) -> void:
	var parede = StaticBody2D.new()
	parede.name = "ParedeAgua"
	parede.global_position = centro
	var col = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = tamanho
	col.shape = rect
	parede.add_child(col)
	add_child(parede)
	_paredes.append(parede)
