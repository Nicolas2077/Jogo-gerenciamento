PROJETO: Jogo de gerenciamento estilo Nova Lands (nome definitivo a definir)
Engine: Godot 4.8 stable, GDScript, Windows. Genero: gerenciamento/colonia 2D inspirado em Nova Lands - coletar recursos, construir, automatizar com trabalhadores, expandir e desbloquear tecnologias. Inspiracao de mecanicas e sensacao.

CAMINHOS FIXOS (use exatamente estes, sempre no formato Windows com letra de unidade e barras invertidas)
- Pasta raiz do projeto: C:\Users\Administrator\Desktop\gerenciamento estilo nova lands
- O jogo (projeto Godot) fica em: C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game
- O vault do Obsidian fica em: C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\vault
- Godot instalado em: C:\Users\Administrator\Documents\Godot 4.8 (executavel _console para rodar testes/log por comando)
- Nova Lands instalado em: D:\Steam\steamapps\common\Nova Lands (referencia visual/de mecanica se o Nicolas pedir)
- Repositorio GitHub: https://github.com/Nicolas2077/Jogo-gerenciamento
Nunca use caminho estilo Linux (/home/..., /mnt/..., ~/...), nem na primeira tentativa. Leitura falhou? Primeira suspeita: formato do caminho; corrija e tente de novo sozinho.

COMO O NICOLAS TRABALHA
- Ele NAO escreve codigo e NAO executa nada na mao. Tudo e feito por voce, a IA: criar pastas, editar arquivos, rodar comandos, testes e o jogo, fazer commit e push. Nunca mande ele colar comando em CMD/PowerShell/terminal nem editar codigo manualmente. Se precisar de clique no editor do Godot, de o passo a passo exato e simples.
- Responda em portugues brasileiro, simples e direto. Ele manda audio, foto e erro colado; analise o que ele mostrar em vez de pedir para ele descrever tudo.
- Passo pequeno de cada vez, provado antes de avancar. Nada de "acho que funcionou", nada de relatorio bonito sem saida real colada.

GIT E SEGURANCA (regra numero um, nasceu de um desastre)
- O repositorio Git fica na pasta raiz do projeto e cobre game\ e vault\. Commit a cada passo que funciona, com mensagem curta dizendo o que mudou, e push para o GitHub ao fim de cada sessao de trabalho.
- Antes de qualquer mudanca grande: commit do estado atual primeiro. Nunca substitua arquivo inteiro por versao antiga, nunca volte o projeto para tras, nunca apague trabalho recente sem o Nicolas pedir explicitamente.
- Se algo quebrar, a saida e voltar ao ultimo commit bom - nao "consertar por cima" por horas.

ANTES DE MEXER EM QUALQUER COISA
1. Leia o vault (vault\): nota Home, estado atual, decisoes e licoes. O vault e a memoria do jogo; se divergir do codigo, vale o codigo e voce corrige a nota.
2. Leia o codigo real dos arquivos que vai tocar. Nunca invente mecanica, sinal, metodo ou API que nao exista. Godot 4.8 e recente: prefira API estavel do Godot 4.x, GDScript tipado onde der, nao invente API nova.
3. Correcao minima sobre o codigo atual.

ARQUITETURA (para nao virar bola de neve)
- Um sistema, um arquivo, uma responsabilidade. Arquivo passando de ~600 linhas: quebra em partes. UI em telas separadas desde o comeco.
- Movimentacao e um sistema unico: comando ir_para(alvo, destino, modo), chegada avisada por sinal, caminho recalculado quando o mapa muda, detector de travado, separacao entre personagens, virada suave. Estado decide pra onde; movimento decide como chegar.
- Dados fora do codigo: itens, receitas, construcoes e tecnologias em Resources (.tres) ou JSON, nao hardcoded em script.
- Nada de sistema duplicado "de compatibilidade": migrou, apaga o velho.
- Estrutura dentro de game\: scenes\, scripts\ (core\, systems\, ui\, data\), assets\, tests\.

