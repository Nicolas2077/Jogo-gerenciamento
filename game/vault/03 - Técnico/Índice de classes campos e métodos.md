---
tags: [tecnico, indice, codigo]
---

# Índice de classes, campos e métodos

> Gerado do código real do Espírito da Floresta em 2026-12-27
> (pacote sistemas-todos). Para futuras conversas: leia esta nota
> para saber onde cada sistema mora antes de mexer. Regra da casa:
> nenhum script depende de `class_name` para funcionar — quem usa
> faz `preload` do caminho, para não quebrar com cache de classes.

## Sistemas novos deste pacote

- **Máquina de estados** (`scripts/systems/maquina_estados.gd`): Espírito, Luma, Guardiões, criaturas e sombras têm `maquina`, `estado_atual()`, `definir_estado()` e histórico de transições (parado, movendo, vagando, perseguindo, coletando, construindo, atacando, fugindo, esperando, caído...).
- **Logística** (`scripts/systems/logistica_sistema.gd`, nó `LogisticaSystem`): fila de tarefas com prioridades; Guardião livre pega a maior; sem dois no mesmo alvo; devolvida perde prioridade; painel Tarefas; Tronco Flutuante entre estações.
- **Guardião Lutador** (`scripts/core/worker.gd` + `oficina_sistema.gd`): modos `lutar_seguir`, `lutar_proteger`, `lutar_cacar`, reparo com Essência (`reparar()`, `custo_reparo()`).
- **Criaturas** (`scripts/core/criatura.gd`, `scripts/systems/criaturas_sistema.gd`): Comedouro atrai Esquilo/Tatu; fome visível; comem e produzem Adubo (`fazenda.aplicar_adubo()`).
- **Desafios** (`scripts/systems/desafios_sistema.gd`, nó `DesafiosSystem`): metas com recompensa uma vez só (`desafio_pago_<id>` no inventário/save).
- **Aggro** (`scripts/core/inimigo.gd`): `registrar_ameaca(alvo, qtd)`, comportamento passivo/passivo-agressivo/agressivo, volta à `origem` sem alvo. Nenhuma sombra nasce na Clareira.
- **Transporte** (`scripts/core/transporte.gd`): Tronco Flutuante leva até 10 itens entre Estações do Tronco Flutuante (saber Logística Viva).
- **Sprite do Espírito** (`scripts/visuals/character_visual.gd`): AnimatedSprite2D; usa `assets/sprites/personagens/espiritodofogo.png` no Player se o arquivo existir; Guardiões/Lutador desenhados.

## Scripts do jogo (campos e métodos principais)

### `scripts/core/building.gd` — BuildingNode
- Campos: `building_id`, `estoque_comida`, `estoque`
- Métodos: `estoque_total()`

### `scripts/core/criatura.gd`
- Constantes: `MaquinaEstados`, `IlhaSystemScript`
- Campos: `nome_criatura`, `especie`, `vida_maxima`, `vida`, `fome`, `maquina`, `carregando_id`, `carregando_qtd`
- Métodos: `estado_atual()`, `definir_estado()`, `get_speed()`, `receber_dano()`, `salvar_estado()`

### `scripts/core/fada.gd`
- Constantes: `MaquinaEstados`, `RAIO_AJUDA`, `PAUSA_ENTRE_COLETAS`, `VELOCIDADE`
- Campos: `nome_fada`, `maquina`, `coletas`, `falas_vistas`
- Métodos: `estado_atual()`, `definir_estado()`, `falar()`, `salvar_estado()`, `carregar_estado()`, `zerar()`

### `scripts/core/fazenda.gd` — Fazenda
- Constantes: `ESTAGIO_PRONTO`, `NOMES_ESTAGIOS`
- Campos: `tempo_crescimento`, `comida_por_colheita`
- Métodos: `aplicar_adubo()`, `colher()`, `progresso_item()`, `esta_pronta()`, `nome_estagio()`

