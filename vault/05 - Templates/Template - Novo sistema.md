---
tags: [template, sistema, novo]
---

# Template: Novo Sistema

> Copie esta nota, renomeie (ex: `Coleta.md`), preencha tudo.  
> **Não deixe seções vazias** — use `[PLANEJADO]` se ainda não definido.

---

## {{Nome do Sistema}}

> **Estado**: [PLANEJADO] / [EM_ANDAMENTO] / [EXISTE]  
> **Arquivo principal**: `scripts/systems/{{sistema}}.gd`  
> **Teste**: `tests/test_{{sistema}}.gd`

---

### 1. Objetivo (1-2 linhas)

O que este sistema faz no jogo.

---

### 2. Design combinado (o que foi decidido)

- Decisão 1
- Decisão 2
- Link para [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]] se houver pergunta aberta

---

### 3. Arquivos a criar

| Arquivo | Responsabilidade |
|---------|------------------|
| `scripts/systems/{{sistema}}.gd` | Sistema central |
| `scripts/core/{{entidade}}.gd` | Entidade(s) que usa(m) |
| `resources/{{dados}}.tres` | Dados fora do código |
| `tests/test_{{sistema}}.gd` | Testes automatizados |

---

### 4. API Pública (sinais + métodos)

```gdscript
# {{sistema}}.gd
signal sinal_exemplo(param: Tipo)

func metodo_publico(param: Tipo) -> TipoRetorno:
	pass
```

---

### 5. Fluxo interno (resumo)

```
_evento_entrada → processamento → sinal_saída / mudança_estado
```

---

### 6. Integração com sistemas existentes

| Sistema | Como usa |
|---------|----------|
| Movimento | `ir_para()`, sinais `chegou`/`travado` |
| Inventário | `adicionar()`, `remover()` |
| Save/Load | O que salva, como restaura |
| Workers | Tarefas, filas, estados |

---

### 7. Dados (Resource/JSON)

Arquivo: `resources/{{dados}}.tres`

```gdscript
@resource("{{nome}}_data")
class_name {{Nome}}Data extends Resource
@export var id: String
@export var nome: String
# ... campos específicos
```

---

### 8. Testes (cenários)

| Teste | O que valida | Critério de passa |
|-------|--------------|-------------------|
| 1. Básico | ... | ... |
| 2. Edge case | ... | ... |
| 3. Regressão | ... | ... |

---

### 9. Critérios de "Pronto" (Definition of Done)

- [ ] Sistema implementado em `scripts/systems/{{sistema}}.gd`
- [ ] Entidades em `scripts/core/`
- [ ] Dados em `resources/`
- [ ] Testes em `tests/test_{{sistema}}.gd` — **todos passam**
- [ ] Testes de regressão (movimento, etc.) **ainda passam**
- [ ] Log limpo (0 SCRIPT ERROR)
- [ ] Abre com save existente **OK**
- [ ] Vault atualizado (esta nota + Estado atual + Diário)
- [ ] Commit + Push

---

### 10. Links

- [[Arquitetura|03 - Técnico/Arquitetura]] (princípios)
- [[Testes|03 - Técnico/Testes]] (como rodar)
- [[Save|02 - Mecânicas e Sistemas/Save]] (regras de save)
- [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]] (perguntas abertas)