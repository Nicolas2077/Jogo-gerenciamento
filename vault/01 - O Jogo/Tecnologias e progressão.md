---
tags: [jogo, tecnologias, tech-tree, progressao, planejado]
---

# Tecnologias e Progressão

> **Estado**: [PLANEJADO] — Nada implementado no código.

---

## Conceito

Árvore de tecnologias (tech tree) que **desbloqueia**:
- Novas construções
- Novas receitas de crafting
- Upgrades de edifícios/workers
- Novos slots de worker
- Novas áreas/ilhas
- Novas ferramentas para o Player

---

## Estrutura da Tech Tree

### Nós (Techs)
Cada tech = um nó com:
- **ID** único (ex: `metalurgia`, `automacao_basica`)
- **Nome** visível ("Metalurgia", "Automação Básica")
- **Descrição** (o que desbloqueia)
- **Custo**: recursos + itens de pesquisa
- **Pré-requisitos**: array de tech IDs (dependências)
- **Posição visual** (x, y no grafo)
- **Categoria**: `building`, `recipe`, `upgrade`, `worker`, `expansion`, `tool`

### Exemplo inicial (rascunho)

```
INÍCIO (grátis)
│
├─► "Coleta Eficiente" (50 madeira, 20 pedra)
│    └─ Desbloqueia: Machado de ferro, Picareta de ferro
│
├─► "Construções Básicas" (30 madeira, 10 pedra)
│    └─ Desbloqueia: Depósito, Lenhador, Minerador
│
├─► "Metalurgia" (100 pedra, 50 madeira, 10 lingote ferro)
│    └─ Desbloqueia: Forno, Lingotes, Ferramentas avançadas
│
├─► "Automação Básica" (200 madeira, 100 pedra, 50 fibra)
│    └─ Desbloqueia: Esteira simples, Braço carregador, +2 worker slots
│
├─► "Energia a Vapor" (150 pedra, 100 madeira, 50 carvão)
│    └─ Desbloqueia: Gerador a vapor, Máquinas elétricas
│
└─► "Expansão: Ponte" (300 madeira, 200 pedra, 100 fibra)
     └─ Desbloqueia: Construir ponte → nova ilha
```

---

## Itens de Pesquisa [PLANEJADO]

| Item | Fonte | Uso |
|------|-------|-----|
| **Ponto de Pesquisa (PP)** | Bancada de pesquisa (consumo: papel, tempo) | Moeda base para techs |
| **Amostra de Minério** | Minerar veios raros | Tech de metalurgia |
| **Amostra Botânica** | Coletar plantas raras | Tech de agricultura/fibra |
| **Fragmento Antigo** | Ruínas na nova ilha | Tech avançadas/expansão |
| **Dados de Automação** | Operar máquinas complexas | Tech de automação/esteiras |

---

## Sistema de Pesquisa (Gameplay Loop)

1. Player constrói **Bancada de Pesquisa**
2. Coloca itens de pesquisa nela (ex: 10 madeira + 5 pedra → 1 PP/min)
3. PP acumula no "banco de pesquisa" global
4. Player abre **Árvore de Tech** → clica em tech disponível (pré-reqs OK)
5. Gasta PP + itens específicos → tech desbloqueada instantaneamente
6. Novas construções/recipes aparecem no menu de construção/crafting

---

## Dados fora do código

Ver [[Arquitetura|03 - Técnico/Arquitetura]].

Arquivo sugerido: `resources/technologies.tres` ou `data/technologies.json`

```gdscript
@resource("technology")
class_name Technology extends Resource
@export var id: String
@export var nome: String
@export var descricao: String
@export var custo_pp: int                    # Pontos de pesquisa
@export var custo_itens: Dictionary          # {"amostra_minerio": 5}
@export var pre_requisitos: Array[String]    # ["metalurgia"]
@export var desbloqueia: Dictionary          # {"buildings": ["furnace"], "recipes": ["iron_ingot"], "worker_slots": 2}
@export var posicao_ui: Vector2              # Para grafo visual
@export var categoria: String                # "building", "recipe", "upgrade", "worker", "expansion", "tool"
```

---

## Progressão geral (marcos)

| Marco | Techs aproximadas | Novidade principal |
|-------|-------------------|-------------------|
| **Início** | 0 | Coletar manual, construir depósito |
| **Base Básica** | 2-3 | Lenhador, Minerador, ferramentas ferro |
| **Metalurgia** | 5-6 | Forno, lingotes, máquinas |
| **Automação 1** | 8-10 | Esteiras, braços, +workers |
| **Energia** | 10-12 | Geradores, máquinas elétricas |
| **Expansão 1** | 12-15 | Ponte, nova ilha, bioma novo |
| **Late Game** | 15+ | Logística avançada, mega-base |

---

## Links

- [[01 - O Jogo/Visão geral|Visão geral]]
- [[01 - O Jogo/Construções|Construções]] (desbloqueadas por tech)
- [[01 - O Jogo/Recursos|Recursos]] (custos de tech)
- [[01 - O Jogo/Trabalhadores|Trabalhadores]] (slots desbloqueados por tech)
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)