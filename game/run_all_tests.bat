@echo off
cd /d "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
set GODOT="C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
echo INICIO SUITE: %date% %time% > testes_suite.log
for %%t in (test_main test_movimento test_coleta test_wasd test_trabalhadores test_recursos test_construcao test_contratacao test_save test_fazenda test_ferramentas test_objetivos) do (
  echo. >> testes_suite.log
  echo ===== TESTE %%t ===== >> testes_suite.log
  %GODOT% --headless --script res://tests/%%t.gd >> testes_suite.log 2>&1
  echo EXIT_CODE_%%t=%%ERRORLEVEL% >> testes_suite.log
)
echo FIM SUITE: %date% %time% >> testes_suite.log
