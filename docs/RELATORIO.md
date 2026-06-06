# Relatório Acadêmico e GDD Completo - Reflex Beat

## Identificação do Projeto

**Nome do jogo:** Reflex Beat  
**Gênero:** Jogo 2D de reflexo e ritmo visual  
**Tecnologia principal:** Godot 4  
**Linguagem:** GDScript  
**Tipo de projeto:** Atividade universitária de Programação de Jogos  
**Plataforma-alvo:** Computadores capazes de executar projetos Godot 4  
**Entrada principal:** Mouse ou touchpad  

## 1. Introdução

Reflex Beat é um jogo 2D autoral desenvolvido com foco em reflexo, precisão e tomada rápida de decisão. A proposta consiste em apresentar alvos circulares em posições aleatórias da tela, exigindo que o jogador clique nesses alvos antes que desapareçam. A cada ação, o jogo registra informações importantes de desempenho, como pontuação, combo, precisão, acertos, erros, misses e vida.

O projeto foi desenvolvido para uma disciplina de Programação de Jogos e procura demonstrar conceitos fundamentais de desenvolvimento em Godot 4, como cenas, scripts, sinais, colisão, entrada do usuário, instanciação dinâmica, interface gráfica, persistência de dados e feedback visual/sonoro. O jogo evita o uso de assets externos protegidos por direitos autorais, utilizando formas geométricas, cores, animações e sons gerados dentro do próprio projeto.

Além de cumprir uma função prática como jogo jogável, Reflex Beat também foi estruturado para ser compreensível em contexto acadêmico. A organização dos arquivos, a separação de responsabilidades entre scripts e a documentação do projeto foram pensadas para facilitar apresentação, manutenção e expansão futura.

## 2. Objetivo do Projeto

O objetivo principal do projeto é criar um jogo 2D funcional em Godot 4 que avalie reflexo e precisão do jogador por meio de mecânicas simples, progressivas e mensuráveis.

Os objetivos específicos são:

- Implementar um jogo com menu, modo clássico, modo treino, tela de instruções, créditos e Game Over.
- Implementar seleção de fases/músicas com autores, dificuldades e importação de áudio.
- Criar alvos circulares que aparecem em posições aleatórias válidas da tela.
- Detectar corretamente cliques dentro e fora dos alvos.
- Calcular pontuação com base no tempo de reação.
- Controlar combo, precisão, vida e dificuldade progressiva.
- Salvar recordes em arquivo JSON local.
- Gerar feedback visual e sonoro sem utilizar assets externos protegidos.
- Organizar o projeto em cenas, scripts e documentos adequados para uma entrega acadêmica.

## 3. Descrição do Jogo

Reflex Beat apresenta ao jogador um alvo circular por vez. Cada alvo possui tempo de vida limitado e deve ser clicado antes de expirar. Quando o jogador acerta o alvo, recebe uma avaliação de desempenho baseada no tempo de reação: PERFEITO, ÓTIMO, BOM ou RUIM. Essa avaliação determina os pontos base do clique, que ainda recebem bônus de combo.

Caso o jogador clique fora do alvo, a ação é considerada erro. Caso o alvo expire antes de ser clicado, a ação é considerada MISS. No modo clássico, erros e misses reduzem a vida do jogador. Quando a vida chega a zero, a partida termina e a tela de Game Over exibe as estatísticas finais.

O jogo possui também um modo treino. Nesse modo, não há Game Over por erro e a vida não é exibida. O objetivo é permitir que o jogador pratique livremente, observando tempo médio de reação, acertos, erros, misses e precisão.

Além dos modos direto e treino, o projeto inclui a tela Fases / Músicas. Nela o jogador escolhe um autor, uma música e uma dificuldade. As músicas internas usam BPM e tons gerados por código; músicas importadas tocam o arquivo real e geram alvos por análise simples de energia. A importação permite selecionar autores existentes ou criar novos autores reutilizáveis, evitando duplicatas por erro de digitação.

## 4. Justificativa

A escolha de um jogo de reflexo se justifica por sua adequação ao estudo de conceitos essenciais de programação de jogos. A mecânica principal é simples o suficiente para ser implementada de maneira clara, mas também permite explorar sistemas importantes, como controle de estado, temporização, dificuldade progressiva, colisão, entrada do usuário, interface e persistência.

