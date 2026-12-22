---
tags: [jogo, duvidas, design, decisoes-pendentes]
---

# Dúvidas para o Nicolas

> **Regra**: Perguntas de design em aberto. **Não inventar resposta** — registrar aqui e aguardar decisão.  
> Quando decididas → mover para [[04 - Decisões e Histórico/Decisões|Decisões]] com data e motivo.

---

## 1. Colocação de construções: Grid vs Livre

**Pergunta**: Edifícios snapam em grid (tilemap 32x32) ou colocação livre (qualquer posição, rotação livre)?

**Impacto**:
- Grid: pathfinding mais fácil, alinhamento visual, snap óbvio
- Livre: mais orgânico, mais complexo (collision, pathfinding, separação)

**Contexto**: MovementSystem já usa separação por raio. Grid simplifica validação de "pode colocar aqui".

---

## 2. Logística: Esteiras/Transportadores vs Workers ponto-a-ponto

**Pergunta**: Itens movem-se por esteiras/tubos (Factorio-style) ou só workers carregando de A para B?

**Impacto**:
- Esteiras: sistema novo complexo (direção, throughput, junções, splitters)
- Workers only: mais simples, usa MovementSystem existente, escalável com mais workers

**Contexto**: Nova Lands usa workers fofos carregando itens. Esteiras podem vir depois ou não.

---

## 3. Combate: Sim ou Não?

**Pergunta**: Haverá inimigos/combate ou jogo puramente pacífico/builder?

**Impacto**:
- Sim: torres, paredes, vida do player/worker, loot de inimigos, balanceamento
- Não: foco 100% em logística/produção/expansão, mais relaxante

**Contexto**: Nova Lands tem inimigos simples. Pode ser opcional (modo pacífico).

---

## 4. Multiplayer?

**Pergunta**: Coop local/online no roadmap?

**Impacto**:
- Sim: sincronização de estado, save compartilhado, latency, muito trabalho extra
- Não (MVP): single-player apenas, arquitetura mais simples

**Decisão provisória**: **Não no MVP**. Single-player first.

---

## 5. Perspectiva e Arte: Top-down vs Isométrico

**Pergunta**: Visão puramente top-down (atual) ou isométrico falso?

**Impacto**:
- Top-down: sprites simples, rotação suave já implementada, mais fácil
- Isométrico: assets mais complexos, sorting Y, movimento em 8 direções

**Contexto**: Atual é top-down com rotação suave. Manter top-down simplifica.

---

## 6. Inventário do Player: Slots limitados ou Ilimitado?

**Pergunta**: Player tem grid de inventário (ex: 20 slots) ou "bolso infinito" estilo Nova Lands?

**Impacto**:
- Limitado: decisões de o que levar, baús importantes, UI de inventário
- Ilimitado: menos atrito, foco em automação, UI mais simples

---

## 7. Ferramentas: Durabilidade ou Tier apenas?

**Pergunta**: Machados/picarelas têm durabilidade (gastam, quebram) ou só tier (madeira → pedra → ferro → ouro)?

**Impacto**:
- Durabilidade: loop de crafting contínuo, recurso sink
- Tier only: progressão clara, menos micro-gestão

---

## 8. Regeneração de recursos no mundo

**Pergunta**: Árvores/rochas regeneram sozinhas, precisam replantar, ou são finitas?

**Impacto**:
- Regeneram: infinito, menos pressão, pode trivializar expansão
- Replantar: player gerencia floresta, loop extra
- Finitas: força expansão para novas ilhas, pressão real

---

## 9. Tech Tree: Linear, Ramificada ou Grafo livre?

**Pergunta**: Estrutura da árvore de tecnologias.

**Opções**:
- Linear: A → B → C → D (simples, guiado)
- Ramificada: tronco + ramos opcionais (escolha de especialização)
- Grafo livre: qualquer nó conecta a qualquer (complexo, permite builds variados)

---

## 10. Save/Load: Slot único ou múltiplos? Auto-save?

**Pergunta**: Quantos saves? Auto-save a cada X min? Save manual só?

**Impacto**:
- Múltiplos + auto: mais seguro, mais código
- Único + manual: simples, risco de perder progresso

---

## 11. Tempo: Tempo real ou por turnos/dias?

**Pergunta**: Jogo roda em tempo real contínuo (atual) ou tem ciclos dia/noite, estações, pausa?

**Contexto**: Atual é tempo real contínuo. Day/night afeta: spawn de recursos, comportamento workers, visibilidade.

---

## 12. Modding / Data-driven: Quão exposto?

**Pergunta**: Itens, receitas, buildings, techs em JSON/tres editáveis pelo jogador (modding) ou compilado?

**Impacto**:
- Data-driven (JSON/tres): modding fácil, balanceamento sem recompilar, save compatível
- Hardcoded: mais rápido pra dev, mais difícil pra modder

**Decisão provisória**: **Data-driven** (já definido em [[Arquitetura|03 - Técnico/Arquitetura]]).

---

## 13. UI: Godot UI (Control nodes) ou ImGui/Custom?

**Pergunta**: Usar Control nodes nativos do Godot ou biblioteca custom/ImGui?

**Contexto**: Godot 4 UI melhorou muito. Control nodes nativos = integração total, temas, acessibilidade.

---

## 14. Áudio: Escopo MVP

**Pergunta**: Som/Música no MVP ou só depois?

**Impacto**: AudioStreamPlayer, bus, mix — trabalho extra. Pode deixar para pós-MVP.

---

## 15. Localização: Português apenas ou multi-idioma?

**Pergunta**: Preparar sistema i18n desde agora ou só PT-BR no MVP?

**Impacto**: `TranslationServer`, CSV/PO files, font fallbacks. PT-BR only = mais simples.

---

## Como resolver

1. Nicolas escolhe → registro em [[04 - Decisões e Histórico/Decisões|Decisões]] com data/motivo
2. Atualizo docs afetados (Visão geral, Loop, sistemas)
3. Implemento seguindo a decisão
4. Se mudar de ideia depois → nova decisão, migra código, apaga velho