### `scripts/core/inimigo.gd` — Inimigo
- Constantes: `IlhaSystemScript`, `MaquinaEstados`
- Campos: `vida_maxima`, `dano`, `speed`, `alcance_ataque`, `intervalo_ataque`, `vida`, `eh_chefe`, `tipo_id`, `definicao`, `maquina`, `comportamento`, `origem`
- Métodos: `estado_atual()`, `definir_estado()`, `registrar_ameaca()`, `ameaca_de()`, `alvo_atual()`, `aplicar_definicao()`, `get_speed()`, `receber_dano()`

### `scripts/core/item_chao.gd`
- Campos: `item_id`, `quantidade`

### `scripts/core/player.gd` — Player
- Constantes: `IlhaSystemScript`, `MaquinaEstados`
- Campos: `speed`, `vida_maxima`, `vida`, `folego`, `maquina`
- Métodos: `progresso_coleta()`, `estado_atual()`, `definir_estado()`, `folego_maximo()`, `get_speed()`, `receber_dano()`, `handle_click()`, `atacar_inimigo()`, `ir_para_recurso()`, `ir_para_fazenda()`

### `scripts/core/producao.gd` — Producao
- Métodos: `produzir_ciclo()`, `converter_comida()`, `progresso_item()`, `defender()`

### `scripts/core/transporte.gd`
- Constantes: `MaquinaEstados`, `IlhaSystemScript`
- Campos: `carga`, `origem`, `destino`, `velocidade`, `maquina`
- Métodos: `estado_atual()`, `carga_total()`, `iniciar()`

### `scripts/core/worker.gd` — AutonomousWorker
- Constantes: `IlhaSystemScript`, `MaquinaEstados`
- Campos: `speed`, `worker_color`, `vida_maxima`, `vida`, `eh_robo`, `desligado`, `ordem`, `eh_lutador`, `maquina`, `experiencia`
- Métodos: `nivel_especializacao()`, `estado_atual()`, `definir_estado()`, `modo_luta()`, `nome_modo()`, `custo_reparo()`, `reparar()`, `definir_ordem()`, `get_speed()`, `receber_dano()`, `item_carregado_id()`

### `scripts/data/building_definition.gd` — BuildingDefinition
- Campos: `id`, `nome`, `descricao`, `efeito`, `custo`, `tamanho`, `cor`, `producao_id`, `producao_qtd`, `producao_intervalo`, `consome_id`, `consome_qtd`, `producao_alternativa_id`, `raio_efeito`, `bonus_limite_guardioes`, `bonus_capacidade`, `raio_folego`, `dano_defesa`, `raio_defesa`, `conversao_comida_qtd`

### `scripts/data/consumivel_definition.gd` — ConsumivelDefinition
- Campos: `id`, `nome`, `descricao`, `efeito`, `custo`, `requer_construcao`, `cura_vida`, `recarga_folego`, `ganha_essencia`, `buff_dano_tiros`, `cor`

### `scripts/data/contratacao_definition.gd` — ContratacaoDefinition
- Campos: `custo`

### `scripts/data/encomenda_definition.gd` — EncomendaDefinition
- Campos: `id`, `titulo`, `descricao`, `entrega`, `recompensa`, `prazo_segundos`

### `scripts/data/equipamento_definition.gd` — EquipamentoDefinition
- Campos: `id`, `nome`, `tipo`, `descricao`, `custo`, `dano`, `alcance`, `defesa`, `bonus_folego`, `cor`

### `scripts/data/espirito_definition.gd` — EspiritoDefinition
- Campos: `folego_maximo`, `dreno_por_segundo`, `recarga_base_por_segundo`, `raio_base`, `bonus_por_coleta`, `essencia_folego`, `limiar_consumo`, `multiplicador_lento`, `dano_sem_folego_intervalo`

### `scripts/data/evento_definition.gd` — EventoDefinition
- Campos: `id`, `nome`, `descricao`, `duracao`

### `scripts/data/ferramenta_definition.gd` — FerramentaDefinition
- Campos: `id`, `nome`, `descricao`, `efeito`, `custo`, `tipo_recurso_afetado`, `bonus_velocidade`, `dano`, `alcance`, `requer_construcao`

