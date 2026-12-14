# GOREBOX TEST v0.5.1

Protótipo 3D original em Godot 4.3, preparado para Android em modo paisagem.

## Novidades
- Três tipos de NPC: Andarilho, Fujão e Patrulheiro.
- O Fujão percebe quando o jogador aponta a câmera/equipamento para ele e tenta sair da direção observada.
- NPCs caminham, tropeçam, ficam temporariamente desativados e reaparecem na arena.
- Modelos quadrados dos NPCs com mãos e dedos.
- Quatro equipamentos fictícios de visual arcade: Blaster, Escopeta de Pulso, Faca de Treino e Facão de Treino. São props coloridos, sem detalhes funcionais de armas reais; os itens de contato têm ponta e corpo de espuma.
- Efeitos de impacto em luz azul, sem sangue ou ferimentos gráficos.
- Braços e mãos do jogador com animação curta ao usar um item.
- Botões com visual renovado, menu para adicionar tipos de NPC e painel de status do personagem.
- Indicador abstrato de integridade do personagem.
- Física de movimentação e queda simplificada, com animação de recuperação e reaparecimento.

## Controles
- Joystick esquerdo: andar.
- Arrastar no lado direito: olhar.
- PULAR: saltar.
- AÇÃO: testar o item equipado.
- TROCAR ITEM: alternar entre os quatro props.
- MENU: adicionar tipos de NPC.
- STATUS: consultar o indicador do personagem.

## Abrir no Godot
Abra esta pasta no Godot 4.3. A cena principal é `main.tscn`.

## APK Android
O workflow `.github/workflows/build-gorebox-test.yml` compila esta pasta e publica o APK como artefato do GitHub Actions.


## Correção 0.5.1
- Corrigida a inferência do tipo de variável dos dedos dos NPCs, que impedia o script principal de carregar. Esse erro deixava somente a cor de fundo na tela.
- A compilação agora verifica os logs do Godot e falha quando encontra erros de script ou de carregamento.
