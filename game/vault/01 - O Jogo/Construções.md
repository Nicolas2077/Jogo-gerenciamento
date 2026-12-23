---
tags: [jogo, construcoes, planejado]
---

# Construções

> **Estado**: [PLANEJADO] — Lista inicial vazia de propósito. Nenhuma construção implementada no código.

---

## Categorias planejadas

| Categoria | Exemplos | Função |
|-----------|----------|--------|
| **Extração** | Lenhador, Minerador, Bomba d'água | Produzem recursos brutos automaticamente |
| **Processamento** | Forno, Serralharia, Refinaria | Transformam bruto → processado |
| **Armazenamento** | Baú, Depósito, Silo | Guardam itens, limitam capacidade |
| **Logística** | Esteira, Transportador, Tubulação | Movem itens entre edifícios ([PLANEJADO] se terá) |
| **Energia** | Gerador a lenha, Solar, Eólica | Fornecem kW para máquinas |
| **Pesquisa** | Bancada de pesquisa, Laboratório | Geram pontos de tech / consomem itens |
| **Workers** | Barraca, Dormitório, Centro de comando | Aumentam slots de worker, gerenciam filas |
| **Defesa** | Muralha, Torreta, Armadilha | [PLANEJADO] se haverá combate |
| **Expansão** | Ponte, Barco, Portal, Radar | Desbloqueiam novas áreas |

---

## Estrutura de dados (fora do código)

Ver [[Arquitetura|03 - Técnico/Arquitetura]] — "Dados fora do código".

Arquivo sugerido: `resources/buildings.tres` ou `data/buildings.json`

```gdscript
@resource("building_data")
class_name BuildingData extends Resource
@export var id: String              # "lumbermill", "furnace"
@export var nome: String            # "Serralharia"
@export var descricao: String
@export var icone: Texture2D
@export var categoria: String       # "extraction", "processing", "storage", ...
@export var custo: Dictionary       # {"wood": 50, "stone": 20}
@export var tamanho: Vector2i       # Tiles (ex: 2x2, 3x3)
@export var producao: Dictionary    # {"plank": 2} por ciclo
@export var consumo: Dictionary     # {"wood": 4} por ciclo
@export var energia_necessaria: int # kW
@export var tempo_ciclo: float      # Segundos
@export var worker_slots: int       # Quantos workers operam
@export var tech_requerida: String  # ID da tech que desbloqueia
```

---

## Regras de colocação [PLANEJADO]

- **Grid** (tilemap 32x32) vs **Livre** — ver [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]]
- Verificar: chão válido, sem sobreposição, pré-requisitos (tech, nível base)
- Preview fantasma segue mouse, verde/vermelho = pode/não pode
- Clique confirma → gasta recursos → instancia Building na cena

---

## Edifícios iniciais (MVP sugerido)

| ID | Nome | Categoria | Custo | Produz | Tech |
|----|------|-----------|-------|--------|------|
| `stockpile` | Depósito | Armazenamento | 20 madeira | — | Inicial |
| `lumbermill` | Lenhador | Extração | 50 madeira, 10 pedra | 5 madeira/ciclo | Inicial |
| `stonecutter` | Minerador | Extração | 30 madeira, 20 pedra | 3 pedra/ciclo | Inicial |
| `furnace` | Forno | Processamento | 40 pedra, 20 madeira | Lingote (minério→barra) | "Metalurgia" |
| `research_bench` | Bancada pesquisa | Pesquisa | 30 madeira, 10 pedra | Pontos tech | Inicial |

---

## Sistema de construção no código [PLANEJADO]

- `scripts/systems/construcao.gd` — gerencia colocação, validação, instanciação
- `scripts/core/building.gd` — classe base para edifícios (produção, armazenamento, workers)
- Resources `.tres` para dados de cada building
- UI: painel lateral com categorias, filtro por tech desbloqueada

---

## Links

- [[01 - O Jogo/Visão geral|Visão geral]]
- [[01 - O Jogo/Recursos|Recursos]]
- [[01 - O Jogo/Tecnologias e progressão|Tecnologias e progressão]]
- [[02 - Mecânicas e Sistemas/Coleta|Coleta]] (workers coletam para construções)
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)