Reflex Beat também é adequado para uma disciplina universitária porque permite demonstrar o funcionamento do jogo durante a apresentação de forma objetiva. Em poucos minutos, é possível mostrar o menu, a geração de alvos, a detecção de cliques, o cálculo de pontuação, a perda de vida, o modo treino, o Game Over e o salvamento de recordes.

Outro ponto relevante é a decisão de não usar assets externos protegidos por direitos autorais. Essa restrição incentiva o uso de recursos próprios, como desenhos por código, cores, animações, efeitos simples e sons sintetizados, reforçando a autoria do projeto e evitando dependência de material de terceiros.

## 5. Tecnologias Utilizadas

| Tecnologia | Uso no projeto |
| --- | --- |
| Godot 4 | Motor de jogo utilizado para criação das cenas, interface, entrada, colisão e execução geral. |
| GDScript | Linguagem utilizada para implementar a lógica do jogo. |
| Cenas `.tscn` | Estruturação das telas e objetos principais do jogo. |
| `Area2D` e `CollisionShape2D` | Detecção circular de clique nos alvos. |
| `Control`, `Label`, `Button`, `ProgressBar` | Construção da interface do usuário. |
| `Timer` | Controle do intervalo entre spawns de alvos. |
| `Tween` | Animações de escala, fade, feedback e transições. |
| `FileAccess` e `JSON` | Salvamento e carregamento de recordes em arquivo local. |
| `AudioStreamGenerator` | Geração de sons simples por código. |

## 6. Público-Alvo

O público-alvo principal do projeto é composto por estudantes e professores envolvidos na avaliação de uma disciplina de Programação de Jogos. O jogo também pode ser compreendido por jogadores casuais interessados em desafios rápidos de reflexo e precisão.

Por possuir regras simples e feedback imediato, Reflex Beat não exige experiência avançada em jogos. O jogador precisa apenas compreender que deve clicar nos alvos antes que desapareçam.

## 7. Escopo do Projeto

O escopo implementado inclui:

- Menu inicial.
- Modo clássico.
- Modo treino.
- Seleção de fases/músicas.
- Importação de músicas MP3, OGG/OGA e WAV.
- Reuso de autores na importação.
- Tela Como Jogar.
- Tela Créditos.
- Tela Game Over.
- Geração aleatória de alvos.
- Sistema de vida.
- Sistema de pontuação.
- Sistema de combo.
- Sistema de precisão.
- Sistema de dificuldade progressiva.
- Salvamento local em JSON.
- Feedback visual e sonoro.
- Fundo visual desenhado por código.
- Barra visual de vida.
- Partículas simples ao acertar.
- Flash visual em erros e misses.
- Transições suaves entre telas.

O projeto não inclui ranking com múltiplos jogadores, beatmaps oficiais, músicas protegidas incluídas no pacote, loja, sistema de conquistas ou multiplayer.

## 8. Mecânicas Implementadas

### 8.1 Geração de Alvos

Os alvos são instanciados dinamicamente a partir da cena `Target.tscn`. O `game_manager.gd` calcula uma posição aleatória válida considerando o tamanho da tela, o raio atual do alvo e uma margem superior reservada para a HUD. Isso evita que os alvos apareçam parcialmente fora da tela ou atrás da interface.

### 8.2 Clique Correto

O alvo utiliza `Area2D` com `CollisionShape2D` circular. Mesmo com a colisão configurada, o script `target.gd` também verifica a distância entre o ponto clicado e o centro do alvo. Assim, o clique correto depende de estar dentro do raio circular.

### 8.3 Clique Errado

Quando o jogador clica e o alvo não consome o evento de entrada, o `game_manager.gd` considera a ação como erro. No modo clássico, esse erro reduz a vida em 8 pontos e zera o combo. No modo treino, o erro é contabilizado, mas não causa Game Over.

### 8.4 Expiração do Alvo

Cada alvo possui tempo de vida. O script `target.gd` verifica continuamente quanto tempo passou desde a criação do alvo. Quando o tempo de vida é atingido, o alvo emite o sinal de expiração, que é tratado como MISS pelo `game_manager.gd`.

### 8.5 Vida

No modo clássico, a vida inicial é 100. Acertos recuperam 1 ponto de vida, limitado a 100. Cliques errados reduzem 8 pontos, e alvos perdidos reduzem 12 pontos. Quando a vida chega a 0 ou menos, o jogo chama a tela de Game Over.

