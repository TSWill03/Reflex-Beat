# Reflex Beat

Reflex Beat é um jogo 2D autoral de reflexo e ritmo visual desenvolvido em Godot 4 com GDScript para uma atividade universitária de Programação de Jogos.

O jogador precisa clicar em alvos circulares que aparecem em posições aleatórias antes que desapareçam. O jogo mede pontuação, combo, vida, precisão, recorde e tempo médio de reação no modo treino. Também existe um modo de fases/músicas com seleção de autor, dificuldade e importação de arquivos de áudio.

O projeto não usa assets externos protegidos por direitos autorais. Os alvos são desenhados por código, a interface usa controles nativos do Godot e os sons são tons simples gerados em tempo de execução.

## Requisitos

- Godot 4.x
- Mouse ou touchpad
- Sistema operacional compatível com Godot

## Como Abrir No Godot

1. Abra o Godot 4.
2. Clique em **Importar**.
3. Selecione a pasta `reflex-beat`.
4. Abra o arquivo `project.godot`.
5. Execute o projeto pela cena principal `MainMenu.tscn`.

## Como Jogar

- Clique dentro dos alvos circulares antes que o tempo acabe.
- Quanto mais rápido for o clique, maior será a pontuação.
- Acertos aumentam o combo e recuperam 1 ponto de vida, limitado a 100.
- Cliques fora do alvo reduzem 8 pontos de vida e zeram o combo.
- Alvos expirados contam como MISS, reduzem 12 pontos de vida e zeram o combo.
- No modo clássico, a partida termina quando a vida chega a 0.

## Modos De Jogo

### Jogar

Modo clássico com vida, Game Over, pontuação, combo, precisão, dificuldade progressiva e recorde salvo.

### Modo Treino

Modo sem Game Over por erro. O jogador pode praticar livremente enquanto acompanha tempo médio de reação, acertos, erros, misses e precisão.

### Fases / Músicas

Modo clássico baseado em músicas procedurais ou arquivos importados. O jogador escolhe um autor, uma música e uma dificuldade. Músicas internas usam BPM para gerar o ritmo dos alvos; músicas importadas tocam o arquivo real e usam análise simples de energia para gerar alvos. A importação permite escolher um autor já existente ou criar um novo autor, que passa a aparecer na lista para evitar duplicação por digitação.

## Sistema De Pontuação

| Tempo de clique | Avaliação | Pontos base |
| --- | --- | --- |
| Até 0.25s | PERFEITO | 300 |
| Até 0.50s | ÓTIMO | 200 |
| Até 0.85s | BOM | 100 |
| Depois de 0.85s, antes de expirar | RUIM | 50 |
| Clique errado ou alvo perdido | MISS | 0 |

Fórmula do clique correto:

```text
pontos finais = pontos base + combo * 5
```

A precisão é calculada assim:

```text
precisão = acertos / (acertos + erros + misses) * 100
```

## Dificuldade Progressiva

A dificuldade aumenta a cada 10 acertos:

- O nível sobe.
- O raio dos alvos diminui.
- O tempo de vida dos alvos diminui.
- O intervalo entre spawns diminui.

Limites mínimos impedem que o jogo fique impossível:

- Raio mínimo: 24.
- Tempo de vida mínimo: 0.65s.
- Intervalo mínimo de spawn: 0.25s.

## Persistência

O `SaveManager` salva os recordes em JSON no caminho:

```text
user://reflex_beat_save.json
```

Dados salvos:

- Maior pontuação.
- Melhor precisão.
- Maior combo.
- Menor tempo médio de reação no modo treino.

## Funcionalidades Implementadas

- Menu inicial com Jogar, Fases / Músicas, Modo Treino, Como Jogar, Créditos e Sair.
- Tela de jogo com pontuação, vida, combo, precisão, nível, recorde e modo atual.
- Seleção de músicas por autor e dificuldade.
- Importação de músicas MP3, OGG/OGA e WAV.
- Reuso de autores existentes na importação para evitar listas duplicadas.
- HUD organizado com barra visual de vida.
- Geração de alvos em posições válidas da tela, sem cortar nas bordas.
- Colisão circular para detectar acertos.
- Detecção de clique errado fora do alvo.
- Expiração de alvo com contagem de MISS.
- Feedback visual colorido para PERFEITO, ÓTIMO, BOM, RUIM e MISS.
- Animação de entrada e saída dos alvos.
- Círculo externo de aproximação mais visível.
- Fundo escuro animado com gradiente, linhas sutis e círculos decorativos.
- Partículas simples ao acertar um alvo.
- Flash vermelho curto ao errar ou perder um alvo.
- Transições suaves por fade entre telas.
- Modo treino com tempo médio de reação.
- Tela de Game Over com estatísticas finais.
- Salvamento e carregamento de recordes em JSON.
- Sons simples gerados por código.

## Estrutura De Pastas