### `scripts/data/habilidade_definition.gd` — HabilidadeDefinition
- Campos: `id`, `nome`, `ramo`, `descricao`, `custo`, `requisito`, `exclui`, `coluna`, `linha`

### `scripts/data/inimigo_definition.gd` — InimigoDefinition
- Campos: `id`, `nome`, `vida_maxima`, `dano`, `velocidade`, `alcance_ataque`, `intervalo_ataque`, `cor`, `drop`, `cospe`, `alcance_cuspe`

### `scripts/data/missao_definition.gd` — MissaoDefinition
- Campos: `id`, `titulo`, `descricao`, `entrega_id`, `entrega_qtd`, `recompensa`

### `scripts/data/npc_definition.gd` — NpcDefinition
- Campos: `id`, `nome`, `papel`, `cor`, `falas_antes`, `falas_durante`, `falas_depois`, `falas_ambiente`, `missao_titulo`, `entrega_id`, `entrega_qtd`, `recompensa`

### `scripts/data/objetivo_definition.gd` — ObjetivoDefinition
- Campos: `id`, `tipo`, `alvo_id`, `quantidade`, `descricao`, `recompensa`

### `scripts/data/resource_definition.gd` — ResourceDefinition
- Campos: `id`, `nome`, `tempo_coleta`, `quantidade_padrao`, `quantidade_maxima`, `tempo_regen`, `cor`

### `scripts/data/robo_definition.gd` — RoboDefinition
- Campos: `custo_base`, `custo_crescimento`, `intervalo_essencia`, `velocidade`, `vida_maxima`

### `scripts/data/tecnologia_definition.gd` — TecnologiaDefinition
- Campos: `id`, `nome`, `descricao`, `efeito`, `custo`

### `scripts/systems/clima_sistema.gd` — ClimaSystem
- Campos: `intervalo_clima`, `duracao_chuva`, `chance_chuva`, `chovendo`
- Métodos: `comecar_chuva()`, `parar_chuva()`

### `scripts/systems/construcao_sistema.gd` — ConstrucaoSystem
- Constantes: `IlhaSystemScript`, `IDS_CONSTRUCOES`
- Campos: `building_definitions`, `modo_construcao_ativo`, `limite_guardioes`
- Métodos: `guardioes_atual()`, `iniciar_modo_construcao()`, `cancelar_modo_construcao()`, `iniciar_mover_construcao()`, `esta_movendo()`, `tem_construcao()`, `criar_no_construcao()`

### `scripts/systems/consumiveis_sistema.gd` — ConsumiveisSystem
- Constantes: `IDS`
- Campos: `definicoes`
- Métodos: `quantidade()`, `nome_construcao()`, `pode_craftar()`, `craftar()`, `usar()`

### `scripts/systems/criaturas_sistema.gd`
- Constantes: `ESPECIES`
- Métodos: `criaturas()`, `garantir_criaturas()`, `criar_criatura()`, `restaurar()`, `zerar()`

### `scripts/systems/desafios_sistema.gd`
- Constantes: `DESAFIOS`
- Métodos: `definir_suspenso()`, `metrica_atual()`, `pago()`, `verificar()`, `proximo_texto()`, `desafios_texto()`

### `scripts/systems/dia_noite_sistema.gd` — DiaNoiteSystem
- Campos: `duracao_ciclo`, `fracao_dia`, `tempo`, `dia`
- Métodos: `eh_noite()`, `nome_periodo()`, `definir_noite()`, `definir_dia()`

### `scripts/systems/dialogo_sistema.gd` — DialogoSystem
- Constantes: `IDS`
- Campos: `definicoes`
- Métodos: `aberto()`, `npc_atual()`, `estado_npc()`, `iniciar()`, `texto_atual()`, `avancar()`, `fechar()`

### `scripts/systems/encomendas_sistema.gd` — EncomendasSystem
- Campos: `encomendas`
- Métodos: `indice()`, `ativa()`, `prazo_restante()`, `atual()`, `texto_hud()`, `interagir()`, `avancar_prazo()`

