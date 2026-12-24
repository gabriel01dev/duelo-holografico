# Holobeasts · 50 ideias em formato de prompt

Cada bloco é um prompt pronto para colar. As ideias que já existem em parte no jogo têm um aviso ⚠️ dizendo o que já está pronto. O prompt manda reaproveitar isso e fazer só o que é novo.

## 01 · Arenas temáticas rotativas

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Crie 3 variações da arena do Campo de Portais (Gelo, Lava, Pântano) que mudam a física e o visual: Gelo com atrito menor (a esfera desliza mais), Lava com poças que dão impulso e queimam 5 de Poder, Pântano com lama que freia. A arena muda a cada partida contra a IA e é sorteada com a semente compartilhada no online. Arquivos: core/pmatch.gd (física), core/arena_world.gd (visual), scenes/arena.gd.

Entregue: Constantes por tema em PMatch, materiais e partículas por tema, sorteio determinístico no online, teste em tools/test_pm.gd. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 02 · Clima dinâmico na arena

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Adicione clima que muda durante a partida: vento (força lateral constante na esfera, com bandeiras e partículas mostrando a direção), chuva (atrito um pouco menor e gotas na tela) e neblina (alcance visual menor). Mostre um ícone no HUD com a direção e a força do vento. O clima precisa ser determinístico no online (semente nrng).

Entregue: Função de clima em PMatch aplicada em step_ball, efeitos em Env3D, ícone no HUD, replay do online respeitando o clima. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 03 · Power-ups no campo
> ⚠️ Já existe: gemas de Poder, cristais de trilha, turbos e rampas. Use esse sistema (gems_fill / trails_fill em scenes/arena.gd) e só adicione os power-ups novos.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: gemas de Poder, cristais de trilha, turbos e rampas. Use esse sistema (gems_fill / trails_fill em scenes/arena.gd) e só adicione os power-ups novos.

Tarefa: Adicione 4 power-ups que aparecem no campo e são pegos pela esfera: Ímã (puxa gemas próximas por 3 s), Escudo (ignora o próximo choque com parede sem perder velocidade), Turbo Duplo (o próximo turbo vale o dobro) e Fantasma (atravessa criaturas rivais). Ícones 3D girando, som e texto flutuante ao pegar.

Entregue: Lista de power-ups em PMatch, efeito em step_ball, visual em ArenaWorld, eventos no replay do online. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 04 · Esferas especiais com efeito
> ⚠️ Já existe: escolha de esfera/cor do jogador (St.ball()) e tipos de arremesso (P.SHOTS). Reaproveite e adicione só os efeitos novos.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: escolha de esfera/cor do jogador (St.ball()) e tipos de arremesso (P.SHOTS). Reaproveite e adicione só os efeitos novos.

Tarefa: Crie esferas com mecânica própria, liberadas por nível ou na Loja: Esfera Quicante (ricocheteia mais nas paredes), Esfera Pesada (empurra criaturas rivais no choque), Esfera Fantasma (atravessa o primeiro obstáculo) e Esfera Elétrica (dá +10 de Poder ao passar perto de uma criatura aliada). Cada uma com visual diferente no make_sphere.

Entregue: Dados das esferas em core/data.gd, efeito na física, visual no make_sphere de ArenaWorld, tela de escolha. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 05 · Modo 2v2 online
> ⚠️ Já existe: online 1v1 com fila, salas e replay de posições (core/net.gd, functions/api/v1/[[path]].js). Reaproveite o mesmo transporte.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: online 1v1 com fila, salas e replay de posições (core/net.gd, functions/api/v1/[[path]].js). Reaproveite o mesmo transporte.

Tarefa: Crie um modo 2 contra 2: cada dupla divide os portais, os turnos alternam entre os 4 jogadores, e capturar 4 portais vence. Fila com pv (versão da física), sala com 4 códigos e espelhamento correto do campo para cada lado.

Entregue: Tabela e rotas novas no servidor, fila 2v2 em Net, arena.gd suportando 4 lados, tela de busca. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 06 · Festa de portais com 4 jogadores

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Modo casual com 4 jogadores (IA ou online) num campo de 12 portais: todos arremessam ao mesmo tempo numa rodada de 20 s, e quem tiver mais portais após 5 rodadas vence. Foco em caos divertido e partidas de 3 minutos.

