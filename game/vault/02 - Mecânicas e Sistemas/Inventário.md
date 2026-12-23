---
tags: [sistema, inventario, planejado]
---

# Inventário

> **Estado**: [PLANEJADO] — Nada implementado no código.

---

## Objetivo

Gerenciar itens do **Player**, **Workers** (inventário interno), **Construções/Storage** e **Chão** (itens dropados).

---

## Design combinado

### 1. Estrutura de Slot
```gdscript
@resource("inventory_slot")
class_name InventorySlot extends Resource
@export var item_id: String = ""      # Vazio = slot livre
@export var quantidade: int = 0
@export var max_stack: int = 999      # Vem do ItemData
```

### 2. Inventário Base (classe reutilizável)
```gdscript
class_name Inventory
@export var slots: Array[InventorySlot] = []
@export var capacidade: int = 20      # Total de slots

func adicionar(item_id: String, qtd: int) -> int:
	# Retorna qtd NÃO adicionada (overflow)
	# Procura stack existente → completa até max_stack
	# Procura slot vazio → cria novo stack
	# Retorna sobra

func remover(item_id: String, qtd: int) -> bool:
	# Remove qtd do item (procura stacks)
	# Retorna true se conseguiu remover tudo

func tem(item_id: String, qtd: int) -> bool:
	# Verifica se tem pelo menos qtd

func obter_qtd(item_id: String) -> int:
	# Soma todos stacks do item

func limpar() -> void:
	# Zera todos slots
```

### 3. Tipos de Inventário

| Tipo | Capacidade | Comportamento especial |
|------|------------|------------------------|
| **Player** | 20-30 slots | UI visível, arrastar/soltar, equipar ferramenta |
| **Worker** | 5-10 slots | Interno, só sistema acessa, auto-descarrega em Storage |
| **Storage (Baú/Depósito)** | 50-200 slots | Acesso Player + Workers, sem limite de stack por tipo? |
| **Chão (ItemDrop)** | 1 slot | Entidade física no mundo, `Area2D` + sprite, coleta por toque |

### 4. Item Data (fora do código)
Ver [[Arquitetura|03 - Técnico/Arquitetura]].

Arquivo: `resources/items.tres` ou `data/items.json`

```gdscript
@resource("item_data")
class_name ItemData extends Resource
@export var id: String              # "wood", "stone", "iron_ingot"
@export var nome: String            # "Madeira"
@export var icone: Texture2D
@export var max_stack: int = 999
@export var categoria: String       # "raw", "processed", "tool", "fuel", "tech"
@export var cor_ui: Color           # Para tint no HUD
@export var pode_equipar: bool = false
@export var slot_equipamento: String = ""  # "tool", "armor", etc.
@export var dados_ferramenta: ToolData     # Se for ferramenta
```

---

## UI do Inventário [PLANEJADO]

- Tecla **Tab** ou **I** abre/fecha
- Grid de slots (5x4 = 20, 6x5 = 30)
- Slot mostra: ícone + quantidade (se > 1)
- Tooltip: nome, descrição, categoria
- Drag & drop: mover entre slots, dividir stack (Shift+clique), descartar (fora da janela)
- Aba "Equipamento": slot de ferramenta, armadura (futuro)

---

## Integração com sistemas

| Sistema | Como usa Inventário |
|---------|---------------------|
| **Coleta** [PLANEJADO] | `player_inventario.adicionar("wood", 1)` / `worker_inventario.adicionar(...)` |
| **Construções** [PLANEJADO] | `storage_inventario.remover("wood", 50)` para construir; `storage_inventario.adicionar(...)` ao produzir |
| **Crafting** [PLANEJADO] | Verifica `tem()`, `remover()` ingredientes, `adicionar()` resultado |
| **Save/Load** [PLANEJADO] | Serializa `Array[Dictionary]` por slot → load recria `InventorySlot` por item |
| **Workers** [PLANEJADO] | Worker tem `inventario_interno`; ao chegar no storage: `storage.adicionar(worker.inventario.remover_tudo())` |

---

## Save/Load do Inventário

> Ver [[Save|02 - Mecânicas e Sistemas/Save]] para regras gerais.

```json
// Formato JSON (exemplo)
{
  "player_inventory": [
    {"item_id": "wood", "quantidade": 45},
    {"item_id": "stone", "quantidade": 12},
    {"item_id": "", "quantidade": 0}
  ],
  "worker_1_inventory": [
    {"item_id": "wood", "quantidade": 8}
  ],
  "storage_main": [
    {"item_id": "wood", "quantidade": 500},
    {"item_id": "stone", "quantidade": 200}
  ]
}
```

**Load**: `clear()` → para cada slot no JSON: `slot.item_id = data.item_id`, `slot.quantidade = min(data.quantidade, ItemData.max_stack)`

---

## Testes [PLANEJADO]

`tests/test_inventario.gd`:
- Adicionar item vazio → slot criado
- Adicionar até max_stack → overflow volta
- Remover parcial / total
- Transferir entre inventários (player → storage)
- Save/Load roundtrip mantém dados

---

## Links

- [[02 - Mecânicas e Sistemas/Coleta|Coleta]] (origem dos itens)
- [[01 - O Jogo/Construções|Construções]] (Storage consome/produz)
- [[02 - Mecânicas e Sistemas/Save|Save]] (persistência)
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)
- [[01 - O Jogo/Recursos|Recursos]] (definições de itens)