---
tags: [jogo, recursos, design, planejado]
---

# Recursos

> **Estado**: Madeira e Pedra = [EXISTE no design] / [PLANEJADO no código]  
> Demais = [PLANEJADO]

---

## Recursos base (MVP)

| Recurso | Origem | Uso principal | Estado |
|---------|--------|---------------|--------|
| **Madeira** | Árvores (cortar com machado) | Construções básicas, combustível, ferramentas | [PLANEJADO] |
| **Pedra** | Rochas (minerar com picareta) | Máquinas, forno, paredes, ferramentas | [PLANEJADO] |

---

## Recursos futuros (pós-MVP)

| Recurso | Origem | Uso | Estado |
|---------|--------|-----|--------|
| Minério de ferro | Veios subterrâneos | Lingotes, equipamentos, esteiras | [PLANEJADO] |
| Fibra | Plantas/arbustos | Cordas, tecidos, filtros | [PLANEJADO] |
| Água | Poços/bombas | Refinaria, resfriamento, agricultura | [PLANEJADO] |
| Energia (kW) | Geradores (madeira→vapor, solar, etc.) | Máquinas, iluminação, automação | [PLANEJADO] |
| Óleo | Bombas/geológicas | Plástico, combustível avançado | [PLANEJADO] |
| Cristais | Geodas/cavernas | Tech avançada, upgrades | [PLANEJADO] |

---

## Design de recursos no mundo

### Nós de recurso [PLANEJADO]
- **Árvore**: 3-5 madeira, regenera em X min ou replantar
- **Rocha**: 2-4 pedra, finita (não regenera)
- **Veio de minério**: Infinito com máquina extratora
- **Poço d'água**: Infinito com bomba

### Interação Player [PLANEJADO]
- Chegar perto (raio ~30px)
- Tecla **E** ou **Clique** → animação de coleta (0.5-1s)
- Recurso vai para **Inventário** (ver [[Inventário|02 - Mecânicas e Sistemas/Inventário]])
- Ferramenta equipada afeta velocidade/quantidade (machado vs mão)

### Interação Worker [PLANEJADO]
- Ordem: "Coletar X no nó Y → levar ao depósito Z"
- Pathfinding via MovementSystem
- Chega no nó → animação coleta → inventário interno → volta ao depósito → descarrega → repete
- Se nó esgota → procura outro da mesma categoria ou espera ordem

---

## Dados de recursos (fora do código)

> Ver [[Arquitetura|03 - Técnico/Arquitetura]] — "Dados fora do código"

Arquivo sugerido: `resources/items.tres` (Resource) ou `data/items.json`

```gdscript
# Exemplo estrutura Resource
@resource("resource_item")
class_name ResourceItem extends Resource
@export var id: String          # "wood", "stone"
@export var nome: String        # "Madeira"
@export var icone: Texture2D
@export var stack_max: int = 999
@export var categoria: String   # "raw", "processed", "fuel", "tech"
@export var cor_ui: Color       # Para HUD
```

---

## Balanceamento inicial (rascunho)

| Item | Custo construção base | Tempo coleta manual | Qtd/worker/viagem |
|------|----------------------|---------------------|-------------------|
| Madeira | 10-50 | 1s/unidade | 10 |
| Pedra | 10-30 | 1.5s/unidade | 8 |

> Números placeholder — ajustar no playtest.

---

## Links

- [[01 - O Jogo/Visão geral|Visão geral]]
- [[01 - O Jogo/Loop principal|Loop principal]]
- [[02 - Mecânicas e Sistemas/Coleta|Coleta]] (próximo sistema)
- [[02 - Mecânicas e Sistemas/Inventário|Inventário]]
- [[03 - Técnico/Arquitetura|Arquitetura]] (dados fora do código)