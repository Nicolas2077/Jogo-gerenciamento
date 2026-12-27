@echo off
cd /d "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
set GODOT="C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
echo INICIO SUITE: %date% %time% > testes_suite.log
for %%t in (test_main test_movimento test_coleta test_wasd test_trabalhadores test_recursos test_construcao test_contratacao test_save test_fazenda test_ferramentas test_objetivos test_pacote test_completo test_controle test_expansao test_visual test_hud_movimento test_hud_nova_lands test_fada_inicio test_layout_xp test_interacao_proximidade test_comida_nao_queima test_mochila_5_slots test_sistemas_todos test_mochila_5_confirmada) do (
  echo. >> testes_suite.log
  echo ===== TESTE %%t ===== >> testes_suite.log
  %GODOT% --headless --path . --script res://tests/%%t.gd >> testes_suite.log 2>&1
  echo EXIT_CODE_%%t=%%ERRORLEVEL% >> testes_suite.log
)
echo FIM SUITE: %date% %time% >> testes_suite.log
