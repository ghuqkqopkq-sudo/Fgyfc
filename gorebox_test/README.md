# GOREBOX TEST v0.5.1

Protótipo 3D original em Godot 4.3, preparado para Android em modo paisagem.

## Correção da tela azul
O script principal tinha um erro de inferência de tipo em uma variável dos dedos dos NPCs. Quando o Godot não carrega o script principal, a cena não cria o jogador nem a interface, deixando apenas a cor de fundo. O tipo foi declarado explicitamente.

## Conteúdo
- Área de teste pequena e cercada.
- Personagem em primeira pessoa com braços, mãos e dedos quadrados.
- Movimento, câmera por arrasto, joystick e pulo.
- Três NPCs: Andarilho, Fujão e Patrulheiro. O Fujão se afasta quando o jogador chega perto.
- Quatro objetos de teste não perigosos: lanterna, bandeira, bola luminosa e placa.
- Botão INTERAGIR com animação de cumprimento e efeito luminoso.
- Menu para adicionar NPCs, botões renovados e painel simples de energia.
- Verificação do projeto e teste de execução antes da exportação Android.

## Controles
- Joystick: andar.
- Arrastar no lado direito: olhar.
- PULAR: saltar.
- INTERAGIR: fazer um cumprimento.
- TROCAR ITEM: alternar objetos de teste.
- MENU: adicionar NPCs.
- STATUS: consultar energia e NPCs ativos.

## Abrir no Godot
Abra esta pasta no Godot 4.3. A cena principal é `main.tscn`.

## APK Android
O workflow `.github/workflows/build-gorebox-test.yml` verifica erros de script antes de exportar e publica o APK do GitHub Actions.
