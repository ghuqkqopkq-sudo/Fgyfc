# Estrutura dos scripts

`main.gd` inicia a cadeia de scripts. A lógica está separada em camadas herdadas: `core.gd` (estado, iluminação e jogador), `world.gd` (mapas e ferramentas), `entities.gd` (NPCs e veículos), `ai_tools.gd` (comportamento, mira e efeitos) e `interface.gd` (HUD e controles).