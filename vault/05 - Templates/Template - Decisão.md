---
tags: [template, decisao, design]
---

# Template: Decisão

> Copie, renomeie (ex: `Decisão - Grid vs Livre.md`), preencha, **mova para [[Decisões|04 - Decisões e Histórico/Decisões]]** quando decidida.

---

## {{Título da decisão}}

**Data**: YYYY-MM-DD  
**Categoria**: [Design] / [Técnico] / [Arquitetura] / [Ferramentas]  
**Status**: [Em discussão] / [Decidida] / [Implementada]  
**Decidido por**: Nicolas  
**Issue/Dúvida relacionada**: [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]]

---

### Contexto

Qual decisão precisa ser tomada. Por que agora. O que está em jogo.

---

### Opções Consideradas

| Opção | Prós | Contras | Estimativa esforço |
|-------|------|---------|-------------------|
| A: {{descrição}} | + ... | - ... | X dias |
| B: {{descrição}} | + ... | - ... | Y dias |
| C: {{descrição}} | + ... | - ... | Z dias |

---

### Decisão

**Escolhida**: Opção {{A/B/C}}  
**Motivo**: Por que esta opção vence.

---

### Alternativas Rejeitadas (e por que)

- Opção B: {{motivo}}
- Opção C: {{motivo}}

---

### Impacto

**Sistemas afetados**:
- [[Movimento|02 - Mecânicas e Sistemas/Movimento]]
- [[Coleta|02 - Mecânicas e Sistemas/Coleta]]
- ...

**Arquivos a mudar**:
- `scripts/...`
- `resources/...`
- `tests/...`

**Vault a atualizar**:
- Nota X
- Nota Y

---

### Plano de Implementação (se decidido)

1. Passo 1 (teste primeiro se TDD)
2. Passo 2
3. Passo 3
4. Prova obrigatória (testes + log limpo + save existente)

---

### Riscos / Mitigações

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| ... | Alta/Média/Baixa | Alto/Médio/Baixo | ... |

---

### Checklist Pós-Decisão

- [ ] Registrada em [[Decisões|04 - Decisões e Histórico/Decisões]] (formato padrão)
- [ ] Dúvida correspondente em [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]] marcada como resolvida
- [ ] Vault afetado atualizado
- [ ] Tasks criadas para implementação
- [ ] Commit de decisão (se mudança imediata): `decision: {{título}}`

---

### Links

- [[Decisões|04 - Decisões e Histórico/Decisões]]
- [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]]
- [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]]