### `scripts/systems/equipamentos_sistema.gd` — EquipamentosSystem
- Constantes: `CATALOGO`
- Campos: `definicoes`
- Métodos: `tem()`, `equipado_id()`, `equipado()`, `equipar()`, `defesa_total()`, `bonus_folego_total()`

### `scripts/systems/eventos_sistema.gd` — EventosSystem
- Constantes: `IDS`
- Campos: `definicoes`
- Métodos: `ativo()`, `nome_ativo()`, `disparar()`, `interagir_mercador()`, `zerar()`

### `scripts/systems/ferramenta_sistema.gd` — FerramentaSystem
- Campos: `definicoes`
- Métodos: `tem()`, `bonus_multiplicador()`, `custo_de()`, `pode_comprar()`, `comprar()`

### `scripts/systems/geracao_recursos.gd` — GeracaoRecursos
- Constantes: `ResourceNodeScript`
- Campos: `qtd_arvores`, `qtd_pedras`, `seed`

### `scripts/systems/habilidades_sistema.gd` — HabilidadesSystem
- Constantes: `IDS`
- Campos: `definicoes`
- Métodos: `tem()`, `pode_comprar()`, `comprar()`, `bonus_texto()`

### `scripts/systems/ilha_sistema.gd` — IlhaSystem
- Constantes: `AGUA_X0`, `AGUA_X1`, `AGUA2_X0`, `AGUA2_X1`, `PONTE_CENTRO`, `PONTE2_CENTRO`, `PONTE_MEIA_ALTURA`, `MAPA_LARGURA`, `MAPA_ALTURA`, `PONTES`, `FAIXAS`, `NOMES_ILHAS`
- Métodos: `lado()`, `nome_ilha()`, `centro_ponte()`, `tem_ponte()`, `pontes_estado()`, `alcancavel()`, `rota()`, `rota_com_pontes()`

### `scripts/systems/inimigos_sistema.gd` — InimigosSystem
- Constantes: `IlhaSystemScript`, `TIPOS_POR_ILHA`, `VARIANTES_POR_ILHA`, `CENTROS_ILHAS`
- Campos: `intervalo_surgimento`, `primeiro_surgimento`, `maximo_inimigos`
- Métodos: `surgir()`, `spawn_da_ilha()`, `spawn_inimigo()`

### `scripts/systems/inventario.gd` — InventarioSystem
- Constantes: `CAPACIDADE_BASE`, `_CONTADORES`, `SLOTS_MOCHILA_BASE`, `UPGRADES_MOCHILA`, `_NAO_MOCHILA`
- Métodos: `adicionar()`, `remover()`, `consultar()`, `limpar()`, `capacidade()`, `armazenamento_usado()`, `adicionar_automatico()`, `eh_item_mochila()`, `tem_upgrade_mochila()`, `nome_mochila()`, `pode_comprar_upgrade_mochila()`, `comprar_upgrade_mochila()`, `slots_mochila()`, `tipos_na_mochila()`, `pode_pegar()`, `pegar()`, `dropar_no_chao()`, `pegar_ou_chao()`, `jogar_fora()`, `auto_coleta()`, `alternar_auto_coleta()`, `slots_celeiro()`, `tem_celeiro()`, `tipos_no_celeiro()`

### `scripts/systems/logistica_sistema.gd`
- Constantes: `PRIORIDADES`
- Métodos: `atualizar_tarefas()`, `tarefas()`, `tarefas_livres()`, `atribuir()`, `concluir()`, `devolver()`, `devolver_do_guardiao()`, `tarefas_texto()`, `transporte_texto()`, `salvar_estado()`, `zerar()`

### `scripts/systems/maquina_estados.gd`
- Constantes: `ESTADOS`
- Campos: `atual`, `anterior`, `historico`, `tempo_no_estado`
- Métodos: `definir()`, `avancar()`, `esta_em()`, `passou_por()`

### `scripts/systems/missoes_sistema.gd` — MissoesSystem
- Campos: `missoes`
- Métodos: `indice()`, `ativa()`, `missao_atual()`, `texto_hud()`, `interagir()`

