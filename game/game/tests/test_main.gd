@tool
extends SceneTree

var _frames_espera: int = 5 # aguarda o registro de classes do projeto concluir

func _initialize():
	print("=== Testes de Regressão WASD / Player ===")

func _process(delta: float) -> bool:
	if _frames_espera > 0:
		_frames_espera -= 1
		return false

	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena main.tscn")
		quit(1)

	var main = scene.instantiate()
	if not main:
		push_error("Falha ao instanciar cena principal")
		quit(1)
	var player = main.get_node("Player")
	if not player:
		push_error("Player não encontrado na cena")
		quit(1)
	if not player.has_method("_physics_process"):
		push_error("Player não tem _physics_process")
		quit(1)

	print("TESTE PASSOU: Cena carrega, Player existe, script anexado")
	quit(0)
	return false