```text
reflex-beat/
├── project.godot
├── README.md
├── AGENTS.md
├── .gitignore
├── docs/
│   ├── GDD.md
│   ├── ARQUITETURA.md
│   └── APRESENTACAO.md
├── scenes/
│   ├── MainMenu.tscn
│   ├── Game.tscn
│   ├── Target.tscn
│   ├── MusicSelect.tscn
│   ├── GameOver.tscn
│   ├── HowToPlay.tscn
│   └── Credits.tscn
├── scripts/
│   ├── main_menu.gd
│   ├── game_manager.gd
│   ├── music_select.gd
│   ├── song_library.gd
│   ├── target.gd
│   ├── hud.gd
│   ├── game_over.gd
│   ├── save_manager.gd
│   ├── difficulty_manager.gd
│   ├── score_manager.gd
│   ├── audio_manager.gd
│   ├── background_fx.gd
│   ├── hit_particles.gd
│   └── screen_transition.gd
├── tests/
│   ├── reflex_beat_rules_test.gd
│   └── reflex_beat_unit_test.gd
├── run_tests.ps1
└── assets/
    ├── fonts/
    ├── sounds/
    └── sprites/
```

## Principais Scripts

- `main_menu.gd`: conecta os botões do menu e abre as cenas principais.
- `game_manager.gd`: controla a partida, spawn dos alvos, vida, treino e Game Over.
- `music_select.gd`: controla seleção/importação de músicas, autores e dificuldades.
- `song_library.gd`: mantém músicas internas, músicas importadas, autores e dificuldade musical.
- `target.gd`: desenha o alvo, controla colisão circular, animação e expiração.
- `score_manager.gd`: calcula pontuação, combo, precisão, acertos, erros, misses e tempo médio.
- `difficulty_manager.gd`: controla nível, raio, tempo de vida e intervalo de spawn.
- `save_manager.gd`: salva e carrega recordes em JSON.
- `audio_manager.gd`: gera sons simples por código.
- `hud.gd`: atualiza os textos da interface durante a partida.
- `game_over.gd`: exibe estatísticas finais e permite jogar novamente.
- `background_fx.gd`: desenha o fundo escuro com gradiente e elementos decorativos.
- `hit_particles.gd`: cria partículas simples quando o jogador acerta um alvo.
- `screen_transition.gd`: aplica fade de entrada e saída entre telas.

## Testes Automatizados

Os testes ficam em `tests/` e rodam em duas camadas:

- `reflex_beat_rules_test.gd`: valida as regras integradas do jogo, incluindo biblioteca de músicas, importação, reuso de autor, pontuação, dificuldade, alvo, prioridade de clique, vida, modo musical, análise de música importada, tela de seleção e salvamento.
- `reflex_beat_unit_test.gd`: valida funções e partes específicas dos scripts principais, como managers, biblioteca de músicas, beatmaps `.osu`, salvamento, áudio, alvo, HUD, menus, partículas e transições.

Para rodar:

```powershell
.\run_tests.ps1
```

Se o Godot não estiver no PATH:

```powershell
.\run_tests.ps1 -GodotPath "C:\caminho\Godot_v4.x-stable_win64_console.exe"
```

Quando alguma suite falha, o `run_tests.ps1` mostra o log do erro na tela. Os logs também ficam salvos em:

```text
.godot\reflex_beat_rules_test.log
.godot\reflex_beat_unit_test.log
```

## Documentação Acadêmica

- `docs/RELATORIO.md`: relatório acadêmico e GDD completo do projeto.
- `docs/SLIDES_APRESENTACAO.md`: proposta de slides para apresentação.
- `docs/TEXTOS_APRESENTACAO.md`: exemplos de falas e textos de apoio.
- `docs/GDD.md`: resumo do design do jogo.
- `docs/ARQUITETURA.md`: explicação técnica da arquitetura.
- `docs/APRESENTACAO.md`: roteiro resumido de apresentação.

## Checklist De Entrega

- Cenas conectadas por caminhos `res://` válidos.
- Botões do menu, telas informativas e Game Over conectados aos scripts.
- Scripts principais usados por cenas, autoloads ou classes do jogo.
- Seleção/importação de músicas com autores reutilizáveis.
- Pontuação implementada conforme os limites de tempo definidos.
- Vida, combo, precisão e high score atualizados durante a partida.
- Modo treino sem Game Over por erro e com métricas próprias.
- Game Over chamado quando a vida chega a 0 no modo clássico.
- Save em JSON implementado com `FileAccess` e `JSON.stringify`.
- Documentação técnica e roteiro de apresentação disponíveis em `docs/`.

## Melhorias Futuras

- Adicionar ranking local com várias partidas.
- Criar diferentes padrões de spawn.
- Implementar temas visuais desbloqueáveis.
- Adicionar suporte a teclado ou controle.
- Criar efeitos de partículas para acertos perfeitos.
- Adicionar tela de pausa.

## Suporte A Beatmaps osu!

A tela Fases / Musicas aceita arquivos `.osu` e pacotes `.osz`. O importador valida `Mode: 0`, localiza `AudioFilename`, copia beatmap e audio para `user://imported_beatmaps/`, salva o mapa em `user://custom_songs.json` e toca o audio real na fase.

A adaptacao mantem a identidade do Reflex Beat:

- Hit circles viram alvos normais de mouse.
- Sliders viram sequencias de teclado com W, A, S e D.
- Spinners viram acoes com Espaco.
- O jogo usa a timeline do beatmap importado em vez de gerar alvos por BPM ou por analise de energia.
- Beatmaps densos sao simplificados por dificuldade para nao atrasar a musica.
- Arquivos MP3, OGG/OGA e WAV importados diretamente continuam usando analise simples de energia como antes.

Detalhes tecnicos: `docs/OSU_BEATMAPS.md`.
