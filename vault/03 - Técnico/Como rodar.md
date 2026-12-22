---
tags: [tecnico, comandos, godot, headless, windows]
---

# Como Rodar

> Comandos reais, testados, Windows. Use **sempre** o executável `_console` para testes/log.

---

## Variáveis de ambiente (para copiar/colar)

```cmd
set GODOT="C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
set PROJECT="C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
```

---

## 1. Rodar o jogo (janela gráfica)

```cmd
%GODOT% --path %PROJECT%
```

Ou direto:
```cmd
"C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe" --path "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
```

---

## 2. Rodar testes (headless, saída texto)

### Teste principal (smoke)
```cmd
%GODOT% --path %PROJECT% --headless --script res://tests/test_main.gd
```

### Teste movimento (4 testes)
```cmd
%GODOT% --path %PROJECT% --headless --script res://tests/test_movimento.gd
```

### Todos sequenciais (PowerShell)
```powershell
$godot = "C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
$project = "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
& $godot --path $project --headless --script res://tests/test_main.gd
& $godot --path $project --headless --script res://tests/test_movimento.gd
```

### Saída esperada (sucesso)
```
=== Testes movimento ===
PASS: Teste 1 - Chegou ao destino
PASS: Teste 2 - Parar não emitiu chegada
PASS: Teste 3 - Travado emitido
PASS: Teste 4 - Separados (dist: 40.0)

=== TODOS OS TESTES PASSARAM ===
```

---

## 3. Rodar com save existente (prova de load)

```cmd
# 1. Jogue, faça save manual (quando save system existir)
# 2. Feche o jogo
# 3. Abra novamente — deve carregar save sem erro
%GODOT% --path %PROJECT%
```

> **Regra**: Erro de load **só aparece com save gravado**. Sempre teste isso.

---

## 4. Build (exportar)

```cmd
# Requer export template instalado (Godot 4.8)
%GODOT% --path %PROJECT% --headless --export-release "Windows Desktop" "builds\GerenciamentoNovaLands.exe"
```

> Configurar export preset em `Project → Export` antes.

---

## 5. Ver log do jogo (debug)

```cmd
# Roda jogo e mostra prints/errors no terminal
%GODOT% --path %PROJECT% --verbose
```

---

## 6. Comandos úteis Godot

| Comando | Função |
|---------|--------|
| `--headless` | Sem janela gráfica (para CI/testes) |
| `--script <path>` | Executa script GDScript direto (SceneTree) |
| `--path <dir>` | Define pasta do projeto (project.godot) |
| `--verbose` | Mais logs no stdout |
| `--export-release <preset> <output>` | Build release |
| `--export-debug <preset> <output>` | Build debug |
| `--check-only` | Só verifica erros de parse, não roda |

---

## 7. PowerShell wrapper (salvar como `run_tests.ps1`)

```powershell
# run_tests.ps1 - Roda suite completa
$godot = "C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
$project = "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"

function Test-Godot($script) {
    Write-Host "=== Rodando $script ===" -ForegroundColor Cyan
    $exit = & $godot --path $project --headless --script $script
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FALHOU: $script (exit $LASTEXITCODE)" -ForegroundColor Red
        exit 1
    }
    Write-Host "PASSOU: $script" -ForegroundColor Green
}

Test-Godot "res://tests/test_main.gd"
Test-Godot "res://tests/test_movimento.gd"
# Test-Godot "res://tests/test_coleta.gd"   # quando existir
# Test-Godot "res://tests/test_inventario.gd"
# Test-Godot "res://tests/test_save.gd"

Write-Host "`n=== TODOS OS TESTES PASSARAM ===" -ForegroundColor Green
```

---

## 8. Troubleshooting

| Problema | Causa provável | Solução |
|----------|----------------|---------|
| `SCRIPT ERROR` no teste | Erro de sintaxe/tipo no .gd | Ler linha/arquivo no erro, corrigir |
| `Could not load resource` | Caminho errado no `load()` | Verificar `res://` path, case-sensitive |
| `Node not found` | `get_node()` path errado | Verificar árvore da cena (`main.tscn`) |
| `Signal connection failed` | Nome/assinatura sinal errado | Conferir `signal nome(tipo)` no emissor e `func nome(tipo)` no receptor |
| Testes passam mas jogo crasha | Erro só em tempo de execução (ex: save load) | **Testar com save existente** (regra obrigatória) |
| `Permission denied` no Godot | Antivírus/bloqueio | Adicionar pasta Godot à exceção |

---

## Links

- [[03 - Técnico/Testes|Testes]] (estrutura, prova obrigatória)
- [[03 - Técnico/Cenas e scripts|Cenas e scripts]] (arquivos testados)
- [[03 - Técnico/Ferramentas e fluxo|Ferramentas e fluxo]] (Git, comandos-windows, passo pequeno)
- [[02 - Mecânicas e Sistemas/Save|Save]] (teste com save existente)