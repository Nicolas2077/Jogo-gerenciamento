---
tags: [sistema, coleta, planejado, proximo-passo]
---

# Coleta

> **Estado**: [PLANEJADO] — **Próximo sistema a implementar**.  
> Esta nota descreve o **combinado** — não fingir que existe.

---

## Objetivo

Permitir que **Player** e **Workers** coletem recursos no mundo (árvores, rochas) e levem para armazenamento.

---

## Design combinado (o que foi decidido)

### 1. Recursos no mundo (ResourceNode)
- Nós `CharacterBody2D` ou `Area2D` com sprite + collision
- Propriedades: `resource_id` ("wood", "stone"), `quantidade_restante`, `tempo_regeneracao` (ou 0 = finito)
- Visual: árvore (madeira), rocha (pedra), veio (minério), etc.
- Spawn: manual no editor ou procedural (futuro)

### 2. Coleta Player (manual)
- Player chega perto (raio ~30px, via `Area2D` detector)
- Tecla **E** (ou clique no nó) → inicia coleta
- **Animação/tempo**: 0.5-1s por unidade (configurável por ferramenta)
- Resultado: item vai para **Inventário do Player** [[Inventário|02 - Mecânicas e Sistemas/Inventário]]
- Ferramenta equipada afeta: velocidade, quantidade, se pode coletar (ex: picareta para pedra)

### 3. Coleta Worker (automatizada)
- Ordem via UI: "Coletar [resource_id] no [ResourceNode/área] → levar ao [Storage]"
- Worker usa **MovementSystem** (`ir_para`) para ir até ResourceNode
- Chega → `chegou` sinal → inicia coleta (mesmo tempo Player)
- Ganha item no **inventário interno do Worker** (slots limitados)
- `ir_para` até Storage → `chegou` → descarrega no Storage
- Repete até: ResourceNode vazio, Storage cheio, ordem cancelada

### 4. Ferramentas (afetam coleta)
| Ferramenta | Recursos | Speed mult | Qtd/ação | Durabilidade |
|------------|----------|------------|----------|--------------|
| Mão | Madeira (só galhos) | 0.5x | 1 | Infinita |
| Machado pedra | Madeira | 1.0x | 2 | 50 usos |
| Machado ferro | Madeira | 2.0x | 4 | 200 usos |
| Picareta pedra | Pedra | 1.0x | 2 | 50 usos |
| Picareta ferro | Pedra, Minério | 2.0x | 4 | 200 usos |

> **Nota**: Sistema de ferramentas/equipamento [PLANEJADO] — ver [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]]

---

## Arquivos a criar [PLANEJADO]

| Arquivo | Responsabilidade |
|---------|------------------|
| `scripts/core/resource_node.gd` | Nó de recurso no mundo (quantidade, regeneração, interação) |
| `scripts/systems/coleta.gd` | Sistema central: registra nós, gerencia interação Player/Worker |
| `scripts/core/tool.gd` / Resource `ToolData` | Dados de ferramenta (speed, qtd, durabilidade) |
| `resources/tools.tres` | Definições de ferramentas |
| `resources/resources.tres` | Definições de recursos (id, nome, ícone, cor) |
| `tests/test_coleta.gd` | Testes: Player coleta, Worker coleta+entrega, ferramenta afeta speed |

---

## API proposta (`coleta.gd`)

```gdscript
# Sinais
signal recurso_coletado(coletor: Node2D, resource_id: String, quantidade: int)
signal no_esgotado(no: Node2D)

# Métodos
func registrar_no(no: Node2D, resource_id: String, quantidade_inicial: int) -> void
func remover_no(no: Node2D) -> void

# Player
func tentar_coletar_player(player: Node2D, no: Node2D) -> bool
	# Verifica proximidade, ferramenta, tempo → coleta

# Worker
func atribuir_coleta(worker: Node2D, resource_id: String, no_alvo: Node2D, storage_alvo: Node2D) -> void
	# Cria tarefa interna, usa MovementSystem
```

---

## Integração com sistemas existentes

| Sistema | Como coleta usa |
|---------|-----------------|
| **MovementSystem** [EXISTE] | Worker `ir_para(no)` → `chegou` → coleta → `ir_para(storage)` → `chegou` → descarrega |
| **Inventário** [PLANEJADO] | Player: `inventario.adicionar(item)`. Worker: inventário interno → `storage.adicionar(item)` |
| **Ferramentas** [PLANEJADO] | Player/Worker tem `tool_equipada` → afeta `tempo_coleta`, `quantidade_por_acao` |
| **Save/Load** [PLANEJADO] | ResourceNode: quantidade_restante, timer_regeneração. Worker: tarefa atual, inventário interno |

---

## Testes de regressão (devem passar após implementar)

1. `test_movimento.gd` — 4 testes originais passam (movimento não quebrou)
2. `test_coleta.gd` — novos testes:
   - Player coleta madeira de árvore → inventário +1
   - Worker recebe ordem → vai à árvore → coleta → leva ao depósito → depósito +1
   - Machado ferro = 2x speed vs mão
   - Árvore esgota → sinal `no_esgotado` → worker para/procura outro

---

## Critérios de "pronto" para commit

1. ✅ ResourceNode spawnável no editor (árvore, rocha)
2. ✅ Player coleta com E/clique → item no inventário
3. ✅ Worker automatizado: ordem → coleta → entrega → repete
4. ✅ Ferramenta equipada afeta velocidade/quantidade
5. ✅ Testes de movimento **ainda passam** (regressão)
6. ✅ Novo teste `test_coleta.gd` passa
7. ✅ Log limpo (zero SCRIPT ERROR)
8. ✅ Abre com save existente (se save já existir)

---

## Links

- [[02 - Mecânicas e Sistemas/Movimento|Movimento]] (base [EXISTE])
- [[02 - Mecânicas e Sistemas/Inventário|Inventário]] (destino dos itens)
- [[01 - O Jogo/Recursos|Recursos]] (dados de madeira/pedra)
- [[01 - O Jogo/Trabalhadores|Trabalhadores]] (workers coletam)
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)
- [[03 - Técnico/Testes|Testes]] (como rodar)