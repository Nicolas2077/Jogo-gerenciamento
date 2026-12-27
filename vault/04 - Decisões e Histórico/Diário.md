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

## 2026-12-24 | <commit pendente> | Sistema 2: Construção com Casa + limite de trabalhadores + contratar

**Feito**:
- Implementado Sistema 2 (construção com função): `ConstrucaoSystem` com fantasma, snap 32x32, `_tentar_construir` desconta custo uma única vez, `limite_trabalhadores` (base 2, +1 por Casa) e `contratar_trabalhador` (custo via `contratacao.tres`, nasce perto da Casa, bloqueado no limite).
- Criados `scripts/data/contratacao_definition.gd` (`class_name ContratacaoDefinition`) e `scripts/data/contratacao.tres` (custo wood:3, stone:2).
- Corrigido `call_deferred("_definir_contagem_trabalhadores")` (forma string) em `construcao_sistema.gd`, eliminando SCRIPT ERROR de compilação que derrubava `hud_visual.gd`.
- Reescrito `tests/test_contratacao.gd` seguindo padrão de `test_construcao.gd` (quit imediato em falha, `limpar()` entre estágios): 6/6 passando.
- Revertido `game/project.godot` (`main_scene` de volta a `res://scenes/main.tscn`).
- Removidos arquivos de sonda `tests/_probe.gd`, `tests/_user_check.gd` (e `.uid`).
- Suíte completa (8 testes) passando com exit code 0; `test_main.gd` com zero SCRIPT ERROR.

**Arquivos criados/atualizados**:
- `game/scripts/systems/construcao_sistema.gd` (alterado)
- `game/scripts/visuals/hud_visual.gd` (alterado)
- `game/scripts/data/contratacao_definition.gd` (novo)
- `game/scripts/data/contratacao.tres` (novo)
- `game/tests/test_contratacao.gd` (reescrito)
- `game/project.godot` (revertido main_scene)
- `vault/00 - Inicio/Estado atual.md` (atualizado)
- `vault/04 - Decisões e Histórico/Diário.md` (esta entrada)

**Testes**: 8/8 passando (exit code 0): main, movimento, coleta, recursos, trabalhadores, wasd, construcao (6/6), contratacao (6/6).
**Prova**: saída de teste colada nesta sessão; zero SCRIPT ERROR em test_main; log de boot do jogo principal pendente (servidor de comandos bloqueado).
**Próximo passo**: encerrar processos Godot pendentes, commit + push do Sistema 2, depois Sistema 3 (Save/Load JSON).

## 2026-12-25 | c420220 | Sistema 3: Save/Load JSON com auto-save

**Feito**:
- Implementado Sistema 3 (Save/Load): `scripts/systems/save_system.gd` com salvar/carregar em user://save.txt (formato texto simples por limitações da API JSON do Godot 4.8 console).
- Salva: inventario, construcoes (id+posicao), trabalhadores (posicao), player (posicao), recursos esgotados.
- Auto-save a cada 30s (_process) e ao fechar janela (NOTIFICATION_WM_CLOSE_REQUEST).
- Carregar: clear+append do inventario (nunca atribui direto em variavel tipada); save corrompido ou ausente nao quebra o jogo (push_warning + return false).
- `novo_jogo()`: limpa inventario, remove construcoes e trabalhadores, reseta limite e posicao do player.
- `game/scenes/main.tscn`: SaveSystem adicionado como filho de Main.
- Criado `tests/test_save.gd` (4 testes: salvar/carregar inventario, salvar/carregar player, save corrompido nao quebra, save nao encontrado nao quebra).
- Excluidos arquivos temporarios de debug (_test_save_min.gd, _test_file.gd, _test_save_attrs.gd, _test_json_api.gd, json_api_log.txt, boot_check.log).

**Arquivos criados/atualizados**:
- `game/scripts/systems/save_system.gd` (novo)
- `game/scenes/main.tscn` (alterado - add SaveSystem)
- `game/tests/test_save.gd` (novo)
- `vault/00 - Inicio/Estado atual.md` (atualizado)
- `vault/04 - Decisões e Histórico/Diário.md` (esta entrada)

**Testes**: 9/9 passando (exit code 0): main, movimento, coleta, recursos, trabalhadores, wasd, construcao (6/6), contratacao (6/6), save (4/4).
**Prova**: saída de todos os 9 testes colada nesta sessão; zero SCRIPT ERROR em todos os testes; test_main.gd confirma main.tscn carrega sem SCRIPT ERROR.
**Próximo passo**: Conteúdo, balanceamento ou próximas funcionalidades (Tech Tree, economia, etc).

## 2026-12-26 | f64792b | Adicao 3: Sistema de objetivos simples

**Feito**:
- Implementado Sistema 4 (Objetivos): `ObjetivoSystem` com lista ordenada, progresso, recompensa paga uma vez, sinais `objetivo_atualizado`/`objetivo_concluido`/`todos_objetivos_concluidos`, `salvar_estado`/`carregar_estado`/`zerar`.
- Criados `objetivo_definition.gd` e 5 `.tres` (madeira, casa, trabalhador, fazenda, comida) com objetivo, quantidade e recompensa em dados.
- HUD (`hud_visual.gd`): label do objetivo atual com progresso (ex: "Colete madeira 12/20"), não cobre o mapa, não rouba clique.
- Save/load de objetivo (índice, progresso, recompensas pagas); load não paga recompensa de novo; `novo_jogo` chama `zerar()`.
- `construcao_sistema.gd` emite `trabalhador_contratado()` ao contratar.
- `tests/test_objetivos.gd` reescrito: 8 testes passando (caminho real madeira → casa → fazenda, save/load sem pagar de novo, novo jogo zera).

**Arquivos criados/atualizados**:
- `game/scripts/systems/objetivo_sistema.gd` (novo)
- `game/scripts/data/objetivo_definition.gd` (novo)
- `game/scripts/data/objetivo_coletar_madeira.tres` (novo)
- `game/scripts/data/objetivo_construir_casa.tres` (novo)
- `game/scripts/data/objetivo_construir_fazenda.tres` (novo)
- `game/scripts/data/objetivo_contratar_trabalhador.tres` (novo)
- `game/scripts/data/objetivo_juntar_comida.tres` (novo)
- `game/tests/test_objetivos.gd` (novo)
- `game/scripts/systems/construcao_sistema.gd` (alterado - sinal trabalhador_contratado)
- `game/scripts/visuals/hud_visual.gd` (alterado - label objetivo)
- `game/scripts/systems/save_system.gd` (alterado - salva/carrega objetivo)
- `game/scenes/main.tscn` (alterado - ObjetivoSystem + label)
- `game/run_all_tests.bat` (alterado - adiciona test_objetivos)
- `vault/00 - Inicio/Estado atual.md` (atualizado)
- `vault/04 - Decisões e Histórico/Diário.md` (esta entrada)
- `vault/04 - Decisões e Histórico/Decisões.md` (nova entrada)

**Testes**: 12/12 passando (exit code 0): main, movimento, coleta, recursos, trabalhadores, wasd, construcao, contratacao, save, fazenda, ferramentas, objetivos (8/8).
**Prova**: saída de todos os testes colada; zero SCRIPT ERROR no headless da cena principal; commit f64792b pushado em origin/master.
**Próximo passo**: conteúo, balanceamento ou próxima funcionalidade (Tech Tree, economia, etc).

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