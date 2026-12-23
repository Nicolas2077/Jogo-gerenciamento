# Decisões

- Godot 4.8 stable, GDScript, Windows
- Um sistema, um arquivo, uma responsabilidade; arquivo >600 linhas → quebrar
- UI em telas separadas desde o início
- Movimento: sistema único com `ir_para(alvo, destino, modo)`, chegada por sinal, recálculo quando mapa muda, detector de travado, separação entre personagens, virada suave
- Dados fora do código: itens, receitas, construções, tecnologias em Resources (.tres) ou JSON
- Nada de sistema duplicado "de compatibilidade": migrou, apaga o velho
- Estrutura: scenes/, scripts/(core, systems, ui, data), assets/, tests/
- Git na raiz cobrindo game/ e vault/, commit a cada passo que funciona, push ao fim de cada sessão
- Prova obrigatória: testes 0 falhas, Godot headless sem SCRIPT ERROR, load com save existente
- Save JSON: listas sem tipo → load converte item por item (clear + append), limita valores
- Efeito em _process: idempotente, valor desejado, aplica diferença, remove quando condição acaba
- Indentação GDScript: tabs apenas
