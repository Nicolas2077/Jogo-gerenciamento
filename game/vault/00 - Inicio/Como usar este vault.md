---
tags: [inicio, regras, como-usar]
---

# Como usar este vault

## Regras de ouro

1. **Leia antes de mexer** — Abra as notas relevantes em `00 - Inicio/`, `01 - O Jogo/`, `02 - Mecânicas e Sistemas/`, `03 - Técnico/` antes de iniciar qualquer tarefa.
2. **Atualize ao terminar** — Ao fim de cada sessão/entrega, atualize `Estado atual.md`, `Diário.md` e `Decisões.md` se houver decisão nova.
3. **Código manda** — Se o vault divergir do código real, **vale o código**. Corrija a nota, não o contrário.
4. **Marque estado real** — Use `[EXISTE]` só para o que está no código hoje. `[PLANEJADO]` para o resto. Nunca descreva planejado como pronto.
5. **Wikilinks válidos** — Toda nota linka para notas relacionadas. Zero link quebrado, zero nota órfã.
6. **Português simples** — Escreva para quem não programa. Nada de nota vazia ou genérica.

---

## Estrutura das pastas

| Pasta | Conteúdo |
|-------|----------|
| `00 - Inicio` | Porta de entrada, regras, estado atual |
| `01 - O Jogo` | Visão, loop, recursos, construções, trabalhadores, tecnologias, dúvidas |
| `02 - Mecânicas e Sistemas` | Movimento (existe), Coleta/Inventário/Save (planejados) |
| `03 - Técnico` | Arquitetura, pastas, cenas/scripts, testes, como rodar, ferramentas |
| `04 - Decisões e Histórico` | Decisões, diário, erros corrigidos, lições/armadilhas |
| `05 - Templates` | Modelos para novo sistema, bug, decisão |
| `06 - Bases e Quadros` | (Opcional) Base Sistemas + Canvas Mapa do Projeto |

---

## Frontmatter padrão

Toda nota deve ter:
```yaml
---
tags: [categoria, subcategoria, estado]
---
```
Exemplos de tags de estado: `[EXISTE]`, `[PLANEJADO]`, `[EM_ANDAMENTO]`, `[BLOQUEADO]`.

---

## Fluxo de trabalho com Git

1. Antes de mudança grande: **commit do estado atual**
2. Faça a mudança (passo pequeno, provado)
3. Rode a **prova completa**: testes + log limpo + abrir com save existente
4. Commit com mensagem curta dizendo o que mudou
5. Push para GitHub ao fim da sessão
6. Atualize o vault (Estado atual, Diário, Decisões se houver)

---

## O que NÃO fazer

- ❌ Apagar conteúdo das notas atuais — migre e expanda
- ❌ Voltar o projeto para trás ou substituir arquivo por versão antiga
- ❌ Inventar mecânica, sinal, método ou API que não existe no código
- ❌ Criar sistema duplicado "de compatibilidade" — migrou, apaga o velho
- ❌ Enfeitar documentação sem conferir no código