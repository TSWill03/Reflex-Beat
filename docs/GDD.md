# GDD - Reflex Beat

## Conceito

Reflex Beat é um jogo 2D de reflexo, precisão e ritmo visual. O jogador precisa clicar em alvos circulares antes que desapareçam. A proposta é simples, rápida de entender e progressivamente mais desafiadora.

O jogo é autoral e usa apenas formas, cores, animações e sons gerados no próprio Godot.

## Objetivo Do Jogador

Obter a maior pontuação possível mantendo precisão alta, combo elevado e vida acima de zero.

## Público-Alvo

- Estudantes e professores avaliando conceitos de programação de jogos.
- Jogadores casuais que gostam de desafios rápidos.
- Pessoas interessadas em treinar reflexo e precisão com mouse.

## Regras

- Um alvo aparece em uma posição válida da tela.
- O jogador deve clicar dentro do círculo antes que o tempo de vida termine.
- Se acertar, ganha pontos, aumenta o combo e recupera 1 ponto de vida.
- Se clicar fora do alvo, perde vida e zera o combo.
- Se o alvo expirar, conta como MISS, perde mais vida e zera o combo.
- A partida termina quando a vida chega a 0 no modo clássico.

## Mecânicas

### Alvos

Cada alvo possui:

- Posição X e Y.
- Raio.
- Tempo de vida.
- Tempo de criação.
- Animação de entrada.
- Círculo externo de aproximação.
- Feedback de acerto ou erro.
- Desaparecimento animado.
- Partículas simples ao acertar.
- Cores e brilho para reforçar leitura visual.

### Clique

O clique correto é detectado por uma área circular com `CollisionShape2D`. Cliques fora do alvo são tratados pelo gerenciador da partida.

### Vida

- Vida inicial: 100.
- Acerto: +1 de vida, limitado a 100.
- Clique errado: -8 de vida.
- Alvo perdido: -12 de vida.
- Vida menor ou igual a 0: Game Over.

### Combo

- Acerto aumenta combo em 1.
- Erro ou MISS zera o combo.
- O maior combo da partida é guardado para a tela final.

## Sistema De Pontuação

| Tempo | Resultado | Pontos base |
| --- | --- | --- |
| Até 0.25s | PERFEITO | 300 |
| Até 0.50s | ÓTIMO | 200 |
| Até 0.85s | BOM | 100 |
| Antes de expirar | RUIM | 50 |
| Erro ou alvo perdido | MISS | 0 |

Fórmula:

```text
pontos finais = pontos base + combo * 5
```

## Precisão

```text
precisão = acertos / total de ações * 100
```

Onde:

```text
total de ações = acertos + erros + misses
```

## Sistema De Dificuldade

A dificuldade aumenta a cada 10 acertos.

Valores iniciais:

- Raio inicial: 48.
- Raio mínimo: 24.
- Tempo de vida inicial: 1.4 segundos.
- Tempo de vida mínimo: 0.65 segundos.
- Intervalo de spawn inicial: 0.8 segundos.
- Intervalo mínimo: 0.25 segundos.

Conforme o nível aumenta:

- O raio dos alvos diminui.
- O tempo de vida diminui.
- O intervalo entre spawns diminui.
- Os valores mínimos impedem que o jogo fique impossível.

## Telas

### Menu Inicial

Contém botões para Jogar, Fases / Músicas, Modo Treino, Como Jogar, Créditos e Sair.

### Jogo

Mostra pontuação, vida com barra visual, combo, precisão, nível e recorde. Também possui botão de voltar ao menu.

### Modo Treino

Não encerra por falta de vida. Exibe tempo médio de reação, acertos, erros, misses e precisão.

### Fases / Músicas

Permite escolher um autor, uma música e uma dificuldade. As músicas internas usam BPM e tons gerados por código; músicas importadas tocam o arquivo real e geram alvos por análise simples de energia. A importação permite selecionar um autor existente ou criar um novo autor reutilizável.

### Como Jogar

Explica regras, pontuação e funcionamento básico.

### Créditos

Apresenta autoria, tecnologia e origem dos recursos visuais e sonoros.

### Game Over

Mostra pontuação final, recorde, precisão final, acertos, erros, misses e maior combo.

## Direção Visual

- Fundo escuro com gradiente sutil.
- Elementos decorativos simples desenhados por código.
- Alvos coloridos com brilho e escala animada.
- Círculo de aproximação grosso e legível.
- Feedback textual colorido para cada avaliação.
- Partículas ao acertar.
- Flash vermelho curto em erro ou MISS.
- Botões com bordas e estados de hover/pressionado.
- Transições suaves por fade entre telas.
