---
tags: [jogo, loop, design]
---

# Loop Principal

## O ciclo que o jogador repete

```
┌─────────────────────────────────────────────────────────────┐
│                    LOOP PRINCIPAL                           │
├─────────────────────────────────────────────────────────────┤
│  1. EXPLORAR / COLETAR                                      │
│     └─ Player anda (WASD)                                   │
│     └─ Coleta manual: chega perto + tecla/clique            │
│     └─ Recursos vão para Inventário                         │
├─────────────────────────────────────────────────────────────┤
│  2. CONSTRUIR                                               │
│     └─ Abre menu de construções (futuro)                    │
│     └─ Verifica custo no Inventário                         │
│     └─ Coloca no mundo (grid ou livre — [PLANEJADO])        │
│     └─ Edifício aparece, gasta recursos                     │
├─────────────────────────────────────────────────────────────┤
│  3. AUTOMATIZAR                                             │
│     └─ Seleciona worker (clique)                            │
│     └─ Atribui tarefa: "Coletar madeira → levar ao depósito"│
│     └─ Worker usa MovementSystem → vai, coleta, volta       │
│     └─ Repete até ordem contrária ou recurso acabar         │
├─────────────────────────────────────────────────────────────┤
│  4. EXPANDIR                                                │
│     └─ Gasta recursos/tech para desbloquear nova área       │
│     └─ Nova ilha/bioma = novos recursos, inimigos?          │
│     └─ Precisa construir ponte/barco/teleporte ([PLANEJADO])│
├─────────────────────────────────────────────────────────────┤
│  5. PESQUISAR / DESBLOQUEAR                                 │
│     └─ Gasta recursos + itens de pesquisa                   │
│     └─ Tech tree: nó desbloqueia construção/receita/upgrade │
│     └─ Ex: "Forja" → desbloqueia lingotes, ferramentas      │
├─────────────────────────────────────────────────────────────┤
│  6. OTIMIZAR (late game)                                    │
│     └─ Mais workers, filas de tarefas, prioridades          │
│     └─ Logística: esteiras? transportadores? ([PLANEJADO])  │
│     └─ Layout eficiente da base                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Estados do jogador no loop

| Fase | Atividade principal | Automação |
|------|---------------------|-----------|
| Início (0-10min) | Coletar tudo na mão | 0% |
| Base inicial (10-30min) | Construir 1ºs edifícios, 1 worker | 20% |
| Automação básica (30-60min) | Workers coletam/transportam | 60% |
| Expansão (1-2h) | Nova área, tech tree | 80% |
| Late game (2h+) | Otimizar, mega-base | 95% |

---

## Métricas de "diversão" no loop

- **Tempo até 1º worker automatizado** < 10 min
- **Sempre algo para fazer** — sem espera ociosa forçada
- **Progressão visível** — números sobem, base cresce, techs desbloqueiam
- **Escolhas significativas** — onde por building, qual tech priorizar, quantos workers
- **Surpresa controlada** — novo bioma, recurso raro, evento ([PLANEJADO])

---

## Sistemas que sustentam o loop

| Sistema | Status | Nota |
|---------|--------|------|
| Movimento | [EXISTE] | `scripts/systems/movimento.gd` — base para tudo |
| Coleta | [PLANEJADO] | Próximo — recursos no mundo + interação |
| Inventário | [PLANEJADO] | Slots, stacks, UI |
| Construções | [PLANEJADO] | Colocação, pré-reqs, produção |
| Workers IA | [PLANEJADO] | Tarefas, filas, states |
| Save/Load | [PLANEJADO] | JSON, testado com save existente |
| Tech Tree | [PLANEJADO] | Nós, custos, desbloqueios |
| UI/HUD | [PLANEJADO] | Recursos, tarefas, tech |

---

## Próximo sistema: Coleta

Ver [[Coleta|02 - Mecânicas e Sistemas/Coleta]] para especificação detalhada do que foi combinado.