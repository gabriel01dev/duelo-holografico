# Holobeasts — atualizações

Este repositório guarda as atualizações do jogo **Holobeasts** (versão atual: **49**).
O aplicativo para Windows (EXE) e para Android (APK) consulta o arquivo `version.json` daqui ao abrir.
Quando existe uma versão nova, ele baixa sozinho só os arquivos que mudaram (pasta `files/`) e reinicia.
O jogador não precisa baixar outro EXE ou APK.

- `version.json`: versão, novidades e a lista de arquivos com o código de verificação (sha256) de cada um.
- `files/`: os arquivos do jogo (página, sons, texturas, modelos 3D).
- **Site oficial (downloads):** <https://holobeasts.pages.dev/> (espelho: <https://gabriel01dev.github.io/duelo-holografico/>)
- **Jogar no navegador:** <https://holobeasts.pages.dev/jogar/>
- **Relatar um problema ou sugerir algo:** aba *Issues* deste repositório.
- **Servidor online próprio:** veja `servidor/LEIA-ME.md` e `net.json`.
- **Política de privacidade:** <https://gabriel01dev.github.io/duelo-holografico/privacidade.html>
- **Baixar o jogo:** página de Releases deste repositório (EXE, APK e versão sem instalar). O app também baixa daí quando o próprio aplicativo muda.


Não edite estes arquivos à mão: um código de verificação errado faz a atualização ser recusada.

## Novidades da versão 49

- O visual colorido voltou no lugar do tema escuro e frio da v46: barras azuis, botão Batalhar amarelo, botões laterais com ícones coloridos e o lobby 3D roxo
- A arena voltou ao céu roxo e rosa, com luzes, neblina e efeitos coloridos (sem o filtro frio)
- O Dragão Titã ganhou escamas roxas, veios e asas rosa, olhos dourados e um sopro rosa e dourado
- Os itens novos da arena (obeliscos, telões e Pilares de Ricochete) agora usam as cores do jogo
- O menu mantém a faixa de novidades e os losangos dos elementos no botão Batalhar; em telas baixas os botões laterais ficam menores para não cortar
- As otimizações de desempenho da v48 continuam valendo

## Novidades da versão 48

- **Desempenho:** o lobby 3D não fica mais desenhando por trás da partida; o antisserrilhado não é mais aplicado duas vezes quando o bloom está ligado; o menu perdeu os desfoques animados (`backdrop-filter`/`blur`) e as animações que recalculavam o layout a cada quadro
- **Regras novas dos portais (adaptadas ao Holobeasts):**
  - Portais em três níveis: Bronze, Prata e Ouro (um de cada no deck)
  - Habilidades em três cores: Vermelha, Azul e Verde (uma de cada)
  - Seis atributos: Fogo, Água, Ar, Terra, Luz e Trevas; cada portal dá um bônus diferente para cada atributo
  - Fase de Preparação: quando o campo está vazio, cada jogador coloca um portal antes de jogar
  - Pilha de usados: depois de uma batalha ou de um erro, a criatura vai para a pilha de usados; quando a mão acaba, todas voltam (Recarga) e as habilidades também
  - Captura Dupla: se duas criaturas suas param no mesmo portal sem rival, você captura o portal
  - Na batalha, os dois jogadores usam habilidades em sequência até os dois passarem; o empate vai para quem chegou primeiro
  - A narração mostra a conta: base + portal + habilidades = total
  - Novas habilidades: Clarão Solar, Presa do Eclipse e Correntes de Gelo
  - Vence quem capturar 3 portais
- **Dragão Titã:** escamas com relevo e veias brilhantes, asas com membrana, garras e contorno neon, 26 runas na espinha, chifres e boca brilhando; a passagem tem clarão, gongo e o Sopro do Titã
- **Arena:** quatro Pilares de Ricochete (+5 na bola), oito obeliscos com feixes de luz, dois telões com o placar e um anel de runas girando no céu
- **Interface:** faixa de novidades e botão Batalhar com anel e elementos no menu, botões com cor própria, cutscene de vitória/derrota com o personagem vencedor e a equipe, e tela de resultado com os dois duelistas, as equipes e o placar

## Novidades da versão 47