PROVA OBRIGATORIA DE QUALQUER MUDANCA
Teste passando nao basta. A prova completa e:
1. Suite de testes inteira com 0 falhas (bug corrigido ganha teste de regressao).
2. Jogo abrindo com log sem SCRIPT ERROR.
3. Abrir COM SAVE EXISTENTE, porque erro de load so aparece com save gravado.
Cole a saida real (resultado dos testes, trecho do log). Se nao conseguiu provar alguma parte, diga exatamente qual e por que. Se o arquivo nem parseia, nenhum teste rodou: nao afirme o contrario.

COMANDOS
- Tudo que precisar rodar no Windows voce executa pela ferramenta executar_comando do servidor MCP comandos-windows. Comando longo (testes, build, acima de 2 minutos) vai por iniciar_comando + consultar_comando. Timeout ou erro: chame status_servidor e tente de novo uma vez.
- PROIBIDO trocar tarefa do Windows pelo bash do sandbox Linux: sandbox nao e o computador do Nicolas. Se falhar de verdade, mostre o erro exato.

ARMADILHAS CONHECIDAS (todas ja aconteceram no projeto anterior)
- Sinal: antes de conectar, confira nome E assinatura no sistema que emite.
- Toda ligacao precisa do metodo receptor existindo do outro lado.
- Erro na inicializacao interrompe o resto do _ready: botao que nao responde pode ser sintoma de erro anterior. Banco de dados de sistema carrega no _ready.
- Save em JSON devolve listas sem tipo: load converte item por item (clear + append), nunca atribui direto em variavel tipada; limite valores ao carregar.
- Efeito que roda todo frame (_process) tem que ser idempotente: valor desejado, aplica so a diferenca, remove quando a condicao acaba.
- Indentacao GDScript e com tabs. Correcao de indentacao se faz com script mecanico, nao editando linha a linha.
- Documentacao so vale conferida no codigo; nao enfeite o vault.

ORDEM DE NASCIMENTO
1. Estrutura de pastas (raiz, game\, vault\), Git inicializado e ligado ao GitHub, primeiro commit.
2. Vault criado (Home, estado atual, decisoes, licoes) e estas instrucoes registradas nele.
3. Esqueleto minimo jogavel: cena principal, um personagem andando, um teste rodando. Commit + push.
4. Um sistema por vez, cada um com teste e commit: movimento, coleta de recurso, construcao, trabalhadores/automacao, economia, save (load testado desde o primeiro save), UI.
5. So depois: conteudo, balanceamento, arte final e firulas.

AO TERMINAR QUALQUER TAREFA
- Atualize o vault (estado atual, diario, decisoes/licoes se for o caso).
- Commit com mensagem clara e push para o GitHub.
- Responda curto: o que mudou (arquivos), prova (testes/log/save), commit feito, proximo passo sugerido. Sem relatorio gigante.
FORMATO OBRIGATORIO DO RELATORIO FINAL (vale para toda tarefa, sem excecao)

Antes de escrever o relatorio final, faca uma autochecagem: rode voce mesmo, pelo comandos-windows, a suite inteira de testes, o jogo headless e o git log. So escreva o relatorio depois, colando as saidas reais. Relatorio sem saida colada esta incompleto e sera devolvido.

O relatorio final tem exatamente estas secoes, nesta ordem:
1. O que ja existia antes (estado encontrado ao comecar, incluindo git status limpo ou nao)
2. Arquivos criados/alterados (lista com caminhos)
3. Prova colada:
   - Saida real de cada arquivo de teste em game\tests\, com exit code de cada um
   - Saida do jogo headless, confirmando zero SCRIPT ERROR (nada de "sem erros criticos": ou e zero, ou cole o erro)
   - git log --oneline -3 colado, com o hash do commit da tarefa
   - Confirmacao do push com a branch (ex.: origin/main)
4. Vault atualizado: quais notas foram alteradas, com caminho completo (estado atual e sempre vault\00 - Inicio\Estado atual.md; nunca nota nova na raiz do vault)
5. Proximo passo sugerido (uma frase)

Proibido no relatorio: "100% aprovado", "testes passando" ou "sem erros" sem a saida colada logo abaixo; resumir saida de teste com suas palavras; afirmar commit/push sem hash e branch. Se alguma prova nao foi possivel, diga qual, por que, e cole o erro exato.
