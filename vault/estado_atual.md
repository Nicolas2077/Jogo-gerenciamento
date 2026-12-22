# Estado Atual

## O que existe (22/12/2026)
- Pasta raiz criada com estrutura de pastas
- Git inicializado na raiz, remote origin configurado, commits feitos e push para GitHub
- .gitignore para Godot 4 criado
- Vault criado com notas iniciais (Home, estado_atual, decisoes, licoes)
- Estrutura game/ criada: scenes/, scripts/core/, scripts/systems/, scripts/ui/, scripts/data/, assets/, tests/
- Projeto Godot 4.8 válido (project.godot)
- Cena principal (main.tscn) abre sem erro
- Player placeholder (CharacterBody2D + Sprite2D + CollisionShape2D) anda com WASD e setas via Input.get_vector
- Sistema de movimento único (movimento.gd) implementado com:
  - ir_para(alvo, destino, modo) - comando único
  - Chegada avisada por sinal (chegou) emitido uma única vez
  - Cancelamento com parar(alvo) sem emitir chegada
  - Detector de travado (travado sinal após 2s sem avanço)
  - Separação suave entre personagens em movimento
  - Virada suave (rotação gradual)
  - Velocidade configurável por personagem via get_speed()
- Worker de teste (quadrado laranja) que anda até onde clica com mouse usando ir_para
- Testes automatizados passando:
  - test_main.gd: cena carrega, player existe
  - test_movimento.gd: chegada emite sinal 1x, parar não emite, travado emite, dois personagens separam

## Próximo passo sugerido
**Sistema de coleta de recurso** - implementar recursos no mapa, ferramenta de coleta, inventário básico e integração com movimento (ir_para recurso, coletar, voltar).