Entregue: PMatch com N lados, simulação de várias esferas por rodada, HUD com placar de 4, IA para completar a sala. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 07 · Jogada da partida (destaque)
> ⚠️ Já existe: gravação de posições da esfera para o online (_rec_push / _net_replay em scenes/arena.gd). Use essa gravação.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: gravação de posições da esfera para o online (_rec_push / _net_replay em scenes/arena.gd). Use essa gravação.

Tarefa: No fim da partida, mostre automaticamente a melhor jogada (maior Poder ganho ou captura dupla) num replay com câmera cinematográfica e câmera lenta no impacto, com botão Pular.

Entregue: Pontuação de jogadas durante a partida, armazenamento do melhor rec, replay com câmera de cinema na tela de resultado. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 08 · Compartilhar clipe

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Botão Compartilhar na tela de resultado que gera um GIF/MP4 curto (6 s) da jogada da partida com a marca Holobeasts e abre o compartilhamento do Android. No PC, salva na pasta de imagens.

Entregue: Captura de frames do viewport, codificação leve, integração com a intent de compartilhar do Android. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 09 · Dificuldade adaptativa da IA
> ⚠️ Já existe: IA com planos de mira, salto e batida (ai_turn, ai_jump_plan, ai_hit_plan). Ajuste a IA existente.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: IA com planos de mira, salto e batida (ai_turn, ai_jump_plan, ai_hit_plan). Ajuste a IA existente.

Tarefa: A IA deve se adaptar ao jogador: depois de 2 derrotas seguidas ela erra mais a força e escolhe alvos piores; depois de 3 vitórias seguidas ela usa saltos, batidas e o Titã com mais frequência. Mostre o nível do rival (Fácil/Normal/Difícil) no HUD.

Entregue: Parâmetro de habilidade em PMatch, histórico em St, rótulo no HUD. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 10 · Campo de treino livre
> ⚠️ Já existe: partida de treino contra a IA e o tutorial das primeiras partidas (_coach_frame). Crie só o modo sandbox novo.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: partida de treino contra a IA e o tutorial das primeiras partidas (_coach_frame). Crie só o modo sandbox novo.

Tarefa: Modo Treino Livre sem rival: o jogador arremessa quantas vezes quiser, com metas opcionais (acertar um portal específico, pegar 3 gemas, completar uma trilha, saltar uma rampa) e estrelas por meta.

Entregue: Cena ou modo em arena.gd sem turnos de IA, lista de metas, estrelas salvas em St. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 11 · Desafios de precisão diários

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Um minijogo diário de 5 arremessos com alvos no chão (anéis de 100/50/10 pontos), ranking diário entre amigos e recompensa por bater a meta.

Entregue: Cena de desafio usando a física de PMatch, semente do dia igual para todos, rota de ranking no servidor. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 12 · Chefe cooperativo (raid)
> ⚠️ Já existe: chefes na Torre de Desafios (scenes/tower.gd, Data.RAW.TOWER). Reaproveite os chefes e crie só o modo cooperativo.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: chefes na Torre de Desafios (scenes/tower.gd, Data.RAW.TOWER). Reaproveite os chefes e crie só o modo cooperativo.

Tarefa: Evento semanal em que todos os jogadores atacam juntos um chefe gigante: cada partida contra ele tira vida global, e uma barra mostra o progresso do servidor. Recompensa para todos quando ele cai.

Entregue: Rota no servidor com vida global, tela do chefe, partida especial contra o chefe. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 13 · Evolução de criaturas
> ⚠️ Já existe: níveis de criatura por cópias repetidas (coleção). Use esses níveis como requisito.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: níveis de criatura por cópias repetidas (coleção). Use esses níveis como requisito.

Tarefa: Ao chegar no nível 5, a criatura pode evoluir para uma segunda forma: modelo maior, peças novas (chifres, asas, placas) montadas em BeastRig/Forge, Poder base maior e uma animação de evolução com luz e partículas.

