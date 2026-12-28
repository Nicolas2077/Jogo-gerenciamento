@echo off
cd /d "C:\Users\Administrator\Desktop\gerenciamento estilo nova lands\game"
set GODOT="C:\Users\Administrator\Documents\Godot 4.8\Godot_v4.8-stable_win64_console.exe"
echo INICIO SUITE: %date% %time% > testes_suite.log
for %%t in (test_coleta test_comida_nao_queima test_completo test_construcao test_contratacao test_controle test_drops_arvore test_expansao test_fada_inicio test_fazenda test_ferramentas test_guardiao_visivel test_hud_movimento test_hud_nova_lands test_interacao_proximidade test_layout_xp test_main test_mochila_5_confirmada test_movimento test_objetivos test_pacote test_recursos test_save test_sistemas_todos test_trabalhadores test_visual test_visual_limpo test_wasd test_arrastar_mapa test_ilhas_anel test_arvore_skills test_companion_skins test_ultimo_bugou test_novidades test_portal_viagem) do (
  echo. >> testes_suite.log
  echo ===== TESTE %%t ===== >> testes_suite.log
  %GODOT% --headless --path . --script res://tests/%%t.gd >> testes_suite.log 2>&1
  echo EXIT_CODE_%%t=%%ERRORLEVEL% >> testes_suite.log
)
echo FIM SUITE: %date% %time% >> testes_suite.log
