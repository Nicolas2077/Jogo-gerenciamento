# Estado Atual

## O que existe (22/12/2026)
- Pasta raiz criada com estrutura de pastas
- Git inicializado na raiz, remote origin configurado, commit inicial feito e push para GitHub
- .gitignore para Godot 4 criado
- Vault criado com notas iniciais (Home, estado_atual, decisoes, licoes)
- Estrutura game/ criada: scenes/, scripts/core/, scripts/systems/, scripts/ui/, scripts/data/, assets/, tests/
- Projeto Godot 4.8 válido (project.godot)
- Cena principal (main.tscn) abre sem erro
- Player placeholder (CharacterBody2D + Sprite2D + CollisionShape2D) anda com WASD e setas via Input.get_vector
- Teste automatizado headless roda e passa (carrega cena, verifica Player e script)

## Próximo passo sugerido
**Sistema de movimento único** - implementar `ir_para(alvo, destino, modo)` com:
- Chegada avisada por sinal
- Caminho recalculado quando o mapa muda
- Detector de travado
- Separação entre personagens
- Virada suave
- Estado decide para onde; movimento decide como chegar
