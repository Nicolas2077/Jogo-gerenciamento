extends Resource
class_name EspiritoDefinition

## O personagem e um Espirito da Floresta: a chama interna dele
## respira Essencia. Longe da base o Folego desce; perto da
## Base/Deposito, coletando e consumindo Essencia, recarrega.

@export var folego_maximo: float = 100.0
@export var dreno_por_segundo: float = 1.2
@export var recarga_base_por_segundo: float = 14.0
@export var raio_base: float = 280.0
@export var bonus_por_coleta: float = 4.0
@export var essencia_folego: float = 40.0  # folego por 1 Essencia consumida
@export var limiar_consumo: float = 30.0  # consome Essencia abaixo disto
@export var multiplicador_lento: float = 0.45  # velocidade sem folego
@export var dano_sem_folego_intervalo: float = 2.0  # perde 1 vida neste ritmo
