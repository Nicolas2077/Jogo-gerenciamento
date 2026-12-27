---
tags: [inicio, estado-atual, resumo]
---

# Estado Atual

> **Última atualização**: 2026-12-26  
> **Último commit**: `f64792b` Adicao 3: Sistema de objetivos simples (Colete madeira, Casa, Trabalhador, Fazenda, Comida).  
> **Branch**: master (commitado e pushado em origin/master).

---

## O que funciona hoje [EXISTE]

### Cena principal (`scenes/main.tscn`)
- **Main** (Node2D raiz)
- **MovementSystem** (Node) — script `res://scripts/systems/movimento.gd`
- **InventarioSystem** (Node) — script `res://scripts/systems/inventario.gd`
- **Player** (CharacterBody2D) — script `res://scripts/core/player.gd`, visual `CharacterVisual` (azul), WASD
- **Worker** (CharacterBody2D) — script `res://scripts/core/worker.gd`, visual `CharacterVisual` (laranja), clique para mover ou coletar recursos
- **GroundVisual** (Node2D) — script `res://scripts/visuals/ground_visual.gd`: chão de grama quadriculado + borda visível
- **CameraFollow** (Camera2D) — script `res://scripts/visuals/camera_follow.gd`: follow suave + clamp nos limites
- **ClickMarker** (Node2D pool) — script `res://scripts/visuals/click_marker.gd`: anel expansivo no clique
- **HUDVisual** (CanvasLayer) — script `res://scripts/visuals/hud_visual.gd`: madeira, pedra e comida com ícones; painel de informacoes da construcao selecionada; botoes de compra de ferramentas (Machadinha, Picareta) que mostram se ja possui ou falta recurso
- **Recursos no mapa**: Tree1, Tree2 (madeira), Rock1 (pedra) com `ResourceNode` + `ResourceVisual` (balanço, números flutuantes, fade out ao esgotar)

### Sistema de Coleta e Inventário [EXISTE]
- `scripts/systems/recurso.gd`: nós de recurso com quantidade restante, método `coletar(qtd)`, sinal `coletado(qtd, nome)` para visual.
- `scripts/systems/inventario.gd`: armazenamento por item com sinal `mudou` e métodos `adicionar`, `remover`, `consultar`.
- `scripts/core/worker.gd`: integração com `MovementSystem` (`ir_para_recurso`), coleta 1 unidade por vez com tempo definido nos dados, cancelamento ao clicar em outro lugar ou mover, remoção automática do recurso esgotado, spawna `ClickMarker` no clique.
- Dados em `scripts/data/`: `resource_definition.gd`, `wood.tres`, `stone.tres`.

### Sistema de Construção e Contratação [EXISTE] (Sistema 2)
- `scripts/systems/construcao_sistema.gd`: fantasma verde/vermelho com snap 32x32, `_tentar_construir` desconta custo uma única vez, sinal `construcao_criada`, `limite_trabalhadores` (base 2, +1 por Casa).
- `scripts/data/casa.tres` (custo wood:3) e `scripts/data/deposito.tres`.
- `scripts/data/contratacao_definition.gd` (`class_name ContratacaoDefinition`, `custo: Dictionary`) + `scripts/data/contratacao.tres` (custo wood:3, stone:2).
- `ConstrucaoSystem.contratar_trabalhador()`: bloqueado no limite, desconta custo uma vez, nasce perto da Casa.
- `hud_visual.gd`: botão Contratar, contador "Trabalhadores: x/y", desabilita no limite/sem recursos.

### Sistema de Save/Load [EXISTE] (Sistema 3)
- `scripts/systems/save_system.gd`: salvar/carregar em user://save.txt (formato texto simples, nao JSON por limitações da API do Godot 4.8 console).
- Salva: inventario, construcoes (id+posicao), trabalhadores (posicao), player (posicao), recursos esgotados.
- Auto-save a cada 30s (_process) e ao fechar janela (NOTIFICATION_WM_CLOSE_REQUEST).
- Carregar: clear+append do inventario (nunca atribui direto em variavel tipada); save corrompido ou ausente nao quebra o jogo (push_warning + return false).
- `novo_jogo()`: limpa inventario, remove construcoes e trabalhadores, reseta limite e posicao do player.
- main.tscn: SaveSystem adicionado como filho de Main.

### Sistema de Fazenda e Comida [EXISTE] (Adicao 1)
- `scripts/core/fazenda.gd` (`extends BuildingNode`): estagios 0-3 (terra, broto, crescida, pronta), `tempo_crescimento` e `comida_por_colheita` nos dados, cresce sozinha no `_process`, `colher()` retorna comida e reseta ao estagio 0
- `scripts/data/fazenda.tres`: id fazenda, custo wood:8, stone:4, tamanho 3x2, descricao e efeito
- `scripts/data/comida.tres`: novo ResourceDefinition id comida
- `scripts/systems/construcao_sistema.gd`: fazenda registrada em `building_definitions`
- `scripts/core/worker.gd` e `scripts/core/player.gd`: enxergam Fazenda pronta como alvo de coleta via `BuildingNode and building_id == "fazenda"` (sem depender de `class_name`); colheita instantanea ao chegar e entrega comida ao inventario
- `scripts/systems/save_system.gd`: salva/restaura o estagio de crescimento da fazenda na linha `build:fazenda=x,y,estagio`
- Trabalhadores nao escolhem a mesma fazenda que outro trabalhador quando ha outra livre

