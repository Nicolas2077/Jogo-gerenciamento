# Estado Atual do Projeto`n`nData: 2026-12-27`nStatus: Projeto consolidado em game\, duplica��es removidas, bug do Guardi�o Invis�vel corrigido, testes completos passando com 100% de sucesso (Exit Code: 0) e commit/push realizados na branch master.

## Árvore de Habilidades visual (2026-12-27)
- Tela cheia roxa na pegada da foto das skills: Espírito no centro embaixo, nós circulares ligados por linhas, aprendido aceso, bloqueado escuro, painel direito com nome/ícone/descrição/bônus numérico/custo/pontos, [ESPAÇO] ou A desbloqueia, [ESC]/B volta, setas/D-pad navegam.
- 24 habilidades, 8 por ramo: PRODUÇÃO (Raiz), GUARDA (Chama), EXPLORAÇÃO (Vento). Nós novos raiz4-7, chama4-7, vento4-7 com efeito real (coleta, velocidade, slots, vida, defesa, dano, Fôlego, drop de Essência).
- Arquivos: game/scripts/visuals/arvore_skills_visual.gd, game/tests/test_arvore_skills.gd.

## Pacote completo de novidades (2026-12-27)
- Bosque do Amanhecer (nordeste do anel, 7ª ilha): Orvalho Dourado, Coruja do Amanhecer (chefe na 1ª visita), Ponte do Amanhecer no cartão DESBLOQUEAR, Árvore Anciã nível 6.
- Estações (Primavera/Verão/Outono/Inverno, 3 dias cada): coleta, Horta e Fôlego mudam de verdade; véu de cor discreto e rótulo pequeno.
- Chefe final do Coração em 3 fases: acelera e chama sombras, depois cospe e bate mais forte.
- Fim de jogo: Fundição Viva (Lingote do Coração), Oficina Celeste, Destilaria/Estufa/Altar/Torre do Amanhecer.
- Luma: 10 skins (3 novas por missão difícil); 9 emblemas e 9 relíquias (3+3 novos).
- Sons gerados no próprio jogo: coleta, drop, pegar, construir, produção, chefe e ambiente da floresta em loop.
- Prova: game/tests/test_novidades.gd pelo caminho real.
