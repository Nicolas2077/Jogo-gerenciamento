---
tags: [historico, decisoes, registro]
---

# Decisões

> Registro de decisões de design/técnicas.  
> Formato: **Data | Decisão | Motivo**  
> Migrado do vault anterior + novas.

---

## 2026-12-22 | Vault completo reorganizado | Estrutura 00-05 + templates, estado real [EXISTE]/[PLANEJADO], wikilinks validados

**Motivo**: Vault anterior tinha 4 notas soltas. Nova estrutura permite navegação, rastreamento de decisões, templates para padronizar.

---

## 2026-12-22 | Godot 4.8 stable, GDScript, Windows | Engine definida no project.godot

**Motivo**: Godot 4.8 é LTS estável. GDScript nativo, tipado onde der. Windows = plataforma alvo.

---

## 2026-12-22 | Um sistema, um arquivo, ~600 linhas max | Arquitetura definida em [[Arquitetura|03 - Técnico/Arquitetura]]

**Motivo**: Evita bola de neve. Sistema > 600 linhas = quebra em módulos.

---

## 2026-12-22 | Dados fora do código (Resources .tres / JSON) | Itens, receitas, buildings, techs, tools, workers

**Motivo**: Balanceamento sem recompilar, modding fácil, versionável, non-programmers podem editar.

---

## 2026-12-22 | Save em JSON, load converte item por item (clear + append) | Regra imutável em [[Save|02 - Mecânicas e Sistemas/Save]]

**Motivo**: JSON não tem tipos. Atribuição direta em variável tipada quebra. Load testado com save existente obrigatório.

---

## 2026-12-22 | Movimento = sistema único (ir_para, sinais, separação, travado, virada suave) | Implementado em `scripts/systems/movimento.gd` [EXISTE]

**Motivo**: Player, Workers, NPCs, inimigos usam mesmo sistema. Estado decide pra onde; movimento decide como chegar.

---

## 2026-12-22 | Player NÃO usa MovementSystem (ainda) | `player.gd` usa WASD direto. Futuro: unificar.

**Motivo**: MVP rápido. Unificar depois quando precisar de separação/virada suave no player.

---

## 2026-12-22 | Worker de teste = clique para mover | `worker.gd` conecta sinais MovementSystem, loga chegado/travado

**Motivo**: Validar MovementSystem com entidade controlada por input simples.

---

## 2026-12-22 | Testes headless Godot (SceneTree) | `test_main.gd`, `test_movimento.gd` [EXISTE]

**Motivo**: CI-friendly, roda em `_console`, exit code 0/1, print/push_error no stdout.

---

## 2026-12-22 | Prova obrigatória = testes + log limpo + abrir com save | Definido em [[Testes|03 - Técnico/Testes]] e [[Save|02 - Mecânicas e Sistemas/Save]]

**Motivo**: Bug de load só aparece com save gravado. Log limpo garante inicialização OK.

---

## 2026-12-22 | Git na raiz do projeto (cobre game\ e vault\) | Commit a cada passo, push fim de sessão

**Motivo**: Histórico único, vault e código versionados juntos, rollback fácil.

---

## 2026-12-22 | Caminhos fixos Windows (letra + barras invertidas) | Nunca Linux paths

**Motivo**: Evita erros de leitura/escrita. Primeira suspeita de falha = formato caminho.

---

## 2026-12-22 | Próximo sistema = Coleta | Especificado em [[Coleta|02 - Mecânicas e Sistemas/Coleta]]

**Motivo**: Base para recursos, inventário, workers automatizados, economia.

---

## 2026-12-22 | Dúvidas de design registradas em [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]] | 15 perguntas abertas

**Motivo**: Não inventar respostas. Aguardar decisão, registrar, implementar seguindo.

---

## 2026-12-22 | Lições/armadilhas documentadas em [[Lições aprendidas e armadilhas|04 - Decisões e Histórico/Lições aprendidas e armadilhas]] | 10 armadilhas conhecidas

**Motivo**: Evitar repetir erros do projeto anterior. Cada armadilha = bug real já acontecido.

---

## 2026-12-26 | Adicao 3: Sistema de Objetivos simples | Objetivos em ordem com dados .tres

**Decisão**: Implementar ObjetivoSystem com lista ordenada (colete madeira, construa casa, contrate trabalhador, construa fazenda, junte comida), objetivos/recompensas em .tres, HUD com label do objetivo, save/load de progresso, novo jogo zera objetivos.
**Motivo**: Dar ao jogador um roteiro inicial e recompensas por marcos, seguindo "dados fora do código" e "um sistema, um arquivo".
**Alternativas consideradas**: tech tree completo (adiado; objetivos são MVP mais curto).
**Impacto**: `game/scripts/systems/objetivo_sistema.gd` (novo), `game/scripts/data/objetivo_definition.gd` + 5 `.tres` (novos), `game/tests/test_objetivos.gd` (novo), `game/scripts/systems/construcao_sistema.gd` (sinal trabalhador_contratado), `game/scripts/visuals/hud_visual.gd` (label), `game/scripts/systems/save_system.gd` (salva/carrega objetivo), `game/scenes/main.tscn` (nos ObjetivoSystem + label), `game/run_all_tests.bat` (adiciona teste).
**Registro no vault**: [[Estado atual|00 - Inicio/Estado atual.md]], [[Diário|04 - Decisões e Histórico/Diário.md]]

---

## Template para novas decisões

```
## YYYY-MM-DD | <Título curto> | <Contexto>

**Decisão**: <o que foi decidido>
**Motivo**: <por que>
**Alternativas consideradas**: <outras opções e por que não>
**Impacto**: <arquivos/sistemas afetados>
**Registro no vault**: <links para notas atualizadas>
```