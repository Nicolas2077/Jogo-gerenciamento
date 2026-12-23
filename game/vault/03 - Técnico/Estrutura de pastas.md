---
tags: [tecnico, pastas, caminhos, git]
---

# Estrutura de Pastas

## Caminhos Fixos (Windows, letra de unidade, barras invertidas)

| Descrição | Caminho |
|-----------|---------|
| **Raiz do projeto** | `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands` |
| **Jogo (projeto Godot)** | `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game` |
| **Vault Obsidian** | `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\vault` |
| **Godot instalado** | `C:\Users\Administrator\Documents\Godot 4.8` (executável `_console` para testes) |
| **Nova Lands (referência)** | `D:\Steam\steamapps\common\Nova Lands` |
| **Repositório GitHub** | `https://github.com/Nicolas2077/Jogo-gerenciamento` |

> **REGRA**: Nunca use caminho estilo Linux (`/home/...`, `/mnt/...`, `~/...`). Leitura falhou? Primeira suspeita: formato do caminho; corrija e tente de novo sozinho.

---

## Estrutura dentro de `game\`

```
game/
├── assets/
│   ├── icons/           # Ícones de itens, buildings, techs
│   ├── sprites/         # Sprites de personagens, buildings, resources
│   ├── ui/              # Texturas de UI (painéis, botões, backgrounds)
│   └── audio/           # SFX, música (futuro)
├── scenes/
│   ├── main.tscn        # Cena principal [EXISTE]
│   ├── ui/              # [PLANEJADO] Telas: HUD, Inventário, TechTree, BuildMenu
│   ├── entities/        # [PLANEJADO] Player.tscn, Worker.tscn, Building.tscn, ResourceNode.tscn
│   └── world/           # [PLANEJADO] Ilhas, biomas, transições
├── scripts/
│   ├── core/            # Entidades base
│   │   ├── player.gd           # [EXISTE] Player WASD
│   │   ├── worker.gd           # [EXISTE] Worker clique+movement
│   │   ├── building.gd         # [PLANEJADO] Base para construções
│   │   ├── resource_node.gd    # [PLANEJADO] Árvore, rocha, veio
│   │   └── item_drop.gd        # [PLANEJADO] Item no chão
│   ├── systems/         # Sistemas de jogo (um por arquivo)
│   │   ├── movimento.gd        # [EXISTE] Sistema único movimento
│   │   ├── coleta.gd           # [PLANEJADO]
│   │   ├── inventario.gd       # [PLANEJADO]
│   │   ├── construcao.gd       # [PLANEJADO]
│   │   ├── worker_ai.gd        # [PLANEJADO]
│   │   ├── save_system.gd      # [PLANEJADO]
│   │   ├── tech_tree.gd        # [PLANEJADO]
│   │   └── economia.gd         # [PLANEJADO]
│   ├── data/            # Resources (.tres) — dados fora do código
│   │   ├── items.tres
│   │   ├── recipes.tres
│   │   ├── buildings.tres
│   │   ├── technologies.tres
│   │   ├── tools.tres
│   │   ├── worker_types.tres
│   │   └── resource_nodes.tres
│   └── ui/              # [PLANEJADO] Componentes UI reutilizáveis
├── tests/
│   ├── test_main.gd           # [EXISTE] Cena carrega, Player existe
│   ├── test_movimento.gd      # [EXISTE] 4 testes movimento
│   ├── test_coleta.gd         # [PLANEJADO]
│   ├── test_inventario.gd     # [PLANEJADO]
│   ├── test_save.gd           # [PLANEJADO]
│   └── test_worker_ai.gd      # [PLANEJADO]
├── project.godot              # [EXISTE] Config Godot 4.8
└── icon.svg                   # [EXISTE] Ícone do jogo
```

---

## Estrutura do Vault (Obsidian)

```
vault/
├── 00 - Inicio/
│   ├── Home.md
│   ├── Como usar este vault.md
│   └── Estado atual.md
├── 01 - O Jogo/
│   ├── Visão geral.md
│   ├── Loop principal.md
│   ├── Recursos.md
│   ├── Construções.md
│   ├── Trabalhadores.md
│   ├── Tecnologias e progressão.md
│   └── Dúvidas para o Nicolas.md
├── 02 - Mecânicas e Sistemas/
│   ├── Movimento.md
│   ├── Coleta.md
│   ├── Inventário.md
│   └── Save.md
├── 03 - Técnico/
│   ├── Arquitetura.md
│   ├── Estrutura de pastas.md
│   ├── Cenas e scripts.md
│   ├── Testes.md
│   ├── Como rodar.md
│   └── Ferramentas e fluxo.md
├── 04 - Decisões e Histórico/
│   ├── Decisões.md
│   ├── Diário.md
│   ├── Erros corrigidos.md
│   └── Lições aprendidas e armadilhas.md
├── 05 - Templates/
│   ├── Template - Novo sistema.md
│   ├── Template - Bug.md
│   └── Template - Decisão.md
└── 06 - Bases e Quadros/     # (Opcional, se skills Obsidian instaladas)
    ├── Base Sistemas.base
    └── Canvas Mapa do Projeto.canvas
```

---

## Git

- **Repositório na raiz do projeto**: `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\.git`
- **Cobre**: `game\` e `vault\`
- **Commit a cada passo que funciona** — mensagem curta dizendo o que mudou
- **Push para GitHub ao fim de cada sessão**
- **Antes de mudança grande**: commit do estado atual primeiro
- **Nunca** substitua arquivo inteiro por versão antiga
- **Nunca** volte o projeto para trás
- **Nunca** apague trabalho recente sem o Nicolas pedir explicitamente
- Se quebrar → `git checkout <ultimo-commit-bom>` — não "consertar por cima" por horas

---

## Godot 4.8

- **Executável para testes**: `Godot_v4.8-stable_win64_console.exe` (em `C:\Users\Administrator\Documents\Godot 4.8`)
- **Por que `_console`**: Devolve saída dos testes em texto (stdout/stderr), não abre janela gráfica
- **Versão**: 4.8 stable (config/features=PackedStringArray("4.8") no project.godot)
- **Renderer**: `gl_compatibility` (project.godot) — funciona em mais GPUs

---

## Links

- [[03 - Técnico/Cenas e scripts|Cenas e scripts]] (inventário real do que existe)
- [[03 - Técnico/Como rodar|Como rodar]] (comandos reais)
- [[03 - Técnico/Ferramentas e fluxo|Ferramentas e fluxo]] (comandos-windows, Git, passo pequeno)
- [[03 - Técnico/Arquitetura|Arquitetura]] (princípios)