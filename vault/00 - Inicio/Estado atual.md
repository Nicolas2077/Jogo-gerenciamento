---
tags: [inicio, estado-atual, resumo]
---

# Estado Atual

> **Última atualização**: 2026-12-22  
> **Último commit**: Implementação da coleta de recursos, inventário básico e testes automatizados  
> **Branch**: main

---

## O que funciona hoje [EXISTE]

### Cena principal (`scenes/main.tscn`)
- **Main** (Node2D raiz)
- **MovementSystem** (Node) — script `res://scripts/systems/movimento.gd`
- **InventarioSystem** (Node) — script `res://scripts/systems/inventario.gd`
- **Player** (CharacterBody2D) — script `res://scripts/core/player.gd`, sprite azul, WASD
- **Worker** (CharacterBody2D) — script `res://scripts/core/worker.gd`, sprite laranja, clique para mover ou coletar recursos
- **Recursos no mapa**: Tree1, Tree2 (madeira), Rock1 (pedra) com `ResourceNode` e rótulos de quantidade
- **UI de Inventário**: `CanvasLayer` com `InventoryLabel` mostrando quantidades em tempo real

### Sistema de Coleta e Inventário [EXISTE]
- `scripts/systems/recurso.gd`: nós de recurso com quantidade restante e método `coletar(qtd)`.
- `scripts/systems/inventario.gd`: armazenamento por item com sinal `mudou` e métodos `adicionar`, `remover`, `consultar`.
- `scripts/core/worker.gd`: integração com `MovementSystem` (`ir_para_recurso`), coleta 1 unidade por vez com o tempo definido nos dados, cancelamento ao clicar em outro lugar ou mover, e remoção automática do recurso esgotado.
- Dados em `scripts/data/`: `resource_definition.gd`, `wood.tres`, `stone.tres`.

### Testes [EXISTE]
- `tests/test_main.gd`
- `tests/test_movimento.gd`
- `tests/test_coleta.gd` (cobre inventário zerado, sinal de mudança, coleta adicionando itens, esgotamento sem erro, cancelamento sem duplicar/perder itens)

---

## O que NÃO existe ainda [PLANEJADO]
- Construções e máquinas de produção
- Trabalhadores automatizados avançados (levar ao baú/depósito)
- Economia e refinamento
- Save/Load completo
- Tecnologias e árvores de progressão