- O código do modo hexagonal antigo foi apagado do jogo (tabuleiro, montagem de deck, escolha de duelista e armas, combate por turnos, cenas e tutorial antigos). O script principal do jogo passou de 587 KB para 397 KB e o CSS perdeu cerca de 900 regras sem uso
- As texturas HD das arenas antigas (chãos e céus) foram removidas: cerca de 63 MB a menos na pasta `files/`
- A Ajuda mostra as regras do Campo de Portais (esferas) no lugar das regras antigas

## Novidades da versão 46

- Visual escuro e frio: a arena ganhou céu noturno, neblina, luzes e cores de aço e gelo, com um filtro de cor frio na batalha; o lobby e os menus ficaram mais limpos (fundo escuro, ícones monocromáticos) com decorações de holograma: grade de luz no chão, aurora fria, anéis girando, cantos e linhas de luz animadas, brilho no botão Batalhar e na interface da batalha
- O modo antigo do tabuleiro hexagonal foi removido do jogo; a aba Deck saiu da barra inferior
- Treino, Torre, Tutorial e Batalhar abrem o Campo de Portais (esferas); o time de 3 criaturas, portais e habilidades fica salvo para a próxima partida
- Online novo com esferas: convites de amigos e busca de partida continuam; cada jogador vê o arremesso do outro reproduzido, e as gemas, portais e o Dragão Titã ficam iguais nas duas telas
- Emojis e figurinhas na partida online pelo botão de carinha no canto da tela
- Sair da partida online conta como derrota; se o rival desconectar, você vence

## Novidades da versão 45

- Gráficos novos na arena do Campo de Portais: céu de crepúsculo com estrelas, brilho neon (bloom, desligado na qualidade Baixa), reflexos no chão, ladrilhos hexagonais, luzes de contorno nas criaturas e poeira de luz no ar
- Rampas de SALTO: a esfera que cruza a crista com velocidade voa por cima das criaturas da fileira da frente (+15 de Poder por rampa); a trajetória prevista mostra o salto
- Anéis TURBO nas laterais: aceleram a esfera (+5 de Poder)
- Batida direta: acertar em cheio uma criatura do rival tira Poder (vida) dela, até 120; em troca, a esfera fica sem o bônus de abertura no momento certo
- O rival também salta nas rampas e tenta batidas diretas
- Barra de vida em cima das criaturas em campo; a câmera esconde o duelista quando ele taparia a visão

## Novidades da versão 44

- O rival agora mira no Dragão Titã de propósito (cerca de 1 em cada 3 jogadas, quando a queda perto do portal compensa), com o aviso "RIVAL VAI NO TITÃ!"
- A câmera mostra o rival mirando no arco; nas costas do dragão ele tenta pegar as esferas +10
- Vale também para os treinadores e chefes da História

## Novidades da versão 43

- Dragão Titã: um dragão gigante enrolado na lateral esquerda da arena, com um arco rosa "TITÃ ▲" aberto na grade
- Mire no arco e lance com força: a esfera sobe nas costas do dragão, com câmera seguindo a subida
- Nas costas do dragão há 8 esferas de Poder (+10); use ◀ ▶ (ou ←/→, ou arraste) para pegá-las
- No fim, a cabeça do dragão ruge e lança a esfera perto do portal mais próximo, com +20 de bônus
- A mira mostra o caminho até o arco e o ponto onde a esfera vai cair depois da subida
- A esfera do rival também pode subir no dragão (ela tenta pegar as esferas de Poder)

## Novidades da versão 42

- Arremesso novo no Campo de Portais: o duelista segura a esfera na mão com um anel de seleção, inclina o corpo enquanto carrega a força e lança a esfera com animação
- Bandeja de esferas redesenhada: cada esfera tem a cor e o ícone do elemento da criatura; a escolhida fica maior com anel girando
- Medidor de força grande em arco, que enche de verde a vermelho, com a faixa ideal marcada (★) e o botão de lançar enchendo junto
- Enquanto a esfera rola: botões ◀ ▶ grandes (segurar) e aviso "MOVA A ESFERA!", barra de força da esfera e contador de Poder coletado
- Esferas de Poder (+10) espalhadas pelo campo: a esfera que passar por cima ganha o bônus
- Arena com mais coisas: borda brilhante, pilares dos 4 elementos com feixes de luz, cristais e rochas flutuantes
- Elementos em destaque: aura colorida embaixo das criaturas, ícones de elemento nas etiquetas, no alvo e na batalha
- Escolha de criaturas com vitrine 3D (gire arrastando), fotos 3D nos cards, atributos e botão de avançar sempre visível embaixo
- A aba Portais saiu da barra de baixo; o modo continua no botão Portais do menu principal

