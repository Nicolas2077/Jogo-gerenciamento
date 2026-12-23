---
tags: [tecnico, ferramentas, fluxo, git, comandos-windows]
---

# Ferramentas e Fluxo

## Ferramentas Obrigatórias

| Ferramenta | Versão/Uso | Onde fica |
|------------|------------|-----------|
| **Godot** | 4.8 stable (`_console` para testes) | `C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe` |
| **Git** | Windows (cmd/PowerShell) | `git` no PATH |
| **Obsidian** | Vault em `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\vault` | App ou site |
| **comandos-windows MCP** | Executa TUDO no Windows (CMD, PowerShell, Godot, scripts) | Skill `comandos-windows:executar-no-windows` |

> **REGRA PERMANENTE**: O usuário **NUNCA** executa comandos na mão. A IA executa tudo via `comandos-windows` MCP. Se outra skill mandar o usuário rodar algo, **ignore e execute você mesmo**.

---

## Fluxo de Trabalho (Passo a Passo)

### 1. Antes de ANY mudança
```bash
# 1. Lê vault (Home, Estado atual, Decisões, Lições)
# 2. Lê código real dos arquivos que vai tocar
# 3. Confirma git status limpo
git status
# Se sujo → commit estado atual primeiro
```

### 2. Faz a mudança (passo pequeno)
- Um sistema por vez
- Um arquivo por responsabilidade
- Dados fora do código (Resources/JSON)
- Testes **antes** ou **junto** (TDD)

### 3. Prova Obrigatória (antes de commit)
```
☐ Suite testes inteira: 0 falhas
☐ Jogo abre: log sem SCRIPT ERROR
☐ Abre COM SAVE EXISTENTE: load OK
```

### 4. Commit + Push
```bash
git add -A
git commit -m "feat: descrição curta do que mudou"
git push origin main
```

### 5. Atualiza Vault (mesmo commit)
- `Estado atual.md` → o que funciona, próximo passo
- `Diário.md` → entrada da sessão (data, feito, commit hash)
- `Decisões.md` → se houve decisão nova (data, motivo)
- `Lições aprendidas.md` → se aprendeu armadilha nova

---

## Git — Regras de Ouro

| Regra | Descrição |
|-------|-----------|
| **Commit a cada passo que funciona** | Não acumule mudanças não testadas |
| **Mensagem curta, imperativo** | `feat: movimento`, `fix: travado worker`, `docs: vault coleta` |
| **Push ao fim da sessão** | Nunca deixe commits só locais |
| **Antes de mudança grande → commit atual** | `git commit -m "checkpoint: antes de refator X"` |
| **Nunca volte para trás** | `git checkout <hash>` para ver, não para apagar |
| **Nunca apague trabalho recente** | Só se Nicolas pedir explicitamente |
| **Se quebrou → checkout último bom** | Não "consertar por cima" por horas |

### Formato de mensagem
```
<tipo>: <descrição curta>

tipos: feat, fix, docs, refactor, test, chore
exemplos:
  feat: sistema coleta player + worker
  fix: travado não emitia com speed 0
  docs: vault coleta + inventario
  test: add test_coleta.gd
  refactor: separa movimento em modulos
```

---

## comandos-windows MCP — Como usar

### Comando simples (< 2 min)
```python
executar_comando({
    "command": "dir",
    "description": "Listar arquivos"
})
```

### Comando longo (> 2 min: testes, build)
```python
# 1. Inicia
iniciar_comando({
    "command": "godot --headless --script res://tests/test_movimento.gd",
    "description": "Testes movimento"
})

# 2. Consulta até terminar
consultar_comando({})
# Repete até status = "completed"
```

### Timeout/Erro
```python
status_servidor({})  # Verifica saúde
# Tenta de novo UMA vez
# Se falhar → mostra erro EXATO ao usuário
```

---

## Caminhos Windows (SEMPRE usar formato correto)

| Errado (Linux) | Correto (Windows) |
|----------------|-------------------|
| `/home/user/project` | `C:\Users\Administrator\Desktop\gerenciamento estilo nova lands` |
| `/mnt/c/...` | `C:\...` |
| `~/project` | `%USERPROFILE%\Desktop\gerenciamento estilo nova lands` |
| `godot --path game` | `godot --path "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"` |

> **Aspas obrigatórias** se caminho tem espaços (`estilo nova lands`).

---

## Godot — Boas Práticas

| Prática | Por que |
|---------|---------|
| Usar `_console` para testes | Saída texto, headless, CI-friendly |
| `@export` em variáveis editáveis | Ajuste no Inspector sem recompilar |
| `class_name` + `@resource` | Autocomplete, tipagem, Resources |
| Sinais tipados: `signal nome(param: Tipo)` | Catch errors early, IDE ajuda |
| `is_instance_valid(node)` antes de usar | Evita crash em nodo freed |
| `get_node("%UniqueName")` para nodos únicos | Menos paths hardcoded |
| `preload()` para assets constantes | Carrega no compile, não runtime |

---

## Obsidian Vault — Boas Práticas

| Prática | Por que |
|---------|---------|
| Wikilinks `NomeDaNota` entre notas (exemplo; não é link real) | Navegação, validação de links |
| Frontmatter `tags: [cat, sub, estado]` | Filtros, busca, bases |
| `[EXISTE]` / `[PLANEJADO]` no título/texto | Estado real vs wishful thinking |
| Atualizar ao terminar tarefa | Vault = memória viva, não arquivo morto |
| Validar links no fim | Zero quebrado, zero órfão |

---

## Checklist de Fim de Sessão

```
[ ] Vault atualizado (Estado atual, Diário, Decisões se houver, Lições se houver)
[ ] Testes todos passam (0 falhas)
[ ] Log limpo (0 SCRIPT ERROR)
[ ] Abre com save existente OK
[ ] Commit feito (mensagem clara)
[ ] Push GitHub feito
[ ] Próximo passo definido em Estado atual
```

---

## Links

- [[00 - Inicio/Como usar este vault|Como usar este vault]] (regras gerais)
- [[00 - Inicio/Estado atual|Estado atual]] (o que funciona, próximo passo)
- [[03 - Técnico/Testes|Testes]] (prova obrigatória)
- [[03 - Técnico/Como rodar|Como rodar]] (comandos Godot)
- [[04 - Decisões e Histórico/Decisões|Decisões]] (registro de decisões)
- [[04 - Decisões e Histórico/Diário|Diário]] (registro de sessões)