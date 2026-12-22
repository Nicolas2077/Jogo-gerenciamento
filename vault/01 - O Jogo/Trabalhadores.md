---
tags: [jogo, trabalhadores, workers, design, existe-parcial]
---

# Trabalhadores

> **Estado**: Worker de teste [EXISTE] — clica para mover. Sistema de automação/tarefas [PLANEJADO].

---

## Worker atual (teste) [EXISTE]

**Arquivo**: `scripts/core/worker.gd`  
**Cena**: `scenes/main.tscn` → Node "Worker" (CharacterBody2D, sprite laranja)

### Comportamento atual
- **Clique esquerdo** no mundo → `MovementSystem.ir_para(self, mouse_position)`
- **Speed**: 200 px/s (via `get_speed()`)
- **Sinais conectados no `_ready`**:
  - `chegou` → `_on_chegou` (log "Worker chegou ao destino")
  - `travado` → `_on_travado` (log "Worker travado")
- **Separação**: Respeita outros workers/player via MovementSystem
- **Virada suave**: Rotação interpola para direção do movimento

### Código relevante
```gdscript
# worker.gd - trecho
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var destino = get_viewport().get_mouse_position()
		_movement_system.ir_para(self, destino)
```

---

## O que vem depois [PLANEJADO]

### 1. Worker como entidade de automação (não controle direto)
- Player **não controla** worker diretamente
- Player **atribui tarefas** via UI ou clique em alvo + menu
- Worker executa **loop de tarefa** até acabar ou ser cancelado

### 2. Máquina de estados do Worker
```
OCIOSO → INDO_COLETAR → COLETANDO → INDO_ENTREGAR → ENTREGANDO → OCIOSO
                ↑                                        │
                └──────── CANCELADO / SEM RECURSO ───────┘
```

### 3. Tipos de tarefa [PLANEJADO]
| Tarefa | Descrição | Alvo |
|--------|-----------|------|
| `collect` | Ir até nó de recurso, coletar, levar ao depósito | ResourceNode + Storage |
| `transport` | Pegar item no armazenamento A, levar ao B | Storage + Storage |
| `operate` | Operar máquina (forno, serralharia) | Building |
| `build` | Levar materiais para canteiro, construir | ConstructionSite |
| `idle` | Ficar parado / vaguear perto da base | — |

### 4. Fila de tarefas [PLANEJADO]
- Cada worker tem `Array[Task]` — FIFO
- Player pode: adicionar, remover, reordenar, priorizar
- Worker pega próxima ao terminar atual

### 5. Especializações futuras [PLANEJADO]
| Tipo | Speed | Capacidade | Habilidade |
|------|-------|------------|------------|
| Básico | 200 | 10 | — |
| Rápido | 300 | 8 | Coleta 2x |
| Forte | 150 | 20 | Carrega pesado |
| Operador | 100 | 5 | Opera máquinas 2x |

### 6. Necessidades do Worker [PLANEJADO]
- Comida/energia (consome do estoque)
- Descanso (volta à barraca)
- Felicidade → eficiência
- Level/XP → desbloqueia especialização

---

## Integração com sistemas existentes

| Sistema | Como worker usa |
|---------|-----------------|
| **MovementSystem** [EXISTE] | `ir_para()`, sinais `chegou`/`travado`, separação, virada suave |
| **Coleta** [PLANEJADO] | Worker interage com ResourceNode → ganha item no inventário interno |
| **Inventário** [PLANEJADO] | Worker tem inventário próprio (slots limitados) |
| **Construções** [PLANEJADO] | Worker entrega/retira de Storage, opera Building |
| **Save/Load** [PLANEJADO] | Estado do worker (pos, tarefa, inventário, fila) serializado |

---

## Dados do Worker (fora do código)

Ver [[Arquitetura|03 - Técnico/Arquitetura]].

```gdscript
@resource("worker_type")
class_name WorkerType extends Resource
@export var id: String
@export var nome: String
@export var speed: float
@export var capacidade_inventario: int
@export var especializacao: String  # "general", "miner", "hauler", "operator"
@export var custo_contratacao: Dictionary  # {"food": 10, "wood": 5}
@export var tech_requerida: String
```

---

## Links

- [[01 - O Jogo/Visão geral|Visão geral]]
- [[02 - Mecânicas e Sistemas/Movimento|Movimento]] (sistema base [EXISTE])
- [[02 - Mecânicas e Sistemas/Coleta|Coleta]] (próxima interação)
- [[02 - Mecânicas e Sistemas/Inventário|Inventário]]
- [[01 - O Jogo/Construções|Construções]] (workers operam/entregam)
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)