### 8.6 Combo

O combo aumenta em 1 a cada acerto. Erros e misses zeram o combo. O maior combo da partida é registrado e exibido na tela final.

### 8.7 Precisão

A precisão é calculada com base na relação entre acertos e total de ações. O total de ações considera acertos, erros e misses.

```text
precisão = acertos / (acertos + erros + misses) * 100
```

### 8.8 Modo Treino

O modo treino utiliza a mesma lógica de alvos, pontuação, combo e precisão, mas não encerra a partida por perda de vida. A HUD esconde a vida e exibe tempo médio de reação, acertos, erros, misses e precisão.

### 8.9 Feedback Visual e Sonoro

O jogo apresenta feedback textual para acertos e misses. Acertos exibem a avaliação obtida e a pontuação do clique. Além disso, há partículas simples ao acertar, flash vermelho ao errar ou perder alvo, animações de escala nos alvos e sons sintetizados por código.

## 9. Sistema de Pontuação

A pontuação é calculada no script `score_manager.gd`. O tempo de reação é medido a partir do momento de criação do alvo até o clique correto.

| Tempo de clique | Avaliação | Pontos base |
| --- | --- | --- |
| Até 0.25 segundos | PERFEITO | 300 |
| Até 0.50 segundos | ÓTIMO | 200 |
| Até 0.85 segundos | BOM | 100 |
| Após 0.85 segundos, antes de expirar | RUIM | 50 |
| Clique errado ou alvo perdido | MISS | 0 |

Após definir os pontos base, o jogo aplica bônus de combo:

```text
pontos finais = pontos base + combo * 5
```

No código, o combo é incrementado antes do cálculo dos pontos finais, ou seja, o acerto atual já contribui para o bônus.

## 10. Sistema de Dificuldade

A dificuldade é controlada pelo script `difficulty_manager.gd`. O nível aumenta a cada 10 acertos. Conforme o nível sobe, o jogo reduz o raio dos alvos, reduz o tempo de vida dos alvos e diminui o intervalo entre spawns.

Valores definidos:

| Parâmetro | Valor inicial | Valor mínimo |
| --- | ---: | ---: |
| Raio do alvo | 48 | 24 |
| Tempo de vida | 1.4s | 0.65s |
| Intervalo de spawn | 0.8s | 0.25s |

Essa progressão torna o jogo mais desafiador ao longo do tempo, mas os limites mínimos impedem que a dificuldade fique inviável.

## 11. Arquitetura do Projeto

O projeto segue uma organização modular, separando cenas, scripts, documentação e pastas de assets.

```text
reflex-beat/
├── project.godot
├── README.md
├── AGENTS.md
├── docs/
├── scenes/
├── scripts/
└── assets/
```

### 11.1 Cenas Principais

| Cena | Função |
| --- | --- |
| `MainMenu.tscn` | Tela inicial com navegação para os modos e telas informativas. |
| `Game.tscn` | Cena principal da partida. |
| `Target.tscn` | Cena instanciada para representar cada alvo circular. |
| `MusicSelect.tscn` | Tela de seleção de autor, música, dificuldade e importação. |
| `GameOver.tscn` | Tela de estatísticas finais. |
| `HowToPlay.tscn` | Tela de instruções. |
| `Credits.tscn` | Tela de créditos do projeto. |

### 11.2 Fluxo de Telas

```text
MainMenu -> Game -> GameOver -> Game
MainMenu -> Game -> GameOver -> MainMenu
MainMenu -> HowToPlay -> MainMenu
MainMenu -> Credits -> MainMenu
MainMenu -> Game em modo treino -> MainMenu
MainMenu -> MusicSelect -> Game em modo musical -> GameOver
```

### 11.3 Autoloads

O projeto usa autoloads definidos em `project.godot`:

- `SaveManager`: responsável por salvar e carregar recordes.
- `AudioManager`: responsável por gerar sons simples por código.

## 12. Principais Scripts

