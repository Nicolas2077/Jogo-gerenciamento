---
tags: [tecnico, cenas, scripts, inventario, existe]
---

# Cenas e Scripts — Inventário Real

> **Estado**: O que existe **hoje no código** (não planejado).  
> Caminhos relativos a `game\` (raiz do projeto Godot).

---

## Cenas (.tscn)

| Arquivo | Descrição | Nós principais |
|---------|-----------|----------------|
| `scenes/main.tscn` | Cena principal [EXISTE] | Main (Node2D) → MovementSystem, Player, Worker |

### `scenes/main.tscn` — Detalhes
```text
[gd_scene load_steps=4 format=3]

[ext_resource path="res://scripts/core/player.gd" id="1_player"]
[ext_resource path="res://scripts/systems/movimento.gd" id="2_movimento"]
[ext_resource path="res://scripts/core/worker.gd" id="3_worker"]

[node name="Main" type="Node2D"]
[node name="MovementSystem" type="Node" parent="."]
	script = ExtResource("2_movimento")
[node name="Player" type="CharacterBody2D" parent="."]
	script = ExtResource("1_player")
	position = Vector2(640, 360)
	collision_layer = 1
	collision_mask = 1
	[node name="Sprite2D" type="Sprite2D" parent="Player"]
		modulate = Color(0.2, 0.6, 1, 1)  # Azul
	[node name="CollisionShape2D" type="CollisionShape2D" parent="Player"]
		shape = SubResource("RectangleShape2D_1")  # 16x16
[node name="Worker" type="CharacterBody2D" parent="."]
	script = ExtResource("3_worker")
	position = Vector2(400, 300)
	collision_layer = 1
	collision_mask = 1
	[node name="Sprite2D" type="Sprite2D" parent="Worker"]
		modulate = Color(1, 0.6, 0.2, 1)  # Laranja
	[node name="CollisionShape2D" type="CollisionShape2D" parent="Worker"]
		shape = SubResource("RectangleShape2D_1")
```

---

## Scripts Core (`scripts/core/`)

| Arquivo | Classe | Responsabilidade | Estado |
|---------|--------|------------------|--------|
| `player.gd` | `Player extends CharacterBody2D` | Movimento WASD direto (speed 300) | [EXISTE] |
| `worker.gd` | `Worker extends CharacterBody2D` | Clique → MovementSystem.ir_para, sinais chegou/travado, speed 200 | [EXISTE] |

### `scripts/core/player.gd` (completo)
```gdscript
extends CharacterBody2D

@export var speed: float = 300.0

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * speed
	move_and_slide()
```

### `scripts/core/worker.gd` (completo)
```gdscript
extends CharacterBody2D

@export var speed: float = 200.0

var _movement_system: Node

func _ready() -> void:
	_movement_system = get_node("/root/Main/MovementSystem")
	_movement_system.chegou.connect(_on_chegou)
	_movement_system.travado.connect(_on_travado)

func get_speed() -> float:
	return speed

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var destino = get_viewport().get_mouse_position()
		_movement_system.ir_para(self, destino)

func _on_chegou(alvo: Node2D) -> void:
	if alvo == self:
		print("Worker chegou ao destino")

func _on_travado(alvo: Node2D) -> void:
	if alvo == self:
		print("Worker travado")
```

---

## Scripts Systems (`scripts/systems/`)

| Arquivo | Classe | Responsabilidade | Estado |
|---------|--------|------------------|--------|
| `movimento.gd` | `MovementSystem extends Node` | Sistema único: ir_para, sinais, separação, travado, virada suave | [EXISTE] |

### `scripts/systems/movimento.gd` — API Principal
```gdscript
extends Node

signal chegou(alvo: Node2D)
signal travado(alvo: Node2D)

# Constantes
const STUCK_TIME: float = 2.0
const STUCK_THRESHOLD: float = 5.0
const SEPARATION_RADIUS: float = 40.0
const SEPARATION_STRENGTH: float = 100.0
const TURN_SPEED: float = 8.0

# Público
func ir_para(alvo: Node2D, destino: Vector2, modo: int = 0) -> void
func parar(alvo: Node2D) -> void

# Interno (resumo)
func _physics_process(delta): ...  # Loop de movimento para cada alvo
func _get_speed(alvo): ...         # Tenta get_speed(), meta "speed", default 300
func _calcular_separacao(alvo): ... # Repulsão entre _moving_nodes
func _virar_suave(alvo, dir, delta): ... # Interpola rotation
func _verificar_travado(alvo, data, delta): ... # 2s sem mover > 5px
```

---

## Testes (`tests/`)

| Arquivo | Tipo | O que testa | Estado |
|---------|------|-------------|--------|
| `test_main.gd` | SceneTree headless | Cena carrega, Player existe, tem `_physics_process` | [EXISTE] |
| `test_movimento.gd` | SceneTree headless | 4 testes: chegada, parar, travado, separação | [EXISTE] |

### `tests/test_main.gd` (resumo)
- Carrega `res://scenes/main.tscn`
- Instancia, adiciona à raiz
- Verifica: Player existe, tem `_physics_process`
- `quit(0)` se OK, `quit(1)` + `push_error` se falha

### `tests/test_movimento.gd` (resumo)
- Instancia Main, pega MovementSystem e Worker
- Conecta sinais `chegou`/`travado`
- **Teste 1**: Worker (100,100) → (200,100) → chegou emitido, dist < 15
- **Teste 2**: `parar()` durante movimento → não emite chegou
- **Teste 3**: Nodo speed 0 → (500,100) → travado emitido ~3s
- **Teste 4**: 2 alvos mesmo destino → separados > 20px
- Todos passam → `=== TODOS OS TESTES PASSARAM ===` + `quit(0)`

---

## Project Config (`project.godot`)

```ini
config/name="Gerenciamento Nova Lands"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.8")
config/icon="res://assets/icon.svg"

# Input map
move_left:  A, Left
move_right: D, Right
move_up:    W, Up
move_down:  S, Down

# Rendering
renderer/rendering_method="gl_compatibility"
```

---

## Assets

| Arquivo | Uso |
|---------|-----|
| `assets/icon.svg` | Ícone do jogo (config/icon) |

---

## O que NÃO existe ainda [PLANEJADO]

- `scripts/core/building.gd`
- `scripts/core/resource_node.gd`
- `scripts/core/item_drop.gd`
- `scripts/systems/coleta.gd`
- `scripts/systems/inventario.gd`
- `scripts/systems/construcao.gd`
- `scripts/systems/worker_ai.gd`
- `scripts/systems/save_system.gd`
- `scripts/systems/tech_tree.gd`
- `scripts/systems/economia.gd`
- `scripts/data/items.tres`
- `scripts/data/recipes.tres`
- `scripts/data/buildings.tres`
- `scripts/data/technologies.tres`
- `scripts/data/tools.tres`
- `scripts/data/worker_types.tres`
- `scripts/data/resource_nodes.tres`
- `scenes/ui/` (HUD, Inventário, TechTree, BuildMenu)
- `scenes/entities/` (Player.tscn, Worker.tscn, Building.tscn, ResourceNode.tscn)
- `tests/test_coleta.gd`
- `tests/test_inventario.gd`
- `tests/test_save.gd`
- `tests/test_worker_ai.gd`

---

## Links

- [[03 - Técnico/Estrutura de pastas|Estrutura de pastas]] (organização)
- [[02 - Mecânicas e Sistemas/Movimento|Movimento]] (detalhes do sistema [EXISTE])
- [[03 - Técnico/Testes|Testes]] (como rodar)
- [[03 - Técnico/Como rodar|Como rodar]] (comandos)