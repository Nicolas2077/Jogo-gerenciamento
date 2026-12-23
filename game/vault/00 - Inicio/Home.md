---
tags: [inicio, home, porta-entrada]
---

# Home - Jogo de Gerenciamento Estilo Nova Lands

## O que é este jogo

Jogo de gerenciamento/colônia 2D inspirado em **Nova Lands**: coletar recursos, construir, automatizar com trabalhadores, expandir e desbloquear tecnologias. Inspiração de mecânica e sensação — **sem copiar código, arte ou texto do Nova Lands**.

Engine: **Godot 4.8 stable**, GDScript, Windows.

---

## Estado em 5 linhas

- ✅ [EXISTE] Esqueleto jogável: cena principal, Player (WASD), Worker (clique), sistema único de movimento com sinais, separação, travado, virada suave
- ✅ [EXISTE] Testes automatizados rodando headless (test_main, test_movimento)
- 🔄 [PLANEJADO] Coleta de recursos, inventário, construções, trabalhadores automatizados, economia, save/load, tecnologias, UI
- 📁 Vault organizado em 6 pastas (00 a 05) + bases/canvas opcionais
- 🔗 Repositório: https://github.com/Nicolas2077/Jogo-gerenciamento

---

## Links rápidos

### 00 - Início
- [[00 - Inicio/Como usar este vault|Como usar este vault]]
- [[00 - Inicio/Estado atual|Estado atual]]

### 01 - O Jogo
- [[01 - O Jogo/Visão geral|Visão geral]]
- [[01 - O Jogo/Loop principal|Loop principal]]
- [[01 - O Jogo/Recursos|Recursos]]
- [[01 - O Jogo/Construções|Construções]]
- [[01 - O Jogo/Trabalhadores|Trabalhadores]]
- [[01 - O Jogo/Tecnologias e progressão|Tecnologias e progressão]]
- [[01 - O Jogo/Dúvidas para o Nicolas|Dúvidas para o Nicolas]]

### 02 - Mecânicas e Sistemas
- [[02 - Mecânicas e Sistemas/Movimento|Movimento]]
- [[02 - Mecânicas e Sistemas/Coleta|Coleta]]
- [[02 - Mecânicas e Sistemas/Inventário|Inventário]]
- [[02 - Mecânicas e Sistemas/Save|Save]]

### 03 - Técnico
- [[03 - Técnico/Arquitetura|Arquitetura]]
- [[03 - Técnico/Estrutura de pastas|Estrutura de pastas]]
- [[03 - Técnico/Cenas e scripts|Cenas e scripts]]
- [[03 - Técnico/Testes|Testes]]
- [[03 - Técnico/Como rodar|Como rodar]]
- [[03 - Técnico/Ferramentas e fluxo|Ferramentas e fluxo]]

### 04 - Decisões e Histórico
- [[04 - Decisões e Histórico/Decisões|Decisões]]
- [[04 - Decisões e Histórico/Diário|Diário]]
- [[04 - Decisões e Histórico/Erros corrigidos|Erros corrigidos]]
- [[04 - Decisões e Histórico/Lições aprendidas e armadilhas|Lições aprendidas e armadilhas]]

### 05 - Templates
- [[05 - Templates/Template - Novo sistema|Template - Novo sistema]]
- [[05 - Templates/Template - Bug|Template - Bug]]
- [[05 - Templates/Template - Decisão|Template - Decisão]]

### 06 - Bases e Quadros (opcional)
- [[06 - Bases e Quadros/Base Sistemas|Base Sistemas]]
- [[06 - Bases e Quadros/Canvas Mapa do Projeto|Canvas Mapa do Projeto]]

---

## Próximo passo

Implementar **Coleta** (sistema de recursos no mundo + interação Player/Worker) → ver [[02 - Mecânicas e Sistemas/Coleta|Coleta]].