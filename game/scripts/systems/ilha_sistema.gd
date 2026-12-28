extends Node
class_name IlhaSystem

## Mundo em anel: Clareira principal no centro e os bosques em
## volta dela, cada um separado por agua, com ponte radial saindo
## da principal. Desbloqueio em ordem (Ferro, Cristal, Gelado,
## Cinzas, Coracao, Amanhecer) pelo custo de cada ponte. O sexto
## lugar do anel (nordeste) e o Bosque do Amanhecer.
## Sem a ponte, a agua e parede; com ela, abre a passagem radial.

const CENTRO := Vector2(1920, 1920)
const MAPA_LARGURA := 3840.0
const MAPA_ALTURA := 3840.0
const PONTES := ["ponte", "ponte2", "ponte3", "ponte4", "ponte5", "ponte6"]
const NOMES_ILHAS := ["Clareira", "Bosque do Ferro", "Bosque do Cristal", "Bosque Gelado", "Bosque das Cinzas", "Coracao da Floresta", "Bosque do Amanhecer"]
# Centros: principal no meio; anel a 1280px, a cada 60 graus.
const CENTROS := [
	Vector2(1920, 1920),   # Clareira (principal)
	Vector2(3200, 1920),   # Ferro, leste
	Vector2(2560, 3028),   # Cristal, sudeste
	Vector2(1280, 3028),   # Gelado, sudoeste
	Vector2(640, 1920),    # Cinzas, oeste
	Vector2(1280, 812),    # Coracao, noroeste
	Vector2(2560, 812),    # Amanhecer, nordeste
]
const CENTRO_FUTURA := Vector2(2560, 812)  # nordeste: Bosque do Amanhecer
const RAIOS := [600.0, 500.0, 500.0, 500.0, 500.0, 500.0, 500.0]
const PONTE_CENTRO := Vector2(2610, 1920)
const PONTE2_CENTRO := Vector2(2265, 2517)
# Compatibilidade com codigo antigo (faixas nao existem mais).
const FAIXAS: Array = []

var _paredes: Array[StaticBody2D] = []
var _estado_pontes: String = ""
var _timer: float = 0.0

static func centro_ilha(indice: int) -> Vector2:
	return CENTROS[clampi(indice, 0, CENTROS.size() - 1)]

static func raio_ilha(indice: int) -> float:
	return RAIOS[clampi(indice, 0, RAIOS.size() - 1)]

static func direcao_ilha(indice: int) -> Vector2:
	if indice <= 0:
		return Vector2.RIGHT
	return (centro_ilha(indice) - CENTRO).normalized()

## Indice da ilha onde a posicao esta; -1 = agua/ponte.
static func lado(pos: Vector2) -> int:
	var melhor = -1
	var melhor_dist = INF
	for i in CENTROS.size():
		var d = pos.distance_to(CENTROS[i])
		if d <= RAIOS[i] and d < melhor_dist:
			melhor = i
			melhor_dist = d
	return melhor

static func nome_ilha(indice: int) -> String:
	return NOMES_ILHAS[clampi(indice, 0, NOMES_ILHAS.size() - 1)]

static func centro_ponte(building_id: String) -> Vector2:
	var i = PONTES.find(building_id)
	if i < 0:
		i = 0
	# Meio da agua entre a borda da Clareira e a borda do bosque.
	return CENTRO + direcao_ilha(i + 1) * 690.0

static func angulo_ponte(building_id: String) -> float:
	var i = PONTES.find(building_id)
	if i < 0:
		i = 0
	return direcao_ilha(i + 1).angle()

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

static func _ponte_ligada(pontes: Array, ilha: int) -> bool:
	# ilha 1..5 ligada a Clareira pela ponte ilha-1
	return ilha >= 1 and ilha - 1 < pontes.size() and bool(pontes[ilha - 1])

static func alcancavel(origem: Vector2, destino: Vector2, main: Node) -> bool:
	var lo = lado(origem)
	var ld = lado(destino)
	if lo < 0 or ld < 0 or lo == ld:
		return true
	var estado = pontes_estado(main)
	if lo == 0:
		return _ponte_ligada(estado, ld)
	if ld == 0:
		return _ponte_ligada(estado, lo)
	return _ponte_ligada(estado, lo) and _ponte_ligada(estado, ld)