| Script | Responsabilidade |
| --- | --- |
| `main_menu.gd` | Conecta botões do menu, inicia jogo, treino e abre telas informativas. |
| `game_manager.gd` | Controla fluxo da partida, spawn, vida, treino, Game Over e feedback. |
| `music_select.gd` | Controla seleção/importação de músicas, autores e dificuldades. |
| `song_library.gd` | Mantém músicas internas, músicas importadas, autores e regras musicais. |
| `target.gd` | Controla alvo, desenho, colisão, tempo de vida e animações. |
| `score_manager.gd` | Calcula pontuação, combo, precisão e tempo médio de reação. |
| `difficulty_manager.gd` | Controla nível, raio, tempo de vida e intervalo de spawn. |
| `save_manager.gd` | Salva e carrega recordes em JSON. |
| `audio_manager.gd` | Gera sons simples para acerto, erro, Game Over e menu. |
| `hud.gd` | Atualiza interface, vida, combo, precisão, nível, recorde e treino. |
| `game_over.gd` | Exibe estatísticas finais e controla botões da tela final. |
| `background_fx.gd` | Desenha fundo escuro animado com gradiente e elementos decorativos. |
| `hit_particles.gd` | Gera partículas simples ao acertar um alvo. |
| `screen_transition.gd` | Aplica fade de entrada e saída entre telas. |

## 13. Conceitos de Programação de Jogos Aplicados

### 13.1 Sistema de Cenas

O projeto utiliza cenas separadas para menu, jogo, alvo, Game Over e telas informativas. Essa separação torna o projeto mais organizado e facilita manutenção.

### 13.2 Instanciação Dinâmica

Os alvos são instanciados durante a execução da partida, permitindo que sejam criados em posições aleatórias e com parâmetros variáveis de dificuldade.

### 13.3 Entrada do Usuário

O jogo processa eventos de mouse para diferenciar cliques corretos e incorretos.

### 13.4 Colisão

O uso de `Area2D` e `CollisionShape2D` permite detectar cliques sobre alvos circulares.

### 13.5 Sinais

Os alvos emitem sinais de acerto e expiração. A HUD emite sinal para voltar ao menu. Esses sinais reduzem acoplamento direto entre objetos.

### 13.6 Loop de Atualização

O método `_process` é usado em alvos e efeitos visuais para controlar expiração, redesenho e animações por tempo.

### 13.7 Interface Gráfica

A interface usa elementos `Control`, como labels, botões, painéis e barra de progresso.

### 13.8 Animações

O projeto utiliza `Tween` para animação de escala, desaparecimento, feedback textual e transições.

### 13.9 Persistência

Recordes são salvos em arquivo JSON local, permitindo que dados importantes permaneçam entre execuções.

### 13.10 Balanceamento

A dificuldade progressiva demonstra balanceamento por meio da alteração de raio, tempo de vida e intervalo de spawn.

## 14. Direção Visual e Interface

A direção visual utiliza fundo escuro, cores vibrantes nos alvos e elementos de interface de leitura rápida. O objetivo é manter o foco do jogador no alvo atual, sem poluir a tela.

Elementos visuais implementados:

- Fundo com gradiente escuro.
- Linhas e círculos decorativos desenhados por código.
- Alvos coloridos com brilho e pulso.
- Círculo externo de aproximação.
- Feedback textual colorido por avaliação.
- Partículas simples ao acertar.
- Flash vermelho em erro ou MISS.
- Barra visual de vida.
- Botões com estados visuais de normal, hover e pressionado.
- Fade entre telas.

## 15. Áudio

O áudio é gerado pelo `audio_manager.gd` usando `AudioStreamGenerator`. O projeto possui sons simples para:

- Acerto.
- Erro.
- Game Over.
- Interação de menu.
- Tons de apoio para fases musicais internas.
- Análise simples de energia em músicas importadas.

Essa solução mantém o projeto autoral nas músicas internas e evita dependência de arquivos protegidos incluídos no pacote. A importação permite que o usuário teste arquivos próprios localmente.

## 16. Persistência de Dados

O salvamento é feito em:

```text
user://reflex_beat_save.json
```

Dados persistidos:

- Maior pontuação.
- Melhor precisão.
- Maior combo.
- Menor tempo médio de reação no modo treino.

O `SaveManager` carrega os dados ao iniciar e salva novos resultados quando uma partida clássica termina ou quando o modo treino registra melhor tempo médio de reação.

## 17. Testes Realizados

Durante a preparação do projeto, foram realizadas verificações de consistência com foco nos principais critérios de entrega.

### 17.1 Testes de Estrutura

- Verificação da existência dos arquivos obrigatórios.
- Verificação da organização em `scenes/`, `scripts/`, `docs/` e `assets/`.
- Verificação dos caminhos `res://` usados por cenas e scripts.