### `scripts/systems/movimento.gd`
- Constantes: `IlhaSystemScript`, `STUCK_TIME`, `STUCK_THRESHOLD`, `SEPARATION_RADIUS`, `SEPARATION_STRENGTH`, `TURN_SPEED`
- Métodos: `ir_para()`, `parar()`

### `scripts/systems/objetivo_sistema.gd` — ObjetivoSystem
- Métodos: `obter_objetivo_atual()`, `tem_objetivo_ativo()`, `salvar_estado()`, `carregar_estado()`, `zerar()`

### `scripts/systems/oficina_sistema.gd` — OficinaSystem
- Constantes: `IlhaSystemScript`, `RECEITAS`
- Métodos: `tem_oficina()`, `guardioes()`, `robos()`, `custo_guardiao()`, `produzir()`, `fila_tamanho()`, `avancar_producao()`, `progresso_item()`, `montar_guardiao()`, `montar_robo()`, `custo_lutador()`, `montar_lutador()`, `transformar_lutador()`, `zerar()`

### `scripts/systems/recurso.gd` — ResourceNode
- Constantes: `IlhaSystemScript`
- Campos: `resource_id`, `quantidade_restante`, `definition`
- Métodos: `coletar()`, `definir_quantidade()`

### `scripts/systems/save_system.gd`
- Constantes: `SAVE_PATH`, `SAVE_VERSION`, `AUTO_SAVE_INTERVAL`, `LIMITE_BASE`
- Métodos: `salvar()`, `carregar()`, `novo_jogo()`

### `scripts/systems/tecnologia_sistema.gd` — TecnologiaSystem
- Constantes: `TEMPO_PESQUISA`
- Campos: `definicoes`
- Métodos: `pesquisada()`, `custo_efetivo()`, `pode_pesquisar()`, `pesquisar()`, `avancar_pesquisa()`, `progresso_item()`, `bonus_texto()`

### `scripts/systems/xp_sistema.gd`
- Constantes: `XP_POR_UNIDADE_COLETADA`, `XP_CONSTRUIR`, `XP_OBJETIVO`, `XP_SOMBRA`, `XP_CHEFE`, `RECURSOS_QUE_DAO_XP`
- Campos: `nivel`, `xp`, `pontos`
- Métodos: `xp_necessario()`, `ganhar()`, `tem_ponto()`, `consumir_ponto()`, `definir_suspenso()`, `salvar_estado()`, `carregar_estado()`, `zerar()`

### `scripts/ui/inventario_ui.gd`

### `scripts/visuals/anciao_visual.gd`

### `scripts/visuals/building_visual.gd`
- Campos: `building_id`, `is_ghost`, `valido`, `estagio_fazenda`
- Métodos: `set_valido()`

### `scripts/visuals/camera_follow.gd`
- Campos: `map_size`, `smoothing`, `follow_player`

### `scripts/visuals/character_visual.gd`
- Campos: `body_color`, `head_color`
- Métodos: `draw_ellipse_custom()`

### `scripts/visuals/click_marker.gd`
- Métodos: `add_marker()`

### `scripts/visuals/ground_visual.gd`
- Constantes: `BIOMAS`, `LIMITES`, `FAIXAS_AGUA`
- Campos: `map_size`, `tile_size`

### `scripts/visuals/hud_visual.gd`
- Constantes: `_NOMES_ITEM`, `_CATEGORIAS`, `_BOTAO_CONSTRUCAO`, `_IconeDesenhado`
- Métodos: `opcoes_contextuais()`, `executar_contextual()`, `mostrar_ordens()`, `nivel_clareira()`, `selecionar_slot()`, `item_slot_selecionado()`, `jogar_fora_selecionado()`, `usar_selecionado()`

### `scripts/visuals/icon_desenhado.gd`
- Campos: `tipo`, `cor`

### `scripts/visuals/inimigo_visual.gd`

### `scripts/visuals/item_carregado_visual.gd`
- Campos: `item_id`, `quantidade`
- Métodos: `definir()`

### `scripts/visuals/npc_visual.gd`
- Campos: `npc_id`

### `scripts/visuals/resource_visual.gd`
- Campos: `resource_type`
- Métodos: `connect_signals()`, `trigger_collect_effect()`