### Sistema de Objetivos [EXISTE] (Adicao 3)
- `scripts/systems/objetivo_sistema.gd` (`class_name ObjetivoSystem`): lista ordenada de objetivos, progresso, recompensa paga uma única vez, sinais `objetivo_atualizado`, `objetivo_concluido`, `todos_objetivos_concluidos`, `salvar_estado`/`carregar_estado`/`zerar`.
- `scripts/data/objetivo_definition.gd` + 5 `.tres`: colete 20 madeira, construa 1 Casa, contrate 1 trabalhador, construa 1 Fazenda, junte 10 comida (dados, não hardcoded).
- HUD (`hud_visual.gd`): label do objetivo atual com progresso (ex: "Colete madeira 12/20"), não cobre o mapa, não rouba clique.
- Save (`save_system.gd`): guarda índice, progresso e recompensas pagas; load não paga recompensa de novo nem retrocede objetivo concluído; `novo_jogo` chama `zerar()`.
- `construcao_sistema.gd`: emite `trabalhador_contratado()` ao contratar.
- `tests/test_objetivos.gd`: 8 testes (caminho real, save/load, novo jogo), exit code 0.

### Sistema de Ferramentas [EXISTE] (Adicao 2)
- `scripts/data/ferramenta_definition.gd` (`class_name FerramentaDefinition`): id, nome, descricao, efeito, custo, tipo_recurso_afetado, bonus_velocidade
- `scripts/data/machadinha.tres`: custo wood:5, stone:2, afeta madeira, bonus 0.5 (50% mais rapido)
- `scripts/data/picareta.tres`: custo wood:2, stone:5, afeta pedra, bonus 0.5 (50% mais rapido)
- `scripts/systems/ferramenta_sistema.gd`: gerencia compras, verifica `tem()`, `pode_comprar()`, `comprar()` (desconta recursos e marca item no inventario), `bonus_multiplicador(recurso_id)` retorna multiplicador de tempo de coleta
- Ferramentas compradas sao guardadas no inventario (item qtd 1), logo salvas automaticamente no save (inv:)
- HUD: botoes Machadinha e Picareta, desabilitam se ja tem ou sem recursos, aviso de sucesso/falha
- Worker e Player aplicam bonus de velocidade ao coletar o recurso afetado (tempo de coleta reduzido)
- Correcao desta sessao: o bonus so funcionava nos testes automatizados. No jogo real o Player aplicava o bonus dentro do `else` de `definicao` (sempre 1.0) e o Worker nunca carregava `_ferramenta_sys`. Corrigido em `player.gd` (bonus fora do if/else + fallback de null) e `worker.gd` (bloco de coleta reescrito, sem `else` vazio nem bonus duplicado; `_ferramenta_sys` carregado com fallback). Coberto por regressao em `test_ferramentas.gd`.

### Visual Mínimo Jogável [CONCLUÍDO]
- `scripts/visuals/ground_visual.gd`: grama checkerboard + borda via `_draw()`
- `scripts/visuals/character_visual.gd`: corpo, cabeça, sombra elíptica, bobbing, facing suave
- `scripts/visuals/resource_visual.gd`: árvore/rocha procedural, sway, números flutuantes, deplete fade
- `scripts/visuals/hud_visual.gd`: CanvasLayer, labels madeira/pedra
- `scripts/visuals/camera_follow.gd`: lerp follow + clamp
- `scripts/visuals/click_marker.gd`: anel expansivo instanciado no clique
- Separação total visual↔lógica: zero mudança nas regras de coleta/movimento/inventário
- Assets programáticos desenhados via código (CanvasItem._draw)
- `game/assets/icon.svg`: ícone placeholder da janela do projeto (corrigia erro `res://assets/icon.svg` não encontrado)

### Licoes desta sessao
- Todo teste headless precisa de `--path` apontando para a pasta `game`, senao `res://` nao resolve e os tipos `class_name` nao sao encontrados. Nao era mudanca de API do Godot 4.8. Daqui pra frente todo comando de teste usa `--path`, como o `run_all_tests.bat` ja faz.

### Testes [EXISTE]
- `tests/test_main.gd` ✓ (exit code 0)
- `tests/test_movimento.gd` ✓ (exit code 0)
- `tests/test_coleta.gd` ✓ (exit code 0)
- `tests/test_recursos.gd` ✓ (exit code 0)
- `tests/test_trabalhadores.gd` ✓ (exit code 0)
- `tests/test_wasd.gd` ✓ (exit code 0)
- `tests/test_construcao.gd` ✓ (6/6, exit code 0)
- `tests/test_contratacao.gd` ✓ (6/6, exit code 0)
- `tests/test_save.gd` ✓ (7/7, exit code 0)
- `tests/test_fazenda.gd` ✓ (9/9, exit code 0)
- `tests/test_ferramentas.gd` ✓ (11/11, exit code 0) — tempo real de coleta: jogador e worker, madeira sem/com machadinha, pedra com picareta, compra sem recurso nao desconta, save carrega ferramentas
- `tests/test_objetivos.gd` ✓ (8/8, exit code 0) — caminho real (madeira → casa → fazenda), save/load não paga recompensa duas vezes, novo jogo zera objetivos
- Godot headless (`--script tests/*.gd`) sem SCRIPT ERROR ✓

---

## O que NÃO existe ainda [PLANEJADO]
- Mais construcoes e maquinas de producao (alem da Fazenda basica)
- Trabalhadores automatizados avancados (rotas, deposito, refinamento)
- Economia e refinamento
- Tecnologias e arvores de progressao