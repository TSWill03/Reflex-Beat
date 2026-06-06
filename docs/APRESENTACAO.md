# Roteiro De Apresentação - Reflex Beat

Tempo sugerido: 5 a 8 minutos.

## 1. Abertura - 30s

Apresente o projeto:

> Reflex Beat é um jogo 2D autoral de reflexo e ritmo visual, feito em Godot 4 com GDScript.

Explique o objetivo:

> O jogador precisa clicar em alvos circulares antes que eles desapareçam. O jogo mede reflexo por meio de pontuação, combo, vida, precisão e tempo de reação.

Comente que não foram usados assets protegidos por direitos autorais. Os alvos são formas desenhadas por código, e os sons são tons simples gerados dentro do próprio projeto.

Também destaque que a parte visual foi polida com fundo animado, partículas, feedback colorido, barra de vida e transições suaves, tudo feito dentro do Godot.

## 2. Menu E Navegação - 45s

Mostre a tela inicial e explique os botões:

- **Jogar**: inicia o modo clássico.
- **Fases / Músicas**: abre seleção de autor, música, dificuldade e importação.
- **Modo Treino**: inicia uma versão sem Game Over por erro.
- **Como Jogar**: mostra as regras dentro do próprio jogo.
- **Créditos**: informa tecnologia e autoria.
- **Sair**: fecha o jogo.

Abra rapidamente **Como Jogar** e volte ao menu para provar que a navegação está funcionando.

Se houver tempo, abra **Fases / Músicas** para mostrar a lista de autores, a seleção de dificuldade e a importação com autor reutilizável.

## 3. Demonstração Do Modo Clássico - 1min30s

Clique em **Jogar** e demonstre:

- Alvos surgindo em posições aleatórias válidas.
- Círculo externo de aproximação.
- Partículas ao acertar.
- Feedback colorido de PERFEITO, ÓTIMO, BOM e RUIM.
- Clique correto dentro do alvo.
- Aumento de pontuação e combo.
- Atualização de precisão e nível.
- Barra de vida diminuindo ao clicar fora do alvo.
- MISS quando o alvo expira.
- Flash vermelho curto ao errar ou deixar expirar.

Explique que o clique correto é detectado por colisão circular em um `Area2D`.

## 4. Pontuação, Combo E Precisão - 1min

Mostre a regra de pontuação:

```text
pontos finais = pontos base + combo * 5
```

Explique os resultados por tempo:

- Até 0.25s: PERFEITO, 300 pontos.
- Até 0.50s: ÓTIMO, 200 pontos.
- Até 0.85s: BOM, 100 pontos.
- Depois de 0.85s, antes de expirar: RUIM, 50 pontos.
- Clique errado ou alvo perdido: MISS, 0 pontos.

Explique o combo:

- Acerto aumenta o combo.
- Erro e MISS zeram o combo.
- O maior combo da partida aparece no Game Over.

Explique a precisão:

```text
precisão = acertos / (acertos + erros + misses) * 100
```

## 5. Vida E Game Over - 45s

Explique a regra de vida:

- Vida inicial: 100.
- Acerto recupera 1 ponto de vida.
- Clique errado remove 8 pontos.
- Alvo perdido remove 12 pontos.
- Vida igual ou menor que 0 abre a tela de Game Over.

Force alguns erros, se der tempo, para mostrar a tela final.

## 6. Dificuldade Progressiva - 45s

Explique que a dificuldade é controlada por `difficulty_manager.gd`.

A cada 10 acertos:

- O nível aumenta.
- O raio do alvo diminui.
- O tempo de vida diminui.
- O intervalo entre alvos diminui.

Comente que há limites mínimos para o jogo continuar justo.

## 7. Modo Treino - 45s

Volte ao menu e abra **Modo Treino**.

Mostre que:

- A vida não aparece.
- Erros não causam Game Over.
- A tela mostra tempo médio de reação, acertos, erros, misses e precisão.
- O jogador pode voltar ao menu.

Explique que o treino serve para praticar reflexo sem a pressão de perder a partida.

## 8. Salvamento Em JSON - 45s

Explique que o `save_manager.gd` usa `FileAccess` e JSON local.

Dados salvos:

- Maior pontuação.
- Melhor precisão.
- Maior combo.
- Menor tempo médio de reação no treino.

Arquivo usado:

```text
user://reflex_beat_save.json
```

Mostre o recorde na HUD ou no Game Over para demonstrar que os dados carregam durante o jogo.

## 9. Explicação Técnica - 1min

Apresente os scripts principais:

- `main_menu.gd`: navegação do menu.
- `game_manager.gd`: fluxo da partida, vida, spawn, treino e Game Over.
- `music_select.gd`: seleção/importação de músicas e autores.
- `song_library.gd`: músicas internas, músicas importadas e dificuldades musicais.
- `target.gd`: desenho do alvo, colisão circular, animação e expiração.
- `score_manager.gd`: pontuação, combo, precisão e tempo médio.
- `difficulty_manager.gd`: progressão de dificuldade.
- `save_manager.gd`: persistência em JSON.
- `audio_manager.gd`: sons gerados por código.
- `hud.gd`: atualização da interface.
- `game_over.gd`: estatísticas finais.
- `background_fx.gd`: fundo escuro com gradiente e decoração leve.
- `hit_particles.gd`: partículas de acerto sem assets externos.
- `screen_transition.gd`: fade entre telas.

## 10. Conceitos De Programação De Jogos - 45s

Destaque os conceitos usados:

- Instanciação de cenas em tempo de execução.
- Entrada do usuário por eventos de mouse.
- Colisão com `Area2D` e `CollisionShape2D`.
- Comunicação por sinais.
- Animações com `Tween`.
- Loop de atualização com `_process`.
- Persistência de dados.
- Balanceamento de dificuldade.
- Interface com nós `Control`.

## 11. Encerramento - 30s

Finalize dizendo:

> O Reflex Beat cumpre a proposta de ser um jogo 2D jogável, autoral, modular e fácil de explicar. Ele tem menu, gameplay, treino, fases musicais, Game Over, pontuação, dificuldade progressiva, salvamento e documentação completa.

Se quiser comentar melhorias futuras, cite:

- Ranking local.
- Tela de pausa.
- Mais efeitos visuais.
- Novos padrões de spawn.
- Temas visuais desbloqueáveis.
