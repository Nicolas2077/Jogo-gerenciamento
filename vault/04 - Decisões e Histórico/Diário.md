---
tags: [historico, diario, sessoes]
---

# Diário

> Uma entrada por sessão de trabalho.  
> Formato: **Data | Commit | O que foi feito**

---

## 2026-12-22 | <commit-hash> | Vault completo criado do zero

**Feito**:
- Reorganização total do vault: estrutura 00-05 + templates + bases/canvas opcional
- Migração das 4 notas originais (Home, Estado atual, Decisões, Lições) para nova estrutura
- Criação de 22 novas notas com conteúdo real baseado no código atual
- Validação: wikilinks entre notas, frontmatter tags, estado [EXISTE]/[PLANEJADO] correto
- Documentação do que existe hoje: cena main, Player WASD, Worker clique, MovementSystem completo, 2 testes
- Documentação do planejado: Coleta, Inventário, Construções, Workers IA, Save, Tech Tree, UI
- Decisões registradas (12), Lições/armadilhas migradas (10), Dúvidas para Nicolas (15)
- Config .obsidian básica para abrir vault sem erro

**Arquivos criados/atualizados**:
- `vault/00 - Inicio/` (3 notas)
- `vault/01 - O Jogo/` (7 notas)
- `vault/02 - Mecânicas e Sistemas/` (4 notas)
- `vault/03 - Técnico/` (6 notas)
- `vault/04 - Decisões e Histórico/` (4 notas)
- `vault/05 - Templates/` (3 notas)
- `vault/06 - Bases e Quadros/` (2 notas - placeholders)
- `.obsidian/` (config mínima)

**Próximo passo**: Implementar **Coleta** (ResourceNode + Player coleta + Worker automatizado)

---

## Template para novas entradas

```
## YYYY-MM-DD | <commit-hash> | <Título curto>

**Feito**:
- Item 1
- Item 2
- ...

**Arquivos criados/atualizados**:
- caminho/arquivo1
- caminho/arquivo2

**Testes**: <quais rodaram, resultado>
**Prova**: <log limpo? save existente OK?>

**Próximo passo**: <o que vem agora>
```