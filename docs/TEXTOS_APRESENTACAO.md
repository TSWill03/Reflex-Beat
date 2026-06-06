# Textos de Apoio Para Apresentação - Reflex Beat

Este documento contém exemplos de falas que podem ser usadas durante a apresentação. Os textos são editáveis e podem ser adaptados ao tempo disponível.

## Abertura

Bom dia/boa tarde. O projeto que vou apresentar se chama **Reflex Beat**. Ele é um jogo 2D autoral desenvolvido em Godot 4 com GDScript para a disciplina de Programação de Jogos.

A proposta do jogo é simples: o jogador precisa clicar em alvos circulares que aparecem em posições aleatórias da tela antes que eles desapareçam. A partir disso, o jogo mede reflexo e precisão usando pontuação, combo, vida, acertos, erros e misses.

## Explicação do Objetivo

O objetivo do projeto foi criar um jogo completo, jogável e fácil de demonstrar, aplicando conceitos vistos em programação de jogos. Por isso, o projeto possui menu inicial, modo clássico, modo treino, fases/músicas, tela de instruções, créditos, Game Over, sistema de pontuação, dificuldade progressiva e salvamento local.

Outro objetivo importante foi manter o projeto autoral. Os alvos, efeitos visuais e sons foram feitos dentro do próprio projeto, sem usar assets externos protegidos por direitos autorais.

## Descrição da Gameplay

Durante a partida, o jogo cria um alvo circular por vez. O jogador deve clicar dentro desse alvo antes que o tempo acabe. Se o clique for correto, o jogador ganha pontos e aumenta o combo. Se clicar fora ou deixar o alvo expirar, o combo é zerado.

No modo clássico, os erros também reduzem a vida. Quando a vida chega a zero, o jogo mostra a tela de Game Over com a pontuação final e as estatísticas da partida.

## Explicação da Pontuação

A pontuação depende do tempo de reação do jogador. Quanto mais rápido o clique correto, maior a pontuação base.

Um clique até 0.25 segundos é considerado PERFEITO e vale 300 pontos. Até 0.50 segundos é ÓTIMO e vale 200 pontos. Até 0.85 segundos é BOM e vale 100 pontos. Depois disso, se ainda for antes de expirar, é RUIM e vale 50 pontos.

Além disso, existe bônus de combo. A fórmula usada é:

```text
pontos finais = pontos base + combo * 5
```

Isso incentiva o jogador a manter uma sequência de acertos.

## Explicação da Vida e do Combo

A vida inicial no modo clássico é 100. Cada acerto recupera 1 ponto de vida, respeitando o limite máximo de 100. Um clique errado reduz 8 pontos de vida, e um alvo perdido reduz 12 pontos.

O combo aumenta a cada acerto. Porém, se o jogador errar ou deixar o alvo expirar, o combo volta para zero. O maior combo da partida é guardado e exibido na tela final.

## Explicação da Precisão

A precisão é calculada usando a quantidade de acertos em relação ao total de ações. O total de ações considera acertos, erros e misses.

```text
precisão = acertos / (acertos + erros + misses) * 100
```

Com isso, o jogo não avalia apenas a pontuação, mas também a consistência do jogador.

## Explicação da Dificuldade

A dificuldade aumenta a cada 10 acertos. Quando isso acontece, o nível sobe, o alvo fica menor, o tempo para clicar diminui e o intervalo entre spawns também diminui.

O projeto possui limites mínimos para evitar que o jogo fique impossível. O raio mínimo do alvo é 24, o tempo de vida mínimo é 0.65 segundos e o intervalo mínimo entre spawns é 0.25 segundos.

## Explicação do Modo Treino

O modo treino usa a mesma base do jogo, mas sem Game Over por erro. A vida não aparece na tela, e o jogador pode praticar sem perder a partida.

Nesse modo, a HUD mostra tempo médio de reação, acertos, erros, misses e precisão. Esse modo foi criado para permitir que o jogador pratique antes de tentar uma pontuação alta no modo clássico.

## Explicação do Modo Fases / Músicas

O jogo também possui uma tela de fases/músicas. Nela é possível escolher um autor, uma música e uma dificuldade. As músicas internas usam BPM e sons gerados por código, enquanto músicas importadas tocam o arquivo real e geram alvos por análise simples de energia.

Na importação, o jogador pode escolher um autor já existente ou cadastrar um novo. Depois de criado, esse autor passa a aparecer na lista, evitando que o mesmo nome seja digitado várias vezes de formas diferentes.

## Explicação da Arquitetura

O projeto foi organizado em cenas e scripts. A cena `MainMenu.tscn` representa o menu inicial, `Game.tscn` representa a partida, `Target.tscn` representa o alvo, `MusicSelect.tscn` controla as fases/músicas, e `GameOver.tscn` mostra o resultado final.

Nos scripts, o `game_manager.gd` controla o fluxo principal da partida. O `music_select.gd` controla seleção e importação de músicas. O `song_library.gd` organiza músicas, autores e dificuldades. O `target.gd` controla o comportamento do alvo. O `score_manager.gd` calcula pontuação, combo e precisão. O `difficulty_manager.gd` controla a progressão de dificuldade. O `save_manager.gd` salva recordes em JSON.

Essa divisão deixa o projeto mais organizado e facilita explicar cada parte separadamente.

## Explicação dos Efeitos Visuais

O visual do jogo foi feito com recursos simples e autorais. O fundo escuro tem gradiente e elementos decorativos desenhados por código. Os alvos possuem brilho, animação de escala e círculo externo de aproximação.

Quando o jogador acerta, aparecem partículas simples e um texto com a avaliação do clique. Quando erra ou deixa o alvo expirar, aparece um flash vermelho curto. Também há transições suaves entre telas.

## Explicação do Salvamento

O projeto salva dados em um arquivo JSON local usando `FileAccess` e `JSON`. O arquivo usado é:

```text
user://reflex_beat_save.json
```

São salvos a maior pontuação, a melhor precisão, o maior combo e o menor tempo médio de reação no modo treino.

## Demonstração Sugerida

1. Abrir o menu inicial.
2. Entrar em Como Jogar e voltar.
3. Iniciar o modo clássico.
4. Acertar alguns alvos para mostrar pontuação e combo.
5. Clicar fora para mostrar erro, flash e perda de vida.
6. Deixar um alvo expirar para mostrar MISS.
7. Mostrar o Game Over, se der tempo.
8. Voltar ao menu e abrir o modo treino.
9. Mostrar que no treino não há Game Over por erro.
10. Abrir Fases / Músicas e mostrar seleção por autor, dificuldade e importação.

## Conclusão

Concluindo, Reflex Beat cumpre a proposta de ser um jogo 2D autoral, funcional e adequado para uma disciplina de Programação de Jogos. O projeto aplica conceitos como cenas, scripts, colisão, sinais, entrada do usuário, HUD, animações, persistência e dificuldade progressiva.

A mecânica é simples, mas permite demonstrar de forma clara vários sistemas importantes de um jogo. O modo de fases/músicas mostra uma expansão do sistema sem depender de assets protegidos incluídos no pacote. Por isso, o projeto está pronto para ser apresentado, testado e expandido futuramente.