static func rota(origem: Vector2, destino: Vector2, com_ponte: bool, com_ponte2: bool = false) -> Array[Vector2]:
	return rota_com_pontes(origem, destino, [com_ponte, com_ponte2, false, false, false, false])

## Rota pelo anel: bosque -> ponte radial -> Clareira -> ponte -> bosque.
static func rota_com_pontes(origem: Vector2, destino: Vector2, pontes: Array) -> Array[Vector2]:
	var pontos: Array[Vector2] = []
	var lo = lado(origem)
	var ld = lado(destino)
	if lo < 0 or ld < 0 or lo == ld:
		pontos.append(destino)
		return pontos
	# Sai da ilha de origem em direcao a Clareira (se for bosque).
	if lo > 0:
		if not _ponte_ligada(pontes, lo):
			pontos.append(centro_ilha(lo) - direcao_ilha(lo) * 430.0)
			return pontos
		pontos.append(centro_ilha(lo) - direcao_ilha(lo) * 430.0)
		pontos.append(centro_ponte(PONTES[lo - 1]))
		pontos.append(CENTRO + direcao_ilha(lo) * 530.0)
	# Entra no bosque de destino saindo da Clareira.
	if ld > 0:
		if not _ponte_ligada(pontes, ld):
			pontos.append(CENTRO + direcao_ilha(ld) * 530.0)
			return pontos
		pontos.append(CENTRO + direcao_ilha(ld) * 530.0)
		pontos.append(centro_ponte(PONTES[ld - 1]))
		pontos.append(centro_ilha(ld) - direcao_ilha(ld) * 430.0)
	pontos.append(destino)
	return pontos

## Converte posicao do mapa antigo em faixa (7680x720) para o anel,
## para save antigo nao nascer dentro da agua.
static func converter_posicao_antiga(pos: Vector2) -> Vector2:
	if lado(pos) >= 0:
		return pos
	if pos.y > 760.0:
		return CENTRO
	var centros_antigos = [640.0, 2000.0, 3300.0, 4576.0, 5856.0, 7136.0]
	var ilha = 0
	for i in centros_antigos.size():
		if pos.x >= centros_antigos[i] - 640.0:
			ilha = i
	var desloc = Vector2((pos.x - centros_antigos[ilha]) * 0.62, (pos.y - 360.0) * 0.9)
	var limite = raio_ilha(ilha) - 70.0
	if desloc.length() > limite:
		desloc = desloc.normalized() * limite
	return centro_ilha(ilha) + desloc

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

## Paredes de agua: anel de segmentos em volta de cada ilha, com
## abertura so onde a ponte radial esta construida.
func _atualizar_paredes() -> void:
	for p in _paredes:
		if is_instance_valid(p):
			p.queue_free()
	_paredes.clear()
	_estado_pontes = _estado_atual()
	var estado = pontes_estado(get_parent())
	for i in CENTROS.size():
		_parede_da_ilha(i, estado)

func _parede_da_ilha(indice: int, estado: Array) -> void:
	var centro = CENTROS[indice]
	var raio = RAIOS[indice]
	# Direcoes com abertura (ponte construida).
	var aberturas: Array[float] = []
	if indice == 0:
		for j in PONTES.size():
			if bool(estado[j]):
				aberturas.append(direcao_ilha(j + 1).angle())
	elif bool(estado[indice - 1]):
		aberturas.append((-direcao_ilha(indice)).angle())
	var segmentos = 40
	for s in segmentos:
		var angulo = TAU * float(s) / float(segmentos)
		var aberta = false
		for ab in aberturas:
			if absf(angle_difference(angulo, ab)) < deg_to_rad(10.0):
				aberta = true
		if aberta:
			continue
		var dir = Vector2.from_angle(angulo)
		var pos = centro + dir * (raio + 34.0)
		var comprimento = 2.0 * (raio + 34.0) * sin(PI / float(segmentos)) + 8.0
		_criar_parede(pos, Vector2(comprimento, 68.0), angulo + PI / 2.0)

func _criar_parede(centro: Vector2, tamanho: Vector2, rotacao: float = 0.0) -> void:
	var parede = StaticBody2D.new()
	parede.name = "ParedeAgua"
	parede.global_position = centro
	parede.rotation = rotacao
	var col = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = tamanho
	col.shape = rect
	parede.add_child(col)
	add_child(parede)
	_paredes.append(parede)
