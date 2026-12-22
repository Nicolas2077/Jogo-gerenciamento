---
tags: [tecnico, testes, tdd, headless]
---

# Testes

## Como rodar a suite

### Comando único (roda todos)
```cmd
cd "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
"C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe" --headless --script res://tests/test_main.gd
"C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe" --headless --script res://tests/test_movimento.gd
```

### Via PowerShell (um comando)
```powershell
$godot = "C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
$project = "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
& $godot --path $project --headless --script res://tests/test_main.gd
& $godot --path $project --headless --script res://tests/test_movimento.gd
```

> **Sempre use o executável `_console`** — devolve saída em texto, não abre janela.

---

## Estrutura dos testes

| Teste | Arquivo | Tipo | O que valida |
|-------|---------|------|--------------|
| Main | `test_main.gd` | Smoke | Cena carrega, Player existe, script anexado |
| Movimento | `test_movimento.gd` | Integração | 4 cenários: chegar, parar, travado, separação |
| Coleta | `test_coleta.gd` | [PLANEJADO] | Player coleta, Worker coleta+entrega, ferramenta afeta |
| Inventário | `test_inventario.gd` | [PLANEJADO] | Add/remove, stack, transfer, save/load roundtrip |
| Save | `test_save.gd` | [PLANEJADO] | Save/load Player, Worker, Nós, Buildings, Tech, migração |
| Worker AI | `test_worker_ai.gd` | [PLANEJADO] | Fila tarefas, estados, prioridades, cancelamento |

---

## Padrão de teste (SceneTree headless)

```gdscript
#!/usr/bin/env -S godot --headless --script

@tool
extends SceneTree

func _initialize():
	print("=== Testes <Nome> ===")
	
	# 1. Carrega cena principal
	var scene = load("res://scenes/main.tscn")
	if not scene:
		push_error("Falha ao carregar cena")
		quit(1)
	
	var main = scene.instantiate()
	get_root().add_child(main)
	
	# 2. Pega sistemas/nós necessários
	var sistema = main.get_node("Sistema")
	var alvo = main.get_node("Alvo")
	
	if not sistema or not alvo:
		push_error("Nós não encontrados")
		quit(1)
	
	# 3. Conecta sinais para observar
	sistema.sinal.connect(_on_sinal)
	
	# 4. Inicia cenário de teste
	_test_stage = 1
	_alvo.global_position = Vector2(0, 0)
	sistema.acao(_alvo, parametros)
	
func _on_sinal(param):
	# Contadores, logs
	pass

func _physics_process(delta: float) -> bool:
	# Máquina de estados do teste
	match _test_stage:
		1:
			if condicao_passa:
				print("PASS: Teste 1 - ...")
				_test_stage = 2
				# Setup próximo teste
			elif condicao_falha:
				push_error("FAIL T1: ...")
				quit(1)
		2:
			# ...
	
	return false  # Não processar input padrão

# Exit codes: 0 = sucesso, 1 = falha
```

---

## Prova Obrigatória (para QUALQUER mudança)

> **Teste passando não basta.** A prova completa é:

1. **Suite de testes inteira com 0 falhas**  
   - Bug corrigido → ganha teste de regressão
   - Novo sistema → ganha teste próprio

2. **Jogo abrindo com log sem SCRIPT ERROR**  
   - Rodar `godot --path <project> --headless --script res://tests/test_main.gd`  
   - Verificar stdout: zero `SCRIPT ERROR`, zero `ERROR`

3. **Abrir COM SAVE EXISTENTE**  
   - Erro de load **só aparece com save gravado**  
   - Fluxo: save manual → fechar jogo → abrir jogo → load automático ou manual → zero erros

---

## Checklist de validação (colar no commit)

```
✅ test_main.gd: PASS
✅ test_movimento.gd: PASS (4/4)
✅ test_coleta.gd: PASS (se existe)
✅ test_inventario.gd: PASS (se existe)
✅ test_save.gd: PASS (se existe)
✅ Log limpo: 0 SCRIPT ERROR, 0 ERROR
✅ Abre com save existente: OK
✅ Commit: <mensagem curta>
✅ Push: done
```

---

## TDD (Test-Driven Development)

> Ver skill `tdd-workflow` se disponível.

1. **Escreva o teste ANTES do código** (falha = vermelho)
2. **Implemente o mínimo para passar** (verde)
3. **Refatore** mantendo testes verdes
4. **Cobertura**: ≥ 80% em unit + integration + E2E

---

## Debug de testes

- `print()` aparece no stdout do Godot console
- `push_error()` → exit code 1, aparece no stdout
- `quit(0)` = sucesso, `quit(1)` = falha
- Timeout padrão: 30s (configure se teste for lento)

---

## Links

- [[03 - Técnico/Cenas e scripts|Cenas e scripts]] (arquivos de teste)
- [[03 - Técnico/Como rodar|Como rodar]] (comandos completos)
- [[02 - Mecânicas e Sistemas/Movimento|Movimento]] (testes atuais)
- [[02 - Mecânicas e Sistemas/Save|Save]] (teste de save obrigatório)