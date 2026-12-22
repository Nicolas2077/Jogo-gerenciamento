---
tags: [historico, licoes, armadilhas, boas-praticas]
---

# Lições Aprendidas e Armadilhas

> Migrado do vault anterior + armadilhas conhecidas do projeto anterior.  
> **Cada item = bug real que já aconteceu**. Ler antes de mexer em código relacionado.

---

## 1. Sinal inexistente ou assinatura errada

**O que acontece**: `connect("sinal_inexistente", ...)` ou `connect("sinal", Callable(self, "metodo_errado"))` → roda mas não funciona, ou crasha em runtime.

**Prevenção**:
- Antes de `connect()`: confira **nome EXATO** e **assinatura** no sistema que emite
- Emissor: `signal nome(param: Tipo)`
- Receptor: `func nome(param: Tipo)` — tipos idênticos
- Use IDE: Ctrl+Click no sinal → vai para definição

**Exemplo real**: Worker conectava `travado` mas MovementSystem emitia `travado(alvo: Node2D)` — receptor não tinha param → sinal ignorado silenciosamente.

---

## 2. Método receptor não existe do outro lado

**O que acontece**: `emissor.sinal.connect(receptor.metodo)` mas `receptor` não tem `func metodo()` → erro em runtime ou sinal perdido.

**Prevenção**:
- Receptor **deve ter o método** antes de conectar
- Ordem de `_ready`: quem emite conecta em quem recebe, ou usa `call_deferred` para garantir existência
- Teste: `assert(receptor.has_method("metodo"))` antes de conectar

---

## 3. Erro no _ready interrompe o resto

**O que acontece**: Erro (ex: `get_node` falha, `connect` falha) no `_ready` de um nodo → Godot para execução do `_ready` daquele nodo → inicialização incompleta → botão não responde, sistema não inicia, sintoma confuso longe da causa.

**Prevenção**:
- `_ready` deve ser **à prova de falhas**: `if not node: return` ou `try/except`
- Sistemas centrais: inicialização em `_init` ou `_enter_tree`, não `_ready`
- Log claro: `print("MovementSystem pronto")` no fim do `_ready`
- Se botão/sistema não responde → **procure erro anterior no log**, não no botão

---

## 4. Save em JSON devolve listas sem tipo → load converte item por item

**O que acontece**: `save_data.inventario = [{"item_id": "wood", "quantidade": 10}]` (Array[Dictionary])  
Load: `inventario = save_data.inventario` → **crasha ou silenciosamente errado** porque `inventario: Array[InventorySlot]`

**Regra de ouro**:
```gdscript
# SEMPRE assim:
inventario.clear()
for slot_data in save_data.inventario:
    var slot = InventorySlot.new()
    slot.item_id = str(slot_data.item_id)
    slot.quantidade = min(int(slot_data.quantidade), get_max_stack(slot.item_id))
    inventario.append(slot)

# NUNCA assim:
inventario = save_data.inventario  # ERRO: tipos não batem
```

**Validação no load**: Limite valores (qtd ≤ max_stack, hp ≤ max_hp, pos dentro do mapa).

---

## 5. Efeito que roda todo frame (_process) tem que ser idempotente

**Errado**:
```gdscript
func _process(delta):
    brilho += 0.1  # Acumula infinito
    if condicao:
        velocidade += 10  # Acumula se condicao true por vários frames
```

**Correto**:
```gdscript
func _process(delta):
    var alvo = 1.0 if condicao else 0.0
    brilho = lerp(brilho, alvo, velocidade * delta)
    # Quando condicao vira false, alvo = 0 → brilho volta a 0 suavemente
```

**Regra**: Valor desejado → aplica diferença → remove quando condição acaba.

---

## 6. Indentação GDScript = TABS (não espaços)

**O que acontece**: Mistura tabs/espaços → erro de parse ou indentação visual errada no editor.

**Correção**: Script mecânico (`gdformat`, regex `s/^  /\t/`), **nunca** linha a linha na mão.

