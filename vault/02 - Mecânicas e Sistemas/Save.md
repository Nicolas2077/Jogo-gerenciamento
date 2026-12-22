---
tags: [sistema, save, load, planejado, regras-definidas]
---

# Save / Load

> **Estado**: [PLANEJADO] — **Regras já decididas** (ver abaixo). Implementação pendente.

---

## Regras decididas (imutáveis)

1. **Formato**: JSON (legível, versionável, debugável)
2. **Tipagem**: JSON não tem tipos → **load converte item por item** (clear + append), **nunca** atribui direto em variável tipada
3. **Validação no load**: Limita valores (ex: vida ≤ max, quantidade ≤ max_stack, posição dentro do mapa)
4. **Teste obrigatório**: **Abrir COM SAVE EXISTENTE** — erro de load só aparece com save gravado
5. **Versão de save**: Incluir `save_version` no JSON → migração se formato mudar
6. **Auto-save**: Opcional (config), mas **save manual** sempre disponível
7. **Slot único no MVP** — múltiplos depois

---

## Estrutura do Save (JSON)

```json
{
  "save_version": 1,
  "timestamp": "2026-12-22T10:30:00Z",
  "game_time": 3600.5,
  "player": {
    "position": {"x": 640, "y": 360},
    "inventory": [
      {"item_id": "wood", "quantidade": 45},
      {"item_id": "stone", "quantidade": 12}
    ],
    "equipamento": {"tool": "iron_axe"},
    "stats": {"hp": 100, "max_hp": 100}
  },
  "workers": [
    {
      "id": "worker_1",
      "position": {"x": 400, "y": 300},
      "task": {"type": "collect", "resource_id": "wood", "target_node_uid": "uid_123", "storage_uid": "uid_456"},
      "task_queue": [],
      "inventory": [{"item_id": "wood", "quantidade": 8}],
      "state": "moving_to_collect"
    }
  ],
  "resource_nodes": [
    {"uid": "uid_123", "resource_id": "wood", "position": {"x": 200, "y": 200}, "quantidade_restante": 3, "regen_timer": 0}
  ],
  "buildings": [
    {"uid": "uid_456", "building_id": "stockpile", "position": {"x": 500, "y": 500}, "inventory": [{"item_id": "wood", "quantidade": 500}]}
  ],
  "technologies": ["coleta_eficiente", "construcoes_basicas"],
  "research_points": 150,
  "unlocked_areas": ["starting_island"]
}
```

> **UIDs**: Usar `Object.get_instance_id()` ou gerar UUID v4 para referências cruzadas estáveis.

---

## API Proposta

### `scripts/systems/save_system.gd`

```gdscript
class_name SaveSystem extends Node

signal save_completo(caminho: String)
signal load_completo(sucesso: bool)

# Save
func salvar(slot: int = 0) -> bool:
	# 1. Monta dicionário com dados atuais (ver estrutura acima)
	# 2. Converte para JSON (JSON.stringify)
	# 3. Salva em user://save_slot_<slot>.json
	# 4. Emite save_completo
	# 5. Retorna true se OK

# Load
func carregar(slot: int = 0) -> bool:
	# 1. Lê JSON de user://save_slot_<slot>.json
	# 2. Parse JSON → Dictionary
	# 3. Valida save_version (migração se necessário)
	# 4. **Limpa estado atual** (clear inventários, remove workers/nós dinâmicos)
	# 5. **Recria item por item**:
	#    - Player: position, inventory (clear + append), equipamento, stats
	#    - Workers: recria instâncias, restaura position, task, queue, inventory, state
	#    - ResourceNodes: restaura quantidade_restante, regen_timer
	#    - Buildings: restaura inventory
	#    - Technologies: aplica desbloqueios
	#    - Research points, unlocked_areas
	# 6. Emite load_completo(true)
	# 7. Retorna true se OK

# Utilitários
func _converter_inventario(json_array: Array) -> Array[InventorySlot]:
	var slots = []
	for slot_data in json_array:
		var slot = InventorySlot.new()
		slot.item_id = str(slot_data.item_id)
		slot.quantidade = min(int(slot_data.quantidade), _get_max_stack(slot.item_id))
		slots.append(slot)
	return slots

func _validar_e_limitar(dados: Dictionary) -> void:
	# Posição dentro dos limites do mapa
	# Vida ≤ max_vida
	# Quantidades ≤ max_stack
	# UIDs válidos (instâncias existem)
```

