---
tags: [inicio, estado-atual, resumo]
---

# Estado Atual

> **Última atualização**: 2026-12-27 (Espírito da Floresta completo:
> sem humanos, começo sozinho, Comida = Essência, +80 coisas novas,
> NPCs com fala; ver [[Jogo completo]])
> **Branch**: master.

## Temática e regra central

- Você é a última chama da floresta antiga; respira Essência e o
  Fôlego desce longe da Clareira.
- **Comida vira Essência na Fogueira/Moinho de Seiva**: Horta e pesca
  geram Comida, a queima alimenta Fôlego e Guardiões. Queima
  automática até a meta dos dados + botão "Queimar Comida".
- **Começo só com o Espírito**, zero Guardiões. Primeiro Guardião de
  Madeira é conquista: Ponte de Raízes → Ferro → Serra do Tronco →
  Ateliê dos Guardiões. Custo crescente, bebe Essência, desliga sem
  ela e reabastece. Ninho (+1) e Estábulo (+2) aumentam o limite.
- Objetivos: madeira → Ninho → Horta → Comida → Fogueira → Ponte →
  Ferro → Serra → Ateliê → primeiro Guardião → bosques em sequência
  até a Sombra do Coração.
- Save antigo (qualquer worker) carrega como Guardiões sem duplicar;
  Novo jogo zera tudo e volta a zero Guardiões.

## NPCs com fala (dados em `npc_*.tres`)

Árvore Anciã, Mercador Errante, Pescadora do Lago, Ferreiro de Casca
e Curandeira das Flores. Caixa de diálogo com nome/texto, avançar com
clique/E/A, fechar com B/ESC, missões pela conversa, falas
antes/durante/depois e ambientes ao passar perto.

## Conteúdo

166 coisas jogáveis (antes 86, +80 novas de verdade): 19 recursos
novos, 16 construções novas (Fogueira inclusa), 12
consumíveis/equipamentos/ferramentas, 8 criaturas novas, 6 saberes,
6 missões/encomendas novas + 4 missões de NPC, 5 eventos e 4 NPCs
novos. Tudo com uso real (custo, receita, drop, efeito ou encomenda)
e dados fora do código (`.tres`).

## Prova

Suíte inteira (16 testes, incluindo `test_expansao`) exit 0 sem
SCRIPT ERROR, cena principal headless limpa, partida do zero pelo
caminho real no `test_completo` (coletar sozinho, Ninho/Horta/
Fogueira, primeiro Guardião trabalhando, save/reabrir, Novo jogo
zerando sem Guardião).


## Sistemas todos (2026-12-27, pacote jogo-completo-sistemas-todos)

Ideias de sistemas adaptadas ao tema (mecânicas genéricas, nosso
jeito): Guardião Lutador (Seguir/Proteger a clareira/Caçar nas
outras ilhas, troca por E perto dele ou painel, reparo com
Essência); Logística com fila de tarefas e prioridades (colher
Horta P90, abastecer Fogueira/Comedouro/receita, depositar,
coletar; sem dois no mesmo alvo; devolvida perde prioridade;
painel Tarefas); criaturas do Comedouro (Esquilo/Tatu: coletam,
fome visível, comem Comida do estoque e produzem Adubo que acelera
a Horta); Desafios com recompensa uma vez só (painel Desafios);
máquina de estados em Espírito/Luma/Guardiões/criaturas/sombras;
aggro por ameaça com troca de alvo e retorno à área (Clareira
continua sem sombra); Tronco Flutuante entre Estações (saber
Logística Viva) levando carga entre Celeiros/ilhas; skills e
saberes com bônus numérico no painel; novos saberes Logística
Viva, Trato com Criaturas e Guarda da Floresta. Índice técnico:
[[Índice de classes campos e métodos]].
