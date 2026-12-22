---
tags: [jogo, visao-geral, design]
---

# Visão Geral

## Conceito

Jogo de **gerenciamento/colônia 2D** inspirado em **Nova Lands**:
- Coletar recursos (madeira, pedra, futuros)
- Construir edifícios e máquinas
- Automatizar com **trabalhadores** (workers) que executam tarefas
- Expandir a base para novas ilhas/áreas
- Desbloquear **tecnologias** que abrem novas construções, receitas, automações

**Inspiração de mecânica e sensação** — **NÃO copiar** código, arte, textos, nomes ou assets do Nova Lands.

---

## Gênero e referências

| Referência | O que pegamos | O que NÃO pegamos |
|------------|---------------|-------------------|
| Nova Lands | Loop: coletar → construir → automatizar → expandir → tech; workers fofos; sensação de progressão constante | Arte, nomes, textos, código, balanceamento exato |
| Factorio | Automação, esteiras, logística (simplificado) | Complexidade 3D, blueprints, circuitos |
| Stardew Valley | Coleta manual relaxante, ferramentas, inventário | RPG, relacionamentos, estações |
| Forager | Expansão de ilhas, tech tree simples | Idle/clicker, prestige |

---

## Pilares do design

1. **Coleta manual → Automação gradual**  
   Começa o jogador coletando na mão. Conforme constrói, workers assumem. Transição suave.

2. **Um sistema, um arquivo**  
   Movimento, Coleta, Inventário, Save, etc. — cada um em seu script/recurso. Limite ~600 linhas.

3. **Dados fora do código**  
   Itens, receitas, construções, tecnologias em **Resources (.tres) ou JSON** — não hardcoded.

4. **Save testado desde o primeiro save**  
   JSON sem tipo → load converte item por item (clear + append). Abrir com save existente é obrigatório na prova.

5. **Passo pequeno, provado antes de avançar**  
   Commit a cada passo que funciona. Testes + log limpo + abrir com save = prova completa.

---

## Loop principal (resumo)

Ver [[Loop principal|01 - O Jogo/Loop principal]] para detalhe.

1. **Explorar/Coletar** — Player anda, coleta recursos no mundo
2. **Construir** — Gasta recursos → coloca edifício
3. **Automatizar** — Atribui worker a tarefa (coletar, transportar, operar)
4. **Expandir** — Desbloqueia nova área/ilha com recursos/tech
5. **Pesquisar** — Gasta recursos/itens → desbloqueia tech → novas construções/receitas
6. **Repetir** — Escala: mais workers, mais automação, logística mais complexa

---

## Recursos base (inicial)

Ver [[Recursos|01 - O Jogo/Recursos]].

- **Madeira** — árvores, base para construções iniciais
- **Pedra** — rochas, base para máquinas/ferramentas
- **[PLANEJADO]** Minério, fibra, água, energia, etc.

---

## Trabalhadores (workers)

Ver [[Trabalhadores|01 - O Jogo/Trabalhadores]].

- Entidade que executa **uma tarefa por vez**
- Usa **MovementSystem** para ir até alvos
- Estados: ocioso → indo → executando → voltando → ocioso
- Futuro: filas de tarefas, prioridades, especializações

---

## Tecnologias e progressão

Ver [[Tecnologias e progressão|01 - O Jogo/Tecnologias e progressão]].

- Árvore linear/ramificada simples
- Nó = desbloqueio (construção, receita, upgrade, worker slot)
- Custo: recursos + itens de pesquisa
- [PLANEJADO] — sem implementação ainda

---

## Dúvidas de design em aberto

Ver [[Dúvidas para o Nicolas|01 - O Jogo/Dúvidas para o Nicolas]].

- Grid vs livre para colocação?
- Esteiras/logística ou só workers ponto-a-ponto?
- Combate ou puramente pacífico?
- Multiplayer? (Não no MVP)