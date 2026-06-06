# Arquitetura - Reflex Beat

## Visão Geral

O projeto usa cenas do Godot para separar telas e scripts GDScript para separar responsabilidades. A cena principal é `MainMenu.tscn`, definida em `project.godot`.

Fluxo principal:

```text
MainMenu -> Game -> GameOver -> Game ou MainMenu
```

Fluxo alternativo:

```text
MainMenu -> HowToPlay -> MainMenu
MainMenu -> Credits -> MainMenu
MainMenu -> Game em modo treino -> MainMenu
MainMenu -> MusicSelect -> Game em modo musical -> GameOver ou MainMenu
```

## Cenas

### `MainMenu.tscn`

Tela inicial. Usa `main_menu.gd` para conectar os botões e navegar para outras cenas.

### `Game.tscn`

Tela de partida. Contém:

- `Background`: fundo escuro.
- `TargetLayer`: camada onde os alvos são criados.
- `EffectsLayer`: camada de partículas de acerto.
- `FlashOverlay`: camada usada para flash vermelho em erros e misses.
- `FeedbackLayer`: textos animados de acerto, erro e MISS.
- `SpawnTimer`: controla o intervalo entre alvos.
- `HUD`: interface de pontuação, vida, combo e treino.
- `Transition`: fade de entrada e saída da tela.

### `Target.tscn`

Cena do alvo. É um `Area2D` com colisão circular e desenho customizado por código.

### `MusicSelect.tscn`

Tela de seleção e importação de músicas. Lista autores, músicas e dificuldades, além de permitir importar arquivos MP3, OGG/OGA e WAV. Na importação, o jogador escolhe um autor existente ou cria um novo autor que passa a aparecer na lista.

### `GameOver.tscn`

Mostra estatísticas finais e permite jogar novamente ou voltar ao menu.

### `HowToPlay.tscn` E `Credits.tscn`

Telas informativas com botão de retorno ao menu.

## Scripts

### `main_menu.gd`

Responsável por:

- Conectar botões do menu.
- Iniciar partida clássica ou treino.
- Abrir seleção de fases/músicas.
- Abrir Como Jogar e Créditos.
- Sair do jogo.
- Reutilizar a lógica de botão Voltar nas telas informativas.

### `game_manager.gd`

Controla a partida:

- Cria alvos em posições aleatórias válidas.
- Recebe eventos de acerto e expiração.
- Detecta clique errado fora do alvo.
- Atualiza vida, pontuação, combo, precisão e dificuldade.
- Decide quando a partida termina.
- Envia dados finais para `GameOver.tscn`.
- Salva dados relevantes via `SaveManager`.
- Configura fase musical quando recebe música e dificuldade selecionadas.

### `music_select.gd`

Controla a tela `MusicSelect.tscn`:

- Lista autores e músicas cadastradas.
- Filtra músicas pelo autor selecionado.
- Inicia a partida com música e dificuldade.
- Importa arquivos de áudio.
- Reutiliza autores existentes ou cadastra novo autor.

### `song_library.gd`

Centraliza dados musicais:

- Músicas internas autorais/procedurais.
- Dificuldades musicais.
- Músicas importadas pelo usuário.
- Normalização de autores para evitar duplicação por maiúsculas, minúsculas e espaços.

### `target.gd`

Controla cada alvo:

- Armazena raio, tempo de vida, cor e tempo de criação.
- Desenha círculo interno e círculo externo de aproximação.
- Usa colisão circular para detectar clique correto.
- Emite sinal de acerto.
- Expira após o tempo limite e emite sinal de MISS.
- Executa animação de entrada e saída.
- Desenha brilho interno e círculo de aproximação reforçado.

### `hud.gd`

Atualiza a interface durante a partida:

- Pontuação.
- Vida.
- Barra visual de vida.
- Combo.
- Precisão.
- Nível.
- Recorde.
- Estatísticas do modo treino.
- Botão de voltar ao menu.

### `game_over.gd`

Mostra estatísticas finais:

- Pontuação final.
- Recorde.
- Precisão.
- Acertos.
- Erros.
- Misses.
- Maior combo.

Também controla os botões de jogar novamente e voltar ao menu.

### `score_manager.gd`

Centraliza as regras de pontuação:

- Avaliação por tempo de reação.
- Pontos base.
- Bônus de combo.
- Total de acertos, erros e misses.
- Precisão.
- Tempo médio de reação.

### `difficulty_manager.gd`

Centraliza a dificuldade:

- Nível atual.
- Raio atual do alvo.
- Tempo de vida atual.
- Intervalo atual de spawn.
- Progressão a cada 10 acertos.
- Limites mínimos.

### `save_manager.gd`

É um Autoload registrado em `project.godot`. Salva em JSON:

- Maior pontuação.
- Melhor precisão.
- Maior combo.
- Menor tempo médio de reação no treino.

Arquivo usado:

```text
user://reflex_beat_save.json
```

### `audio_manager.gd`

É um Autoload registrado em `project.godot`. Gera tons simples com `AudioStreamGenerator`:

- Som de acerto.
- Som de erro.
- Som de Game Over.
- Som curto de menu.
- Tons de apoio para fases musicais internas.
- Análise simples de energia para músicas importadas.

### `background_fx.gd`

Desenha um fundo leve e autoral usando apenas código:

- Gradiente escuro.
- Círculos decorativos translúcidos.
- Linhas sutis em movimento.

### `hit_particles.gd`

Cria partículas simples ao acertar alvos. As partículas são círculos desenhados por código, sem imagens externas.

### `screen_transition.gd`

Adiciona fade entre as telas principais. É usado em menu, jogo, telas informativas e Game Over.

## Sinais Usados

### `target.gd`

```gdscript
signal hit(target, reaction_time, hit_position)
signal expired(target, miss_position)
```

`game_manager.gd` conecta esses sinais ao criar cada alvo.

### `hud.gd`

```gdscript
signal back_to_menu_requested
```

`game_manager.gd` usa esse sinal para voltar ao menu e salvar resultado do treino.

## Gerenciamento De Estado

O estado da partida fica em `game_manager.gd`:

- `training_mode`
- `current_life`
- `game_running`
- `current_target`
- `score_manager`
- `difficulty_manager`
- `selected_song`
- `selected_difficulty`
- `uses_audio_analysis`

O estado persistente de recordes fica em `save_manager.gd`. As músicas importadas ficam em `user://custom_songs.json`, gerenciado por `song_library.gd`.

## Persistência

Ao terminar uma partida clássica:

1. O jogo calcula pontuação, precisão e maior combo.
2. O `SaveManager` compara com os recordes.
3. O arquivo JSON é atualizado se houver novo melhor valor.

Ao sair do modo treino:

1. O jogo calcula o tempo médio de reação.
2. O `SaveManager` salva se for o menor tempo médio registrado.

No HUD do treino, o jogador acompanha tempo médio, acertos, erros, misses e precisão.

## Cuidados Técnicos

- Os alvos são posicionados com margem baseada no raio para não aparecerem parcialmente fora da tela.
- O topo da tela é reservado para a HUD, então os alvos nascem abaixo dela.
- A colisão é circular, não retangular.
- A dificuldade possui limites mínimos para manter o jogo justo.
- O modo treino não chama Game Over.
- A importação de música reaproveita autores já cadastrados para evitar duplicatas de digitação.
- Os efeitos visuais são desenhados por código para manter o projeto leve e sem assets externos protegidos.