### 17.2 Testes de Navegação

- Conferência dos botões do menu inicial.
- Conferência dos botões de retorno das telas informativas.
- Conferência dos botões da tela de Game Over.
- Verificação do fluxo entre menu, jogo, treino, créditos, instruções e Game Over.

### 17.3 Testes de Regras

- Conferência da regra de pontuação por tempo de reação.
- Conferência do bônus de combo.
- Conferência da fórmula de precisão.
- Conferência da perda e recuperação de vida.
- Conferência da progressão de dificuldade a cada 10 acertos.
- Conferência da diferença entre modo clássico e modo treino.

### 17.4 Testes de Persistência

- Verificação do uso de arquivo JSON local.
- Conferência dos campos salvos: pontuação, precisão, combo e tempo médio de treino.

### 17.5 Testes Automatizados

- Suíte em `tests/reflex_beat_rules_test.gd`.
- Execução por `run_tests.ps1`.
- Cobertura de pontuação, dificuldade, alvos, vida, salvamento, modo musical, importação de música e reuso de autores.

### 17.6 Observação

Como o projeto é feito em Godot, recomenda-se que a validação final seja realizada abrindo o arquivo `project.godot` no Godot 4 e testando uma partida completa manualmente.

## 18. Dificuldades Encontradas

As principais dificuldades técnicas do projeto estão relacionadas a transformar uma mecânica simples em uma experiência completa e apresentável.

Entre os pontos que exigem maior atenção estão:

- Garantir que os alvos nunca apareçam parcialmente fora da tela.
- Diferenciar corretamente clique dentro e fora do alvo.
- Calcular pontuação e combo sem misturar responsabilidades no mesmo script.
- Manter o modo treino diferente do modo clássico sem duplicar toda a lógica.
- Implementar salvamento em JSON de forma simples e compreensível.
- Criar feedback visual e sonoro sem usar assets externos protegidos.
- Organizar a HUD para mostrar várias informações sem prejudicar a leitura do jogo.

## 19. Possíveis Melhorias Futuras

Algumas melhorias futuras possíveis são:

- Adicionar tela de pausa.
- Criar ranking local com histórico de partidas.
- Implementar diferentes padrões de spawn.
- Adicionar temas visuais desbloqueáveis.
- Criar novos efeitos visuais para acertos perfeitos.
- Adicionar suporte a teclado ou controle.
- Criar opções de configuração de dificuldade inicial.
- Adicionar exportação de resultados da partida.

Essas melhorias não fazem parte do escopo atual, mas poderiam ampliar a profundidade e a apresentação do projeto.

## 20. Critérios de Avaliação Atendidos

| Critério | Situação |
| --- | --- |
| Projeto em Godot 4 | Atendido |
| Uso de GDScript | Atendido |
| Organização em cenas e scripts | Atendido |
| Menu funcional | Implementado |
| Modo clássico | Implementado |
| Modo treino | Implementado |
| Fases / músicas | Implementado |
| Importação com autores reutilizáveis | Implementada |
| Pontuação | Implementada |
| Vida | Implementada |
| Combo | Implementado |
| Precisão | Implementada |
| Dificuldade progressiva | Implementada |
| Game Over | Implementado |
| Salvamento JSON | Implementado |
| Testes automatizados | Implementados |
| Documentação | Implementada |
| Assets autorais ou gerados por código | Atendido |

## 21. Conclusão

Reflex Beat cumpre a proposta de um jogo 2D autoral, funcional e adequado para uma disciplina de Programação de Jogos. O projeto demonstra a aplicação prática de conceitos fundamentais de desenvolvimento em Godot 4, incluindo cenas, scripts, colisão, sinais, entrada do usuário, interface, animações, persistência e balanceamento de dificuldade.

A mecânica central é simples, mas permite avaliar claramente o desempenho do jogador por meio de pontuação, combo, precisão e vida. A existência do modo treino amplia a utilidade do jogo, permitindo prática sem interrupção por Game Over. O modo de fases/músicas adiciona uma camada de ritmo e personalização sem depender de assets protegidos incluídos no pacote. A documentação, a arquitetura modular e a ausência de assets protegidos contribuem para que o projeto seja apresentável, compreensível e adequado ao contexto acadêmico.

Assim, Reflex Beat representa uma entrega completa e coerente com os objetivos propostos para uma atividade universitária de Programação de Jogos.