Entregue: Dados de evolução em Data, montagem procedural da forma 2 em Forge, cena de evolução na coleção. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 14 · Fusão de criaturas

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Laboratório de fusão: combine 2 criaturas para criar uma híbrida com visual misturado (cabeça de uma, corpo e cauda da outra) e elemento duplo. Custa cópias e cristais.

Entregue: Gerador de híbrido em Forge/BeastRig, regras de elemento duplo nas batalhas, tela de fusão. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 15 · Novo elemento e 4 criaturas
> ⚠️ Já existe: 16 criaturas e os elementos fogo, água, ar, terra, luz e trevas (Data, Env3D.elem_fx).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: 16 criaturas e os elementos fogo, água, ar, terra, luz e trevas (Data, Env3D.elem_fx).

Tarefa: Adicione o elemento Eletro com 4 criaturas novas (comum, rara, épica, lendária), vantagens e desvantagens equilibradas na tabela de elementos e assinatura visual própria em elem_fx (raios azuis).

Entregue: Dados em core/data.gd, modelos procedurais em Forge, efeitos em Env3D, ajuste da tabela de elementos. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 16 · Sinergia de elementos no time

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Bônus quando o time tem elementos combinados: 2 iguais dão +5% de Poder, 3 iguais dão +10%, e combinações especiais (fogo+ar, água+terra) dão um efeito extra. Mostre a sinergia na montagem do time.

Entregue: Cálculo em PMatch.setup, ícones na tela pick, texto na batalha. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 17 · Novas Cartas Portal
> ⚠️ Já existe: Cartas Portal com afinidade e bônus (bronze/prata/ouro). Adicione só cartas novas com efeito de campo.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: Cartas Portal com afinidade e bônus (bronze/prata/ouro). Adicione só cartas novas com efeito de campo.

Tarefa: Crie 6 cartas com efeito no campo: Portal Espelho (inverte o Poder), Portal Gélido (congela a criatura rival por 1 turno), Portal Ímã (puxa esferas próximas), Portal Duplo (vale 2 capturas), Portal Sombrio (esconde o Poder até a batalha) e Portal Arco-íris (vale como qualquer elemento).

Entregue: Dados das cartas, regras em PMatch, visual dos portais em ArenaWorld. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 18 · Habilidade durante a rolagem

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Cada criatura ganha 1 habilidade ativa que pode ser usada 1 vez por partida durante a rolagem (botão no celular, tecla F no PC): Investida (dash para frente), Salto (pula sem rampa), Curva (vira forte) e Freio Total.

Entregue: Habilidades em Data, efeito em step_ball, botão no HUD, evento no replay do online. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 19 · Partida rápida de 3 minutos

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Modo Rápido: campo com 6 portais, 2 capturas para vencer, relógio de turno menor e fila online separada. Ideal para jogar no ônibus.

Entregue: Variante de regras em PMatch (alvo de capturas e casas), botão no menu, fila com modo no servidor. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 20 · Super golpe com cinemática
> ⚠️ Já existe: super golpe com câmera lenta e efeitos de elemento (_super_move em scenes/arena.gd). Melhore o que existe.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: super golpe com câmera lenta e efeitos de elemento (_super_move em scenes/arena.gd). Melhore o que existe.

Tarefa: Transforme o super golpe numa cinemática de 2 s exclusiva por criatura: câmera em close, fundo escurecido com a cor do elemento, nome do golpe em letras grandes e impacto com tremor de tela.

Entregue: Roteiro de câmera por criatura, overlay de nome, sem atrasar o online. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 21 · Lobby com dia e noite
> ⚠️ Já existe: lobby 3D com a criatura em destaque (scenes/menu.gd _build_world).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: lobby 3D com a criatura em destaque (scenes/menu.gd _build_world).

Tarefa: Faça o lobby seguir o horário do aparelho: manhã, tarde, pôr do sol e noite, com céu, luzes e estrelas diferentes e eventos visuais raros (estrela cadente, aurora).

Entregue: Ciclo em menu.gd usando a hora local, presets de luz e céu. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 22 · Conquistas com medalhas

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Sistema de conquistas com 40 medalhas (ex.: 100 vitórias, combo ×10, 50 aberturas perfeitas, completar a Torre, capturar todas as criaturas da História). Notificação ao conquistar, tela de medalhas no perfil e recompensa em cristais/caixas.