## Novidades da versão 41

- Campo de Portais mais frenético: a esfera corre mais rápido, as animações entre as jogadas ficaram mais curtas e o rival joga mais depressa
- Cronômetro de 15 segundos para arremessar (com aviso nos últimos 5); se o tempo acabar, a esfera sai sozinha
- Música mais épica na arena (as faixas de batalha mais rápidas e a do chefe nos duelos com a rival e o guardião), som de impacto ao lançar a esfera e no início de cada batalha
- Esfera personalizável: por padrão ela tem a cor do elemento da criatura; dá para escolher 8 cores na tela de cartas do Campo de Portais ou em Menu › Mochila na História
- Loja da Vila (História) agora vende criaturas, e o estoque cresce quando você vence a rival e o guardião; também vende esferas Dourada, Arco-íris e Galáxia
- Batalhas contra criaturas selvagens dão 45 moedas

## Novidades da versão 40

- Golpe especial no Campo de Portais: a criatura que vence a batalha solta um golpe com efeitos, câmera de cinema, retrato na tela, tremor e clarão
- Cada uma das 16 criaturas tem o seu golpe (raízes, enxame, chuva de esporos, muralha de espinhos, salto vulcânico, lâminas das sombras, mordida, maldição, onda sônica, raio do olho, tempestade de areia, sopro de fogo com meteoro, maremoto, pinça com gêiser, trovões e abismo)
- Arremesso melhor: segure o botão (ou Espaço) para carregar a força e solte para jogar; um alvo no chão mostra onde a esfera vai parar
- Física da esfera: quica ao cair, deixa rastro na cor do elemento, solta faíscas na parede, é puxada de leve para o centro do portal quando está devagar, e dá para dar efeito com ←/→ ou arrastando enquanto ela rola

## Novidades da versão 39

- Modo História, Capítulo 1 (A Floresta do Guardião): mundo aberto em 3D para andar pela Vila Raiz, a Trilha da Floresta e a Clareira do Guardião
- NPCs com diálogo, mato alto com criaturas selvagens que podem ser capturadas com Esferas Vazias, baús, loja (esferas, tônicos e cartas) e menu de equipe, mochila e cartas
- Treinadores que desafiam quando você passa na frente, duelo com a rival e chefe com criatura gigante, todos no Campo de Portais
- Campo de Portais mais leve: criaturas menores, do tamanho das cartas, criadas uma vez só e sem recompilar materiais no meio da partida (menos travadas)
- O jogo baixa a resolução sozinho quando o aparelho não aguenta, para manter as animações suaves

## Novidades da versão 38
- Campo de Portais novo: arena 3D com câmera atrás do duelista, Cartas Portal no campo e esferas que rolam até elas
- Mira com trava no portal, 4 tipos de arremesso (Normal, Forte, Curva ← e Curva →), medidor de força e anel para abrir no tempo certo
- Batalha de Poder: o portal se abre, cada lado usa uma habilidade e quem tiver mais Poder captura o portal; capture 3 para vencer

## Novidades da versão 37
- Correção: arena 3D do modo Portais não aparecia
- Textos do modo Portais ficam em português; tela de habilidades com margem lateral

## Novidades da versão 36
- Campo de Portais redesenhado: arena 3D com câmera em perspectiva, portais holográficos e estilingue
- Arremesso em arco com trajetória; ao pousar, a esfera abre e o monstro se transforma
- Habilidades do duelo principal na batalha do portal (mão de ataques + Supremo); montagem por criatura antes da partida

## Novidades da versão 35
- Novo modo Campo de Portais: escolha 3 criaturas, coloque cartas de arma/mapa e arremesse monstros no tabuleiro
- Batalhas no portal usam poder da criatura + bônus da carta; capture 3 portais ou derrote o time rival
- Jogável contra a IA no menu principal (botão Portais), sem alterar Treino, Online, Loja ou progressão

## Novidades da versão 34
- Loja nova em tela própria: botão Loja na barra de baixo, com Destaques, Cristais, Míticas, Duelistas e Criaturas
- Mítica da semana: uma skin Mítica com 25% de desconto, troca toda segunda-feira
- Primeira compra em dobro: qualquer pacote de cristais vem com o dobro na primeira compra
- Skin do dia −30%, Baús do dia e Passe Premium juntos nos Destaques, com contagem regressiva das ofertas