**Config editor**: Godot → Editor → Text Editor → Indent → Use Tabs: On, Tab Size: 4.

---

## 7. Documentação que enfeita sem conferir no código

**O que acontece**: Vault diz "Sistema X faz Y" mas código faz Z → próxima pessoa confia no vault, quebra coisa.

**Regra**: **Código manda**. Se vault diverge → **corrija a nota no mesmo commit** que mudou o código.  
Documentação só vale conferida no código (`grep -r "funcao" scripts/`).

---

## 8. Nunca voltar o projeto para trás

**O que acontece**: `git reset --hard HEAD~3` ou copiar arquivo velho por cima → **trabalho recente perdido**.

**Regra**:
- Se quebrou: `git checkout <ultimo-commit-bom>` → **branch nova** → conserta lá → merge
- Nunca `git push -f` (force push) sem alinhamento
- Backup local antes de refator grande: `cp -r game game.backup`

---

## 9. Sistema duplicado "de compatibilidade"

**O que acontece**: Migrou para `movimento_v2.gd` mas manteve `movimento.gd` "por compatibilidade" → dois sistemas, bugs dobrados, confusão.

**Regra**: **Migrou, apaga o velho**. Um sistema, um arquivo. Se precisa manter API velha → adapter temporário **dentro do novo sistema**, não arquivo separado.

---

## 10. Caminho Linux no Windows

**O que acontece**: `/home/user/project` ou `~/project` no Windows → "file not found", "permission denied".

**Regra**: **Sempre Windows paths**: `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game`  
Aspas obrigatórias se tem espaço: `"C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"`

---

## 11. Player não usa MovementSystem (dívida técnica conhecida)

**Estado atual**: `player.gd` usa WASD direto, `worker.gd` usa MovementSystem  
**Problema**: Player não tem separação, virada suave, travado  
**Plano**: Unificar quando Player precisar interagir com workers (evitar empurrar, ser empurrado)  
**Não fazer agora**: YAGNI — movimento direto funciona para MVP

---

## 12. Testes passam mas jogo crasha no load de save

**Causa**: Teste não cobriu save/load → erro só aparece com save gravado  
**Regra**: **Prova obrigatória inclui "abre com save existente"** — ver [[Testes|03 - Técnico/Testes]] e [[Save|02 - Mecânicas e Sistemas/Save]]

---

## 13. Godot 4.8 API — não inventar método que não existe

**Exemplos de erro**:
- `Node2D.look_at()` → **não existe** (use `rotation = direction.angle()`)
- `Array.append_array()` → **existe em 4.x** mas `Array.extend()` é alias
- `ResourceSaver.save()` → caminho deve ser `res://` ou `user://`, não absoluto

**Prevenção**: `grep -r "metodo" scripts/` ou F1 no Godot → "Search Help" → confirma assinatura.

---

## 14. JSON sem tipo + Godot typed array = conversão obrigatória

**Já dito em #4 mas vale repetir**:  
`Array[MeuTipo]` ← `JSON.parse_string()` devolve `Array` genérico → **converter item por item**.  
Nunca: `meu_array = json_array`. Sempre: `clear() + append(convert(item))`.

---

## 15. Sinais de MovementSystem: nome e assinatura

```gdscript
# movimento.gd
signal chegou(alvo: Node2D)
signal travado(alvo: Node2D)

# worker.gd (receptor)
func _on_chegou(alvo: Node2D) -> void:
func _on_travado(alvo: Node2D) -> void:
```
**Conferir antes de conectar**. Tipos: `Node2D` nos dois lados.

---

## Links

- [[02 - Mecânicas e Sistemas/Movimento|Movimento]] (sinais, _ready)
- [[02 - Mecânicas e Sistemas/Save|Save]] (JSON, load item por item)
- [[03 - Técnico/Arquitetura|Arquitetura]] (idempotência, tabs, docs)
- [[03 - Técnico/Testes|Testes]] (prova obrigatória com save)
- [[04 - Decisões e Histórico/Erros corrigidos|Erros corrigidos]] (exemplos reais)