Entregue: Lista em Data, contadores em St atualizados em match_end e eventos da arena, tela de conquistas, toast com o som ach. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 23 · Missões semanais e de temporada
> ⚠️ Já existe: missões diárias do Passe (St.pass_daily). Adicione só as semanais e de temporada.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: missões diárias do Passe (St.pass_daily). Adicione só as semanais e de temporada.

Tarefa: Missões semanais (7 por semana, mais difíceis, mais XP do Passe) e missões de temporada (longas, com recompensa exclusiva).

Entregue: Estrutura em St igual à das diárias, aba nova na tela do Passe. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 24 · Calendário de login de 28 dias
> ⚠️ Já existe: prêmio diário que cresce com dias seguidos (St.dly, menu.gd _daily). Evolua esse sistema em vez de criar outro.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: prêmio diário que cresce com dias seguidos (St.dly, menu.gd _daily). Evolua esse sistema em vez de criar outro.

Tarefa: Transforme o prêmio diário num calendário de 28 dias visível, com prêmios grandes nos dias 7, 14, 21 e 28 (skin exclusiva no 28) e recuperação de 1 dia perdido por cristais.

Entregue: Novo layout do modal diário, tabela de prêmios, regra de recuperação. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 25 · Evento semanal com ranking
> ⚠️ Já existe no servidor: tabela evt (evento semanal) criada para a versão HTML. Traga para o Godot usando essa tabela.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe no servidor: tabela evt (evento semanal) criada para a versão HTML. Traga para o Godot usando essa tabela.

Tarefa: Evento semanal com tema (ex.: Semana do Fogo: criaturas de fogo valem pontos em dobro), pontos por partida, ranking do evento e recompensas por faixa.

Entregue: Rotas net/evt no servidor reaproveitando evt, tela do evento no Godot, pontuação em match_end. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 26 · Temporadas com reset de liga
> ⚠️ Já existe: troféus, ligas (Bronze a Lenda) e Temporada 1 (St.LIGAS, SEASON). Adicione só o reset e as recompensas.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: troféus, ligas (Bronze a Lenda) e Temporada 1 (St.LIGAS, SEASON). Adicione só o reset e as recompensas.

Tarefa: No fim de cada temporada, recompense pela liga máxima alcançada (moldura, título, cristais) e reduza os troféus parcialmente. Tela de fim de temporada.

Entregue: Lógica de fechamento no servidor, recompensas em St, tela comemorativa. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 27 · Ranking global e de amigos

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Rankings de troféus: global, do país e entre amigos, com top 100, a sua posição e o avatar de cada jogador.

Entregue: Rota no servidor com índice por troféus, tela de ranking, cache de 5 minutos. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 28 · Torneio semanal

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Torneio de fim de semana com chaveamento de 8 jogadores (online ou IA para completar), partidas eliminatórias e prêmio para o campeão e o vice.

Entregue: Tabelas no servidor, tela de chaveamento, integração com a fila online. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 29 · Maestria de criatura

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Cada criatura ganha estrelas de maestria pelo uso (partidas, vitórias, super golpes): bronze, prata, ouro e mestre, com recompensas cosméticas (aura, título) por criatura.

Entregue: Contadores por criatura em St, tela na coleção, aura visual no BeastRig. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 30 · Títulos, molduras e insígnias
> ⚠️ Já existe: perfil com estatísticas, liga e maior sequência (core/acc_ui.gd).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: perfil com estatísticas, liga e maior sequência (core/acc_ui.gd).

Tarefa: Adicione títulos (ex.: Rei das Rampas), molduras de avatar e insígnias que aparecem no perfil, no HUD da partida e para o rival online.

Entregue: Dados cosméticos, equipar no perfil, envio no me_hi do online. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 31 · Rastros e efeitos de esfera cosméticos
> ⚠️ Já existe: escolha de cor/esfera (St.ball) e o rastro de luz da 2.2 (_trail_frame).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: escolha de cor/esfera (St.ball) e o rastro de luz da 2.2 (_trail_frame).

