# AGENTS.md

## Objetivo do projeto

Este projeto é um jogo 2D chamado Reflex Beat, desenvolvido para uma atividade universitária de Programação de Jogos.

O jogo é inspirado em jogos de reflexo e ritmo, mas deve ser autoral. Não copiar nomes, assets, interfaces, beatmaps, músicas, sons ou elementos protegidos de jogos existentes.

## Tecnologia

- Godot 4
- GDScript
- Cenas `.tscn`
- Scripts organizados em `scripts/`
- Documentação em `docs/`

## Estilo de código

- Código limpo
- Nomes claros
- Funções pequenas
- Responsabilidades separadas
- Comentários apenas onde ajudam a entender a lógica
- Evitar duplicação
- Evitar lógica excessivamente complexa

## Estrutura desejada

- `game_manager.gd`: fluxo principal da partida
- `target.gd`: comportamento dos alvos
- `score_manager.gd`: pontuação, combo e precisão
- `difficulty_manager.gd`: progressão de dificuldade
- `save_manager.gd`: salvar e carregar recordes
- `hud.gd`: interface do jogador
- `audio_manager.gd`: sons e feedback sonoro
- `main_menu.gd`: menu inicial
- `game_over.gd`: tela final
- `background_fx.gd`: fundo visual desenhado por código
- `hit_particles.gd`: partículas simples de acerto
- `screen_transition.gd`: transições suaves entre telas

## Regras de implementação

- Não usar assets externos protegidos por direitos autorais
- Preferir formas geométricas, cores e animações criadas no próprio Godot
- O projeto deve ser fácil de abrir e testar
- O projeto deve ser fácil de apresentar em sala
- Todas as funcionalidades principais devem estar documentadas

## Antes de finalizar

Verificar:
- O menu inicia o jogo
- O modo treino funciona
- Os alvos aparecem corretamente
- O clique dentro do alvo conta como acerto
- O clique fora conta como erro
- O alvo expirado conta como miss
- A vida diminui corretamente
- O combo aumenta e zera corretamente
- A pontuação é calculada corretamente
- O Game Over aparece
- O recorde é salvo e carregado
- README e documentos em `docs/` estão completos
