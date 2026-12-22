---
tags: [sistema, movimento, existe, tecnico]
---

# Movimento

> **Estado**: [EXISTE] — Sistema completo, testado, em uso por Player (indireto) e Worker.

---

## Visão geral

Sistema **único** de movimento para todas as entidades (Player, Workers, futuros NPCs, inimigos).
- Comando: `ir_para(alvo, destino, modo)`
- Chegada avisada por **sinais**: `chegou`, `travado`
- Caminho recalculado a cada frame (movimento direto, sem A* ainda)
- Detector de travado (parado > 2s sem progresso > 5px)
- Separação entre personagens (evita sobreposição)
- Virada suave (interpolação de rotação)

---

## Arquivos

| Arquivo | Responsabilidade |
|---------|------------------|
| `scripts/systems/movimento.gd` | Sistema central (Node autoload-style na cena) |
| `scripts/core/worker.gd` | Usa MovementSystem via clique |
| `scripts/core/player.gd` | **Não usa** — movimento direto WASD (futuro: unificar) |
| `tests/test_movimento.gd` | 4 testes automatizados |
| `scenes/main.tscn` | Instancia MovementSystem como filho de Main |

---

## API Pública (`movimento.gd`)

### Sinais
```gdscript
signal chegou(alvo: Node2D)      # Emitido quando alvo chega ao destino (dist < 10px)
signal travado(alvo: Node2D)     # Emitido quando alvo travado (2s sem mover > 5px)
```

### Métodos
```gdscript
func ir_para(alvo: Node2D, destino: Vector2, modo: int = 0) -> void
	# Inicia movimento do alvo até destino
	# modo: 0 = padrão (futuro: 1 = pathfinding, 2 = fugir, etc.)
	# Valida: is_instance_valid(alvo)
	# Registra em _targets e _moving_nodes

func parar(alvo: Node2D) -> void
	# Para movimento do alvo, remove de _targets e _moving_nodes
	# Não emite 'chegou'
```

### Constantes (ajustáveis)
```gdscript
const STUCK_TIME: float = 2.0        # Tempo sem progresso para considerar travado
const STUCK_THRESHOLD: float = 5.0   # Pixels mínimos de movimento por frame
const SEPARATION_RADIUS: float = 40.0  # Raio de detecção de outros
const SEPARATION_STRENGTH: float = 100.0  # Força de repulsão
const TURN_SPEED: float = 8.0        # Velocidade de rotação (rad/s)
```

---

## Fluxo interno (_physics_process)

```
_physics_process(delta)
│
├─ Para cada alvo em _moving_nodes:
│   ├─ Valida instância (se inválido → remove)
│   ├─ Calcula distância ao destino
│   │   └─ Se < 10px e não emitiu 'chegou':
│   │       ├─ Marca chegou_emitido = true
│   │       ├─ Emite sinal 'chegou'
│   │       └─ Chama parar(alvo)
│   │
│   ├─ Direção = (destino - pos).normalized()
│   │
│   ├─ Separação = _calcular_separacao(alvo)
│   │   └─ Soma vetores de repulsão de outros em _moving_nodes
│   │       dentro de SEPARATION_RADIUS
│   │   └─ Direção final = (direcao + separacao).normalized()
│   │
│   ├─ Speed = _get_speed(alvo)
│   │   └─ Tenta: alvo.get_speed() → meta "speed" → default 300
│   │
│   ├─ alvo.velocity = direcao * speed
│   │   alvo.move_and_slide()
│   │
│   ├─ _virar_suave(alvo, direcao, delta)
│   │   └─ Interpola rotation para angle(direcao) com TURN_SPEED
│   │
│   └─ _verificar_travado(alvo, data, delta)
│       ├─ dist_moved = distância da última posição
│       ├─ Se < STUCK_THRESHOLD: stuck_timer += delta
│       │   └─ Se >= STUCK_TIME: emite 'travado', para
│       └─ Senão: reseta timer, atualiza last_pos
```

