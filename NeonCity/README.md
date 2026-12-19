# NEON CITY — Android

Jogo original de exploração e direção em uma cidade aberta, feito para controles de toque. Não usa personagens, mapas, logotipos, imagens ou arquivos de GTA/Rockstar.

## O que já funciona nesta versão 0.1
- Cidade procedural com quadras, prédios, árvores, ruas e litoral.
- Personagem controlável a pé.
- Veículos estacionados com entrar/sair.
- Trânsito e pedestres andando pela cidade.
- Direção com joystick, acelerador e freio.
- Mini mapa, marcador de destino e câmera que acompanha o jogador.
- Missões de entrega com recompensas e reputação.
- Ciclo de iluminação.

## Como jogar no celular
1. Abra o app e toque em COMEÇAR A JOGAR.
2. Use o controle redondo à esquerda para caminhar ou virar.
3. Aproxime-se de um carro estacionado e toque em ENTRAR.
4. Use ACELERAR e FREAR para dirigir.
5. Alcance o marcador dourado para concluir uma missão.

No computador, use WASD ou as setas. Pressione E para entrar/sair de um veículo.

## Gerar APK pelo GitHub Actions
O workflow em .github/workflows/neon-city-android.yml compila um APK de depuração quando houver mudanças no projeto. Depois de uma execução concluída:
1. Abra a aba Actions do repositório.
2. Selecione Build Neon City APK.
3. Abra a execução mais recente.
4. Na seção Artifacts, baixe neon-city-debug-apk.

O APK de depuração é destinado a testes. Uma versão de distribuição precisará de assinatura própria.

## Projeto
- www/: jogo Canvas e interface mobile.
- package.json: dependências Capacitor.
- capacitor.config.json: identidade do app Android.
