extends BuildingNode
class_name Fazenda

## Tempo (segundos) para passar de um estagio para o próximo. Vem dos dados.
@export var tempo_crescimento: float = 12.0

## Quantidade de comida produzida por colheita.
@export var comida_por_colheita: int = 1

## Estagio atual: 0=terra, 1=broto, 2=crescida, 3=pronta
var _estagio: int = 0
var _timer_crescimento: float = 0.0

const ESTAGIO_PRONTO := 3
const NOMES_ESTAGIOS := ["terra", "broto", "crescida", "pronta"]

func _ready() -> void:
    _estagio = 0
    _timer_crescimento = 0.0
    _atualizar_visual()

func _process(delta: float) -> void:
    if _estagio < ESTAGIO_PRONTO:
        _timer_crescimento += delta
        if _timer_crescimento >= tempo_crescimento:
            _timer_crescimento = 0.0
            _estagio += 1
            _atualizar_visual()

## Colhe a fazenda se estiver pronta. Retorna quantidade de comida produzida.
func colher() -> int:
    if _estagio == ESTAGIO_PRONTO:
        _estagio = 0
        _timer_crescimento = 0.0
        _atualizar_visual()
        return comida_por_colheita
    return 0

## Retorna true se a fazenda esta pronta para colheita.
func esta_pronta() -> bool:
    return _estagio == ESTAGIO_PRONTO

## Retorna o nome do estagio atual.
func nome_estagio() -> String:
    return NOMES_ESTAGIOS[_estagio]

func _atualizar_visual() -> void:
    # A cor do visual muda conforme o estagio: cinza(terra) -> verde claro(broto) -> verde(crescida) -> verde escuro(pronta)
    var vis = get_node_or_null("BuildingVisual")
    if vis and vis.has_method("set_modulate"):
        var cor = Color.WHITE
        match _estagio:
            0: cor = Color(0.5, 0.5, 0.5, 1)      # terra
            1: cor = Color(0.6, 0.9, 0.4, 1)      # broto
            2: cor = Color(0.4, 0.8, 0.2, 1)      # crescida
            3: cor = Color(0.2, 0.6, 0.1, 1)      # pronta
        vis.set_modulate(cor)