---

## Speed dinâmico (`_get_speed`)

```gdscript
func _get_speed(alvo: Node2D) -> float:
	if alvo.has_method("get_speed"):
		return alvo.get_speed()          # Worker usa isso (retorna 200)
	elif alvo is CharacterBody2D and alvo.has_meta("speed"):
		return alvo.get_meta("speed")    # Para nodos sem script (teste travado)
	else:
		return 300.0                     # Default
```

---

## Separação (`_calcular_separacao`)

- Para cada outro em `_moving_nodes` (exceto self):
  - Vetor diferença = `self.pos - outro.pos`
  - Se distância > 0 e < `SEPARATION_RADIUS`:
    - Adiciona `diff.normalized() * (RADIUS - dist)` ao vetor de separação
- Média ponderada × `SEPARATION_STRENGTH`
- Evita empilhamento, mantém ~40px entre characters

---

## Virada suave (`_virar_suave`)

```gdscript
var target_angle = direcao.angle()
var current_angle = alvo.rotation
var diff = wrapf(target_angle - current_angle, -PI, PI)
alvo.rotation = current_angle + diff * TURN_SPEED * delta
```
- `wrapf` mantém diferença em [-PI, PI] → rotação pelo caminho mais curto
- `TURN_SPEED = 8` → ~720°/s, suave mas responsivo

---

## Detecção de travado (`_verificar_travado`)

- Compara posição atual com `last_pos` (salva a cada frame que moveu > 5px)
- Se moveu < 5px por frame por 2s acumulados → `travado`
- Útil para: obstáculos não previstos, speed 0, bugs de pathfinding futuro

---

## Testes [EXISTE]

**Arquivo**: `tests/test_movimento.gd`  
**Execução**: `godot --headless --script res://tests/test_movimento.gd`

| Teste | O que verifica | Critério de passa |
|-------|----------------|-------------------|
| 1. Chegada | Worker vai de (100,100) → (200,100) | Dist < 15px, 1 sinal 'chegou' |
| 2. Parar | `parar()` durante movimento | Não emite 'chegou' |
| 3. Travado | Nodo com speed 0 vai → (500,100) | 'travado' emitido ~2-3s depois |
| 4. Separação | 2 alvos mesmo destino (300,100) | Distância final > 20px |

**Resultado esperado**: `=== TODOS OS TESTES PASSARAM ===` + exit code 0

---

## Integração Worker [EXISTE]

```gdscript
# worker.gd
func _ready() -> void:
	_movement_system = get_node("/root/Main/MovementSystem")
	_movement_system.chegou.connect(_on_chegou)
	_movement_system.travado.connect(_on_travado)

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var destino = get_viewport().get_mouse_position()
		_movement_system.ir_para(self, destino)

func get_speed() -> float:
	return speed  # 200.0
```

---

## Player [EXISTE - NÃO USA MovementSystem]

```gdscript
# player.gd - movimento direto WASD
func _physics_process(delta):
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * speed
	move_and_slide()
```
> **Nota**: Futuro — unificar Player no MovementSystem (modo "player_controlled")

---

## Próximos passos [PLANEJADO]

1. **Pathfinding A*** (TileMap/NavigationServer2D) — modo 1 em `ir_para`
2. **Unificar Player** — Player usa `ir_para` com modo especial (input contínuo)
3. **Obstáculos dinâmicos** — Recalcular rota quando prédio colocado
4. **Formações** — Mover grupo mantendo formação relativa

---

## Links

- [[03 - Técnico/Cenas e scripts|Cenas e scripts]] (arquivos reais)
- [[03 - Técnico/Testes|Testes]] (como rodar)
- [[01 - O Jogo/Trabalhadores|Trabalhadores]] (usa este sistema)
- [[02 - Mecânicas e Sistemas/Coleta|Coleta]] (próximo sistema que usará movimento)