---

## Migração de versão

```gdscript
const CURRENT_SAVE_VERSION = 1

func _migrar_save(dados: Dictionary) -> Dictionary:
	var versao = dados.get("save_version", 0)
	if versao == CURRENT_SAVE_VERSION:
		return dados
	
	# Exemplo v0 → v1:
	if versao == 0:
		dados["save_version"] = 1
		dados["technologies"] = []  # Novo campo
		dados["research_points"] = 0
		# Converter formato antigo de inventário se mudou
	
	return dados
```

---

## Integração com sistemas

| Sistema | O que salva | Como restaura |
|---------|-------------|---------------|
| **Player** | Pos, inventário, equip, stats | `player.global_position = ...`, `inventario.clear()`, `append` each |
| **Workers** | Pos, task atual, queue, inventário, state | Reinstancia Worker, restaura tudo, reconecta sinais MovementSystem |
| **ResourceNodes** | UID, resource_id, pos, qtd_restante, regen_timer | Reinstancia ou encontra por UID, atualiza campos |
| **Buildings** | UID, building_id, pos, inventory | Encontra por UID, restaura inventory |
| **Technologies** | Array de IDs desbloqueados | Reaplica desbloqueios (UI, construções disponíveis) |
| **MovementSystem** | Nada (estado efêmero) | Workers reconectam sinais no `_ready` |

---

## Testes [PLANEJADO]

`tests/test_save.gd`:
1. **Save vazio** → load → estado inicial idêntico
2. **Save com Player** (pos, inventário, equip) → load → Player no lugar certo, itens certos
3. **Save com Worker** (task, queue, inventário) → load → Worker retoma task, inventário ok
4. **Save com ResourceNode** (qtd_restante, regen) → load → Nó com valores certos
5. **Save com Building** (inventory) → load → Storage com itens certos
6. **Migração v0 → v1** → load save antigo → campos novos preenchidos com default
7. **Save corrompido/JSON inválido** → load retorna false, não crasha
8. **Regressão**: rodar `test_main.gd` + `test_movimento.gd` após load → passam

---

## Prova obrigatória (checklist)

- [ ] Suite de testes inteira com **0 falhas** (inclui teste de regressão de save)
- [ ] Jogo abrindo com **log sem SCRIPT ERROR**
- [ ] **Abrir COM SAVE EXISTENTE** (save gravado na sessão anterior) → carrega sem erro
- [ ] Commit com mensagem clara
- [ ] Push para GitHub

---

## Armadilhas conhecidas (ver [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]])

- ❌ `inventario = json_data` — **NUNCA** (tipagem quebra, referência errada)
- ✅ `inventario.clear()` + `for item in json_data: inventario.append(convert(item))`
- ❌ Atribuir Dictionary direto em variável tipada `Array[InventorySlot]`
- ✅ Converter item por item, validar, limitar valores
- ❌ Esquecer de reconectar sinais (`chegou`, `travado`) no Worker após load
- ✅ Worker `_ready` reconecta, ou SaveSystem reconecta após restaurar

---

## Links

- [[02 - Mecânicas e Sistemas/Inventário|Inventário]] (formato de slots)
- [[01 - O Jogo/Trabalhadores|Trabalhadores]] (estado de task/fila)
- [[01 - O Jogo/Construções|Construções]] (inventory de storage)
- [[01 - O Jogo/Tecnologias e progressão|Tecnologias]] (desbloqueios salvos)
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)
- [[03 - Técnico/Testes|Testes]] (como rodar)
- [[04 - Decisões e Histórico/Lições aprendidas e armadilhas|Lições aprendidas]] (JSON sem tipo, sinais)