---
tags: [tecnico, arquitetura, regras, padroes]
---

# Arquitetura

> Princípios obrigatórios — **violação = refatorar antes de avançar**.

---

## 1. Um sistema, um arquivo, uma responsabilidade

| Sistema | Arquivo principal | Responsabilidade única |
|---------|-------------------|------------------------|
| Movimento | `scripts/systems/movimento.gd` | `ir_para`, sinais, separação, travado, virada |
| Coleta | `scripts/systems/coleta.gd` | [PLANEJADO] Nós de recurso, interação Player/Worker |
| Inventário | `scripts/systems/inventario.gd` | [PLANEJADO] Slots, stacks, transferência |
| Construção | `scripts/systems/construcao.gd` | [PLANEJADO] Colocação, validação, instanciação |
| Workers IA | `scripts/systems/worker_ai.gd` | [PLANEJADO] Tarefas, filas, estados |
| Save/Load | `scripts/systems/save_system.gd` | [PLANEJADO] Serialização, migração, load testado |
| Tech Tree | `scripts/systems/tech_tree.gd` | [PLANEJADO] Nós, pré-reqs, desbloqueios |
| Economia | `scripts/systems/economia.gd` | [PLANEJADO] Produção/consumo, balanço |

> **Limite**: ~600 linhas por arquivo. Passou? **Quebre em partes** (ex: `movimento_core.gd`, `movimento_separacao.gd`, `movimento_travado.gd`).

---

## 2. Dados fora do código

**NUNCA** hardcode itens, receitas, construções, tecnologias em scripts.

| Tipo de dado | Formato | Exemplo de arquivo |
|--------------|---------|-------------------|
| Itens | Resource (.tres) ou JSON | `resources/items.tres` |
| Receitas | Resource (.tres) ou JSON | `resources/recipes.tres` |
| Construções | Resource (.tres) ou JSON | `resources/buildings.tres` |
| Tecnologias | Resource (.tres) ou JSON | `resources/technologies.tres` |
| Ferramentas | Resource (.tres) ou JSON | `resources/tools.tres` |
| Workers types | Resource (.tres) | `resources/worker_types.tres` |
| Resource nodes | Resource (.tres) | `resources/resource_nodes.tres` |

**Por que Resource (.tres)?**
- Editável no Inspector do Godot
- Tipado (class_name), autocomplete
- Instanciável, referenciável em `@export`
- Versionável no Git (texto)

**Estrutura padrão de Resource**:
```gdscript
@resource("item_data")
class_name ItemData extends Resource
@export var id: String
@export var nome: String
@export var icone: Texture2D
@export var max_stack: int = 999
# ... campos específicos
```

---

## 3. Nada de sistema duplicado "de compatibilidade"

- Migrou para novo sistema → **apaga o velho**
- Não mantenha "v1" e "v2" rodando junto
- Não crie adapters/wrappers para código legado
- Se precisar migrar save: `SaveSystem._migrar_save()` (ver [[Save|02 - Mecânicas e Sistemas/Save]])

---

## 4. Separação Estado vs Movimento

- **Estado decide *pra onde*** (WorkerAI: "ir coletar madeira no nó X")
- **Movimento decide *como chegar*** (MovementSystem: pathfinding, separação, travado)
- Comunicação: **sinais** + **comando `ir_para`**
- Estado **não** mexe em `velocity`, `position`, `rotation` diretamente

---

## 5. Sinais: nome E assinatura conferidos

Antes de `connect()`:
1. Emissor tem `signal nome(param: Tipo)`?
2. Receptor tem `func nome(param: Tipo)`?
3. Tipos batem? (Node2D vs Object, String vs int)

> Ver [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]] — "Sinal inexistente"

---

## 6. Inicialização: ordem e erros no _ready

- `_ready` roda em ordem de árvore (pais → filhos)
- Erro em `_ready` de um nodo **interrompe** o resto
- Botão que não responde pode ser sintoma de erro anterior no log
- Sistemas centrais (MovementSystem, SaveSystem) → instanciar na cena principal (Main), não como autoload
- Autoload só para: config global, logger, event bus

---

## 7. Efeitos por frame (_process/_physics_process) = idempotentes

```gdscript
# ERRADO: acumula todo frame
func _process(delta):
	brilho += 0.1

# CERTO: valor desejado, aplica diferença
func _process(delta):
	var alvo = 1.0 se condicao else 0.0
	brilho = lerp(brilho, alvo, velocidade * delta)
	# Remove efeito quando condição acaba (alvo = 0)
```

---

## 8. Indentação GDScript = **TABS**

- Não espaços. Nunca misture.
- Correção de indentar = script mecânico (ex: `gdformat` ou regex), não linha a linha.

---

## 9. Documentação só vale conferida no código

- Não enfeite o vault com docs que não refletem a realidade
- Se código mudou → atualize a nota **no mesmo commit**
- Vault divergente = bug de documentação

---

## 10. Estrutura de pastas (dentro de `game\`)

```
game/
├── assets/           # Sprites, ícones, fontes, audio
├── scenes/           # .tscn (Main, UI, Building, ResourceNode, etc.)
├── scripts/
│   ├── core/         # Entidades: player.gd, worker.gd, building.gd, resource_node.gd
│   ├── systems/      # Sistemas: movimento.gd, coleta.gd, inventario.gd, save_system.gd...
│   ├── data/         # Resources: items.tres, buildings.tres, technologies.tres...
│   └── ui/           # [PLANEJADO] Componentes UI reutilizáveis
├── tests/            # test_*.gd (headless, SceneTree)
└── project.godot
```

---

## Links

- [[03 - Técnico/Estrutura de pastas|Estrutura de pastas]] (caminhos fixos)
- [[03 - Técnico/Cenas e scripts|Cenas e scripts]] (inventário real)
- [[02 - Mecânicas e Sistemas/Movimento|Movimento]] (exemplo de sistema [EXISTE])
- [[02 - Mecânicas e Sistemas/Save|Save]] (regras de JSON/load)
- [[04 - Decisões e Histórico/Lições aprendidas e armadilhas|Lições aprendidas]]