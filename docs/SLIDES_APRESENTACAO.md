# Slides Para Apresentação - Reflex Beat

Este arquivo contém uma proposta de slides editável em Markdown. Cada seção representa um slide.

## Slide 1 - Título

**Reflex Beat**  
Jogo 2D de Reflexo e Ritmo Visual  

Disciplina: Programação de Jogos  
Tecnologia: Godot 4 + GDScript  

## Slide 2 - Ideia Central

- Jogo 2D autoral.
- O jogador clica em alvos circulares antes que desapareçam.
- O jogo mede reflexo, precisão, pontuação, combo e vida.
- Possui modo clássico, modo treino e fases/músicas.

## Slide 3 - Objetivo do Projeto

- Criar um jogo funcional em Godot 4.
- Aplicar conceitos de programação de jogos.
- Trabalhar com cenas, scripts, sinais, colisão e interface.
- Implementar pontuação, dificuldade progressiva e persistência.
- Implementar seleção/importação de músicas com autores reutilizáveis.

## Slide 4 - Como o Jogo Funciona

- Um alvo aparece em posição aleatória válida.
- O jogador deve clicar dentro do círculo.
- Se acertar, ganha pontos e aumenta o combo.
- Se errar ou deixar expirar, perde combo.
- No modo clássico, erros e misses reduzem vida.

## Slide 5 - Pontuação

| Tempo | Resultado | Pontos |
| --- | --- | --- |
| Até 0.25s | PERFEITO | 300 |
| Até 0.50s | ÓTIMO | 200 |
| Até 0.85s | BOM | 100 |
| Antes de expirar | RUIM | 50 |
| Erro ou MISS | MISS | 0 |

```text
pontos finais = pontos base + combo * 5
```

## Slide 6 - Vida, Combo e Precisão

- Vida inicial: 100.
- Acerto recupera 1 ponto de vida.
- Clique errado remove 8 pontos.
- Alvo perdido remove 12 pontos.
- Acertos aumentam combo.
- Erros e misses zeram combo.

```text
precisão = acertos / (acertos + erros + misses) * 100
```

## Slide 7 - Dificuldade Progressiva

- A dificuldade aumenta a cada 10 acertos.
- O nível sobe.
- O raio dos alvos diminui.
- O tempo de vida dos alvos diminui.
- O intervalo entre spawns diminui.
- Existem limites mínimos para manter o jogo justo.

## Slide 8 - Modos de Jogo

**Modo Clássico**

- Possui vida.
- Pode terminar em Game Over.
- Salva recordes.

**Modo Treino**

- Não termina por erro.
- Mostra tempo médio de reação.
- Mostra acertos, erros, misses e precisão.

**Fases / Músicas**

- Seleção por autor, música e dificuldade.
- Importação de arquivos MP3, OGG/OGA e WAV.
- Reuso de autores para evitar duplicatas.

## Slide 9 - Arquitetura

- `MainMenu.tscn`: menu inicial.
- `Game.tscn`: partida.
- `Target.tscn`: alvo circular.
- `MusicSelect.tscn`: seleção/importação de músicas.
- `GameOver.tscn`: tela final.
- `HowToPlay.tscn`: instruções.
- `Credits.tscn`: créditos.

O projeto separa responsabilidades entre cenas e scripts.

## Slide 10 - Scripts Principais

- `game_manager.gd`: fluxo da partida.
- `music_select.gd`: seleção/importação musical.
- `song_library.gd`: músicas, autores e dificuldades.
- `target.gd`: comportamento dos alvos.
- `score_manager.gd`: pontuação e precisão.
- `difficulty_manager.gd`: progressão de dificuldade.
- `save_manager.gd`: salvamento em JSON.
- `hud.gd`: interface do jogador.

## Slide 11 - Visual e Feedback

- Fundo escuro com gradiente.
- Alvos coloridos com brilho e escala.
- Círculo externo de aproximação.
- Feedback textual por avaliação.
- Partículas ao acertar.
- Flash vermelho em erro ou MISS.
- Barra visual de vida.
- Transições suaves entre telas.

## Slide 12 - Persistência

- Salvamento local em JSON.
- Arquivo:

```text
user://reflex_beat_save.json
```

Dados salvos:

- Maior pontuação.
- Melhor precisão.
- Maior combo.
- Menor tempo médio de reação no treino.

## Slide 13 - Conceitos Aplicados

- Cenas e nós do Godot.
- Instanciação dinâmica.
- Entrada por mouse.
- Colisão circular.
- Sinais.
- Timers.
- Tweens.
- Interface com `Control`.
- Persistência com JSON.

## Slide 14 - Testes e Validação

- Verificação de cenas e scripts.
- Conferência de botões e navegação.
- Conferência das regras de pontuação.
- Conferência de vida, combo e precisão.
- Conferência do modo treino.
- Conferência do modo musical e importação.
- Conferência de reuso de autores.
- Conferência do salvamento em JSON.

## Slide 15 - Melhorias Futuras

- Tela de pausa.
- Ranking local.
- Novos padrões de spawn.
- Temas visuais desbloqueáveis.
- Suporte a controle ou teclado.
- Efeitos extras para acertos perfeitos.

## Slide 16 - Conclusão

- Reflex Beat é jogável, autoral e modular.
- O projeto aplica conceitos importantes de Programação de Jogos.
- A mecânica é simples, mas possui progressão, feedback e persistência.
- O modo musical amplia a apresentação sem usar assets protegidos no pacote.
- O projeto está organizado para apresentação e manutenção.
