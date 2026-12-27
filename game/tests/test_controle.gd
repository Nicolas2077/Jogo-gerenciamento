#!/usr/bin/env -S godot --headless --script
@tool
extends SceneTree

## Suporte a controle: acoes existem com eventos joypad no formato
## correto, analogo move, botoes agem e menu navega por foco.

var _main
var _player
var _hud
var _stage: int = 0
var _timer: float = 0.0
var _pos_antes: Vector2

func _initialize():
	print("=== Testes de Controle (Gamepad) ===")
	_main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(_main)
	_player = _main.get_node("Player")
	_hud = _main.get_node("HUD")
	_stage = 1

func _process(delta: float) -> bool:
	_timer += delta
	match _stage:
		1:
			if _timer < 0.5:
				return false
			for acao in ["coletar_atacar", "interagir", "abrir_construcao", "confirmar", "cancelar", "trocar_equipamento"]:
				if not InputMap.has_action(acao):
					print("FAIL: acao de controle ausente: " + acao)
					quit(1)
					return true
				var tem_joypad = false
				for evento in InputMap.action_get_events(acao):
					if evento is InputEventJoypadButton:
						tem_joypad = true
				if not tem_joypad:
					print("FAIL: acao sem botao de controle: " + acao)
					quit(1)
					return true
			var tem_analogico = false
			for evento in InputMap.action_get_events("move_right"):
				if evento is InputEventJoypadMotion:
					tem_analogico = true
			if not tem_analogico:
				print("FAIL: analogo esquerdo nao mapeado no movimento")
				quit(1)
				return true
			print("PASS: Teste 1 - Acoes de controle com joypad e analogo no project.godot")
			_pos_antes = _player.global_position
			Input.action_press("move_right")
			_stage = 2
			_timer = 0.0
		2:
			if _timer < 0.8:
				return false
			Input.action_release("move_right")
			if _player.global_position.x <= _pos_antes.x + 20.0:
				print("FAIL: movimento por acao (analogo/WASD) nao andou")
				quit(1)
				return true
			print("PASS: Teste 2 - Analogo/WASD move o Espirito")
			# Y abre construcao e foca o primeiro botao; foco navega.
			var evento = InputEventAction.new()
			evento.action = "abrir_construcao"
			evento.pressed = true
			_hud._unhandled_input(evento)
			_stage = 3
			_timer = 0.0
		3:
			if _timer < 0.4:
				return false
			var foco = get_root().gui_get_focus_owner()
			if foco == null:
				print("FAIL: menu de construcao sem foco para navegar no controle")
				quit(1)
				return true
			print("PASS: Teste 3 - Y abre construcao com foco visivel em " + foco.name)
			print("=== TODOS OS TESTES DE CONTROLE PASSARAM ===")
			quit(0)
			return true
	return false
