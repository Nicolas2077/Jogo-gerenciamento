---
tags: [template, bug, correcao]
---

# Template: Bug

> Copie, renomeie (ex: `Bug - Worker travado não emite sinal.md`), preencha, resolva, **mova para [[Erros corrigidos|04 - Decisões e Histórico/Erros corrigidos]]** quando fechado.

---

## {{Título curto do bug}}

**Data**: YYYY-MM-DD  
**Severidade**: [Crítico] / [Alto] / [Médio] / [Baixo]  
**Sistema afetado**: [[Movimento|02 - Mecânicas e Sistemas/Movimento]] / [[Coleta|02 - Mecânicas e Sistemas/Coleta]] / etc.  
**Arquivo(s)**: `scripts/systems/...`, `scripts/core/...`  
**Commit relacionado**: `<hash se introduzido em commit conhecido>`

---

### Descrição

O que acontece (comportamento observado) vs o que deveria acontecer.

**Passos para reproduzir**:
1. Passo 1
2. Passo 2
3. ...

**Logs/Erros**:
```
Cole aqui output do Godot (SCRIPT ERROR, push_error, print)
```

---

### Causa Raiz (Root Cause)

Por que acontece — encontrado após investigação.

---

### Correção Proposta

O que mudar no código.

**Arquivos a alterar**:
- `scripts/...` — mudança X
- `scripts/...` — mudança Y

**Teste de regressão a adicionar**:
- Em `tests/test_{{sistema}}.gd`: teste que falha antes, passa depois

---

### Checklist de Correção

- [ ] Correção implementada
- [ ] Teste de regressão adicionado e passa
- [ ] Suite completa roda (0 falhas)
- [ ] Log limpo (0 SCRIPT ERROR)
- [ ] Abre com save existente OK
- [ ] Vault atualizado (Erros corrigidos + Lições se nova armadilha)
- [ ] Commit: `fix: {{título curto}}`
- [ ] Push feito

---

### Lição Aprendida (se nova armadilha)

> Se este bug revelar uma armadilha nova → adicione em [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]]

---

### Status

- [ ] Aberto
- [ ] Em investigação
- [ ] Corrigido (movido para Erros corrigidos)
- [ ] Fechado (não é bug / não vou corrigir)

---

### Links

- [[Erros corrigidos|04 - Decisões e Histórico/Erros corrigidos]]
- [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]]
- [[Testes|03 - Técnico/Testes]]