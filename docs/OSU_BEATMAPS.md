# Suporte A Beatmaps osu!

Reflex Beat reconhece arquivos `.osu` avulsos e pacotes `.osz`. O jogo nao copia a jogabilidade do osu!: ele adapta beatmaps osu! standard para uma fase autoral de reflexo.

## O Que E Importado

O parser le:

- `General`: `AudioFilename` e `Mode`.
- `Metadata`: titulo, artista, criador e nome da dificuldade.
- `Difficulty`: AR, OD, CS, `SliderMultiplier` e `SliderTickRate`.
- `TimingPoints`: BPM base e timing herdado para velocidade de slider.
- `HitObjects`: hit circles, sliders e spinners de osu! standard.

O importador aceita apenas `Mode: 0`. Modos Taiko, Catch e Mania sao rejeitados com erro claro.

O resultado e salvo em `user://custom_songs.json`, junto das musicas importadas pelo usuario. Beatmap e audio sao copiados para `user://imported_beatmaps/<id>/`, entao a biblioteca nao depende do caminho externo original.

## Adaptacao De Gameplay

- Hit circles viram alvos normais clicaveis com o mouse.
- Sliders viram sequencias de teclado com W, A, S e D.
- Spinners viram acoes com Espaco, no formato `space_mash`.

O tamanho da sequencia depende da duracao estimada do objeto e da dificuldade escolhida. Objetos longos geram mais teclas, dentro de limites para manter a fase apresentavel.

Cada objeto tem `spawn_time_ms`, `hit_time_ms` e `expire_time_ms`. A pontuacao usa a diferenca entre o tempo real da musica e `hit_time_ms`; o visual aparece antes do tempo de acerto usando Approach Rate.

Beatmaps densos sao simplificados por dificuldade. Circulos muito proximos podem ser ignorados em vez de atrasar a timeline da musica.

## Importacao .osz

Pacotes `.osz` sao abertos com `ZIPReader` e extraidos para `user://imported_beatmaps/<id>/`. Todas as dificuldades `.osu` encontradas no pacote sao cadastradas quando possuem audio valido e `Mode: 0`.

## Arquivos De Audio

Ao importar um `.osu`, o audio deve estar na mesma pasta do beatmap ou no caminho relativo indicado por `AudioFilename`. Se o audio nao existir, a importacao falha com:

`Arquivo de audio nao encontrado: <caminho>`

Se o audio importado falhar ao iniciar a fase, o jogo mostra erro e volta para a selecao em vez de iniciar mudo.

Arquivos MP3, OGG/OGA e WAV importados diretamente continuam usando a analise simples de energia do audio, sem timeline `.osu`.

## Scripts Envolvidos

- `scripts/osu_beatmap_parser.gd`: parseia o arquivo `.osu`.
- `scripts/song_library.gd`: salva o beatmap importado na biblioteca.
- `scripts/music_select.gd`: aceita `.osu` e `.osz` no seletor de importacao.
- `scripts/game_manager.gd`: executa a timeline e cria alvos de mouse, prompts WASD ou prompts Espaco.
- `scripts/audio_manager.gd`: toca o audio real sem usar analise de energia quando existe timeline `.osu`.
