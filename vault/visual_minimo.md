# Visual Mínimo Jogável - Notas

## O que o jogador vê ao abrir o jogo

1. **Mapa de grama com borda** - Fundo verde-claro com padrão quadriculado sutil (checkerboard), borda verde-escuro visível nas 4 extremidades delimitando a área jogável.

2. **Player (azul) e Worker (laranja)** - Personagens simples: torso retangular arredondado, cabeça circular acima, sombra elíptica no chão. Ao andar, fazem "bobbing" vertical suave e viram a cabeça para a direção do movimento. Clique com botão direito no chão move o Worker até lá.

3. **Recursos coletáveis** - Tree1 e Tree2: tronco marrom + copa verde que balança levemente; Rock1: rocha cinza poligonal. Clique esquerdo no recurso faz o Worker ir até lá e coletar. Ao coletar, aparece número flutuante "+1 madeira" ou "+1 pedra" subindo e desvanecendo. Quando esgota, o recurso faz fade out e desaparece.

4. **HUD superior** - Painel escuro semi-transparente no topo: ícone 🪵 "Madeira: X" e 🪨 "Pedra: X". Atualiza em tempo real via sinal do inventário.

5. **Câmera** - Segue o Player suavemente (lerp), nunca mostra fora dos limites do mapa.

6. **Feedback de clique** - Anel branco expansivo aparece onde clicou (chão ou recurso), desaparece em ~0.6s.

## Arquitetura visual (separação total da lógica)
- `scripts/visuals/ground_visual.gd` - desenha chão + borda via _draw()
- `scripts/visuals/character_visual.gd` - desenha personagem (Player e Worker usam o mesmo, cores diferentes)
- `scripts/visuals/resource_visual.gd` - desenha árvore/rocha, animações de coleta e esgotamento
- `scripts/visuals/hud_visual.gd` - CanvasLayer com labels de madeira/pedra
- `scripts/visuals/camera_follow.gd` - Camera2D com follow suave + clamp
- `scripts/visuals/click_marker.gd` - anel expansivo instanciado no clique

## Assets programáticos
- Todos os visuais são desenhados via código (CanvasItem._draw, draw_primitives)
- Nenhum arquivo de imagem externo necessário
- Origem: gerados pela IA nesta sessão (22/12/2026)

## Testes de prova (todos passam)
- test_main.gd ✓
- test_movimento.gd ✓  
- test_coleta.gd ✓
- Godot headless (--script tests\*.gd) sem SCRIPT ERROR ✓