Tarefa: Coleção de rastros cosméticos (fogo, estrelas, arco-íris, pixel) e efeitos de abertura da esfera, sem alterar a física. Visíveis para o rival online.

Entregue: Dados cosméticos, variações do rastro, loja/caixas, envio no online. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 32 · Emotes no online

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Roda de 6 emotes durante a partida online (ícones animados com som curto sobre o duelista), com cooldown e opção de silenciar o rival.

Entregue: Mensagem nova no Net, roda de emotes no HUD, animação sobre o herói. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 33 · Chat rápido com frases prontas
> ⚠️ Já existe: chat do clã (scenes/clan.gd). Crie só o chat rápido da partida.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: chat do clã (scenes/clan.gd). Crie só o chat rápido da partida.

Tarefa: Frases prontas seguras (Boa!, Que jogada!, GG, Quase!) durante a partida online, traduzidas automaticamente para o idioma do rival.

Entregue: Lista de frases PT/EN, envio por código no Net, balão no HUD. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 34 · Convide um amigo
> ⚠️ Já existe no servidor: tabela refs (indicações) da versão HTML. Reaproveite.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe no servidor: tabela refs (indicações) da versão HTML. Reaproveite.

Tarefa: Código de convite no perfil: quem convida e quem entra ganham recompensas quando o novo jogador completa 3 partidas.

Entregue: Rotas no servidor usando refs, tela de convite com compartilhar, entrega das recompensas. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 35 · Primeira vitória do dia
> ⚠️ Já existe: bônus de cristais na primeira vitória do dia (St.match_end, cr.fw). Só deixe visível e mais forte.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: bônus de cristais na primeira vitória do dia (St.match_end, cr.fw). Só deixe visível e mais forte.

Tarefa: Mostre no menu um selo Primeira vitória do dia: +25 cristais e uma caixa comum, com contador até o próximo dia.

Entregue: Indicador no menu e no resultado, prêmio extra. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 36 · Baú de vitórias

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Cada vitória enche 1 de 4 espaços de um baú; ao completar 4 o baú abre com recompensa boa. Barra visível no menu e no resultado.

Entregue: Contador em St, entrega via give_box, barra no menu. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 37 · Passe cooperativo do clã
> ⚠️ Já existe: clãs (scenes/clan.gd) e o Passe de Batalha.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: clãs (scenes/clan.gd) e o Passe de Batalha.

Tarefa: Trilha de recompensas do clã: todos os membros somam pontos de partidas da semana e liberam prêmios coletivos.

Entregue: Soma no servidor por clã, trilha na tela do clã. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 38 · Modo História Capítulo 2
> ⚠️ Já existe: Capítulo 1 completo e o gancho para o Pântano Nublado (scenes/story.gd).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: Capítulo 1 completo e o gancho para o Pântano Nublado (scenes/story.gd).

Tarefa: Crie o Capítulo 2, O Pântano Nublado: novo mapa, 6 treinadores, 4 criaturas selvagens novas, um chefe e a Insígnia da Névoa, continuando a história da Fenda.

Entregue: Mapa e eventos em story.gd, diálogos PT/EN, batalhas e recompensas. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 39 · Torre infinita
> ⚠️ Já existe: Torre de Desafios com 10 andares (scenes/tower.gd). Mantenha a torre atual e adicione o modo infinito depois dela.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: Torre de Desafios com 10 andares (scenes/tower.gd). Mantenha a torre atual e adicione o modo infinito depois dela.

Tarefa: Após o andar 10, liberar andares procedurais infinitos com dificuldade crescente e modificadores aleatórios, com ranking do andar máximo.

Entregue: Gerador de andares em St.tower_cfg, modificadores, ranking. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 40 · Guerra de clãs
> ⚠️ Já existe: clãs, membros e chat.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: clãs, membros e chat.

Tarefa: Guerra semanal entre 2 clãs: cada vitória online de um membro soma pontos para o clã, e o clã vencedor ganha recompensas e um estandarte.

Entregue: Pareamento de clãs no servidor, placar na tela do clã. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 41 · Companheiro no lobby
> ⚠️ Já existe: criatura em destaque no lobby.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: criatura em destaque no lobby.

