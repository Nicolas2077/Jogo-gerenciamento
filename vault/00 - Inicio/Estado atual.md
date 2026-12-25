---
tags: [inicio, estado-atual, resumo]
---

# Estado Atual

> **Última atualização**: 2026-12-25  
> **Último commit**: `c420220` Sistema 3: Save/Load JSON com auto-save.  
> **Branch**: master (commitado e pusheado).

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
- **HUDVisual** (CanvasLayer) — script `res://scripts/visuals/hud_visual.gd`: madeira + pedra com ícones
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

### Visual Mínimo Jogável [CONCLUÍDO]
- `scripts/visuals/ground_visual.gd`: grama checkerboard + borda via `_draw()`
- `scripts/visuals/character_visual.gd`: corpo, cabeça, sombra elíptica, bobbing, facing suave
- `scripts/visuals/resource_visual.gd`: árvore/rocha procedural, sway, números flutuantes, deplete fade
- `scripts/visuals/hud_visual.gd`: CanvasLayer, labels madeira/pedra
- `scripts/visuals/camera_follow.gd`: lerp follow + clamp
- `scripts/visuals/click_marker.gd`: anel expansivo instanciado no clique
- Separação total visual↔lógica: zero mudança nas regras de coleta/movimento/inventário
- Assets programáticos desenhados via código (CanvasItem._draw)

### Testes [EXISTE]
- `tests/test_main.gd` ✓ (exit code 0)
- `tests/test_movimento.gd` ✓ (exit code 0)
- `tests/test_coleta.gd` ✓ (exit code 0)
- `tests/test_recursos.gd` ✓ (exit code 0)
- `tests/test_trabalhadores.gd` ✓ (exit code 0)
- `tests/test_wasd.gd` ✓ (exit code 0)
- `tests/test_construcao.gd` ✓ (6/6, exit code 0)
- `tests/test_contratacao.gd` ✓ (6/6, exit code 0)
- `tests/test_save.gd` ✓ (4/4, exit code 0)
- Godot headless (`--script tests/*.gd`) sem SCRIPT ERROR ✓

---

## O que NÃO existe ainda [PLANEJADO]
- Construções e máquinas de produção
- Trabalhadores automatizados avançados (levar ao baú/depósito)
- Economia e refinamento
- Tecnologias e árvores de progressão