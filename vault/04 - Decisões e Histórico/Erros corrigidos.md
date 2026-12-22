---
tags: [historico, erros, bugs, correcoes]
---

# Erros Corrigidos

> Formato: **Data | Erro | Correção | Commit**  
> Começa vazio — registrar conforme aparecem.

---

## Template

```
## YYYY-MM-DD | <Título do erro>

**Erro**: <descrição do que quebrou>
**Causa**: <root cause>
**Correção**: <o que foi mudado>
**Teste de regressão**: <teste adicionado>
**Commit**: <hash>
**Nota no vault**: <link para nota afetada>
```

---

## Exemplos (para referência futura)

### 2026-XX-XX | Sinal 'chegou' não emitido ao chegar

**Erro**: Worker chegava ao destino mas `chegou` não emitido  
**Causa**: `chegou_emitido` não resetado ao novo `ir_para`  
**Correção**: Reset `data["chegou_emitido"] = false` no `ir_para`  
**Teste de regressão**: `test_movimento.gd` Teste 1 já cobre  
**Commit**: `<hash>`  
**Nota**: [[Movimento|02 - Mecânicas e Sistemas/Movimento]]

---

### 2026-XX-XX | Load de save corrompe inventário (tipagem)

**Erro**: `inventario = json_data` → Array[Dictionary] em Array[InventorySlot]  
**Causa**: JSON não tem tipos, atribuição direta quebra tipagem GDScript  
**Correção**: `inventario.clear()` + `for item in json_data: inventario.append(convert(item))`  
**Teste de regressão**: `test_save.gd` roundtrip save/load  
**Commit**: `<hash>`  
**Nota**: [[Save|02 - Mecânicas e Sistemas/Save]], [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]]

---

### 2026-XX-XX | Worker não reconecta sinais MovementSystem após load

**Erro**: Worker carregado não recebe `chegou`/`travado`  
**Causa**: Instância nova não conectou sinais no `_ready` (ou `_ready` não rodou)  
**Correção**: SaveSystem reconecta após restaurar, OU Worker `_ready` garante conexão  
**Teste de regressão**: `test_save.gd` Worker com tarefa ativa  
**Commit**: `<hash>`  
**Nota**: [[Save|02 - Mecânicas e Sistemas/Save]], [[Trabalhadores|01 - O Jogo/Trabalhadores]]

---

### 2026-XX-XX | Erro no _ready de MovementSystem quebra Player

**Erro**: `push_error` no `_ready` de MovementSystem → Player não responde  
**Causa**: Erro em inicialização de sistema central interrompe resto do `_ready`  
**Correção**: Try/catch no `_ready`, ou mover init para `_init`/`_enter_tree`, log claro  
**Teste de regressão**: `test_main.gd` verifica Player funcional  
**Commit**: `<hash>`  
**Nota**: [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]] (erro no _ready)

---

### 2026-XX-XX | Separação empurra workers para fora do mapa

**Erro**: Workers encostam na borda e travam  
**Causa**: Separação não considera limites do mundo  
**Correção**: Clampar posição ou adicionar repulsão de borda  
**Teste de regressão**: `test_movimento.gd` Teste 4 + novo teste borda  
**Commit**: `<hash>`  
**Nota**: [[Movimento|02 - Mecânicas e Sistemas/Movimento]]