Tarefa: A criatura do lobby reage ao toque (pula, dança, faz som), mostra humor conforme vitórias e derrotas e às vezes traz um presente pequeno.

Entregue: Interação em menu.gd, estados de humor, animações do BeastRig. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 42 · Modo foto

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Modo foto no lobby e no resultado: câmera livre, poses do duelista e da criatura, filtros e moldura Holobeasts, salvando a imagem no aparelho.

Entregue: Câmera livre, poses, salvar PNG na galeria no Android. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 43 · Poses de vitória e danças

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Colecionáveis de pose de vitória e dança para o duelista, usados no fim da partida e no lobby.

Entregue: Animações no esqueleto do avatar, coleção e equipar. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 44 · Decoração do lobby
> ⚠️ Já existe: fundos escolhidos em Estilo (scenes/style.gd).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: fundos escolhidos em Estilo (scenes/style.gd).

Tarefa: Itens decorativos 3D colocáveis no lobby (estátuas de criaturas, troféus, luzes, plantas holográficas).

Entregue: Lista de itens, posições salvas em St, modo de edição. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 45 · Skins de criatura com geometria nova
> ⚠️ Já existe: skins de criatura (tint e cores). Mantenha e adicione skins que mudam a forma.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: skins de criatura (tint e cores). Mantenha e adicione skins que mudam a forma.

Tarefa: Skins que trocam peças do modelo (chifres de cristal, armadura quebrada, asas de fogo) e o material (metal oxidado, quitina com veias brilhantes), montadas em Forge/BeastRig sem refazer o rig.

Entregue: Sistema de peças por skin, shader com emissão e rachaduras, 2 skins de exemplo. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 46 · Reconexão no online
> ⚠️ Já existe: detecção de rival que saiu (_foe_left).

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: detecção de rival que saiu (_foe_left).

Tarefa: Se a conexão cair, o jogador tem 30 s para voltar à mesma partida no ponto atual. A IA joga por ele enquanto isso.

Entregue: Estado da sala no servidor, retomada no Net, IA substituta. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 47 · Acessibilidade

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Opções de modo daltônico (cores dos elementos com padrões), tamanho do texto, vibração, reduzir efeitos e tremores de tela, e legenda para sons importantes.

Entregue: Configurações em menu.gd _settings, aplicação em UI e Env3D. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 48 · Notificações

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Notificações locais no celular: prêmio diário pronto, baú de vitórias, evento começando e amigo convidando. Opção de desligar cada uma.

Entregue: Notificações locais do Android via plugin, agendamento ao sair do jogo. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 49 · Qualidade automática para celular fraco

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Tarefa: Detecte o desempenho nos primeiros segundos e ajuste sozinho: sombras, partículas, resolução 3D e 30/60 FPS. Mostre a opção manual nas configurações.

Entregue: Medição de FPS, presets em ArenaWorld/Env3D, opção nas configurações. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```

## 50 · Assistir partidas de amigos
> ⚠️ Já existe: replay de posições do online. Use o mesmo fluxo de eventos.

```text
Projeto: Holobeasts (Godot 4, GDScript), repositório gabriel01dev/duelo-holografico, jogo na pasta godot/. Antes de mudar qualquer coisa, leia os arquivos citados e confira se parte disso já existe no jogo: se existir, reaproveite e implemente só o que for novo, sem duplicar sistemas. Regras do projeto: pacotes de atualização não registram class_name novo (use preload); celular fica em pé (720×1280) e PC deitado (1280×720); todo texto em PT e EN com Game.L(); progresso salvo em St (core/store.gd); trabalhe num branch e não publique nada para os jogadores sem minha aprovação.

Aviso: Já existe: replay de posições do online. Use o mesmo fluxo de eventos.

Tarefa: Na lista de amigos, botão Assistir para ver uma partida online em andamento com alguns segundos de atraso e câmera livre.

Entregue: Rota de leitura das mensagens da sala para espectadores, modo espectador em arena.gd. Teste com uma partida automática (--auto) e me mostre capturas antes de concluir.
```
