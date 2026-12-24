# Modelos gerados por IA (Tripo / Meshy): pasta de revisão

Esta pasta guarda as versões geradas por IA **sem substituir nada**: o jogo não carrega nada daqui até
que um modelo seja aprovado e ligado no código.

> **Atenção ao exportar:** os presets usam `export_filter="all_resources"`, então tudo dentro de
> `res://` entra no EXE e no APK. Antes de gerar uma build com modelos aqui, acrescente
> `assets/models/generated_ai/*` ao `exclude_filter` (hoje é `tools/*`) dos três presets, para o APK
> não crescer com modelos ainda em revisão.

---

## 1. Como o jogo usa cada entidade hoje (levantado do código)

### Câmera e leitura em tela
- Arena: `Camera3D` com FOV 55, na posição (0, 16, 17) olhando para (0, 0, 0). A vista aberta fica
  em (0, 22, 26), cerca de 40° de cima, então **a silhueta é vista de cima e de 3/4**: o topo da
  cabeça, as costas e os chifres contam mais que o perfil.
- Cada criatura ganha um **contorno (rim) na cor do elemento** (`Beast._setup_rig`), além do núcleo e
  dos olhos que brilham. Os modelos novos precisam de áreas separadas para o núcleo e os olhos (emissão).
- Plataformas: Windows e **Android** (o APK roda em celular). Orçamento sugerido: **4–8 mil triângulos
  por criatura**, uma textura de 1024 px. No pior caso ficam 6 criaturas, 2 duelistas e o Titã na tela.

### Escalas e colisores (em `core/pmatch.gd` e `scenes/arena.gd`)
| Coisa | Medida no jogo |
|---|---|
| Altura da criatura no campo | `CARD_H = 1.4` × `u.scale` (o `Beast` normaliza pela caixa do modelo) |
| Colisor da criatura (batida direta) | círculo no plano XZ, raio `0.55 × scale` |
| Esfera arremessada | raio `BR = 0.34` |
| Célula do portal | `CW 2.7 × CD 3.4` (9 slots, espaçamento de 4,1 × 4,2) |
| Arena | octógono de raio `RA = 12.5` |
| Pilar de ricochete | raio `BUMP_R = 0.55` |
| Rampa / turbo | 0,5 × 0,7 / 1,15 × 0,6 |
| Duelista no campo | altura 1,55 |

Consequência: o modelo pode ter qualquer altura (o jogo reescala), mas **a pegada no chão precisa
caber num círculo de raio ≈ 0,55 quando a altura é 1,4**. Ou seja, largura e comprimento no chão de no
máximo ~0,8× a altura. Caudas e asas podem passar disso, porque não colidem. Corpos muito compridos
(serpente, kraken) passariam a parecer maiores que o colisor.

### As 16 criaturas: como são feitas hoje
Elas **não são arquivos .glb**: são montadas em código por `core/forge.gd` (peças metálicas, núcleo
elemental) e animadas por código em `core/beast_rig.gd` (respiração, passos, asas, cauda,
tentáculos, golpes). As **15 skins** (`Forge.SKIN`) trocam as cores do metal, do traje, do acabamento e
da energia, peça por peça.

| id | Nome | Conceito (forge.gd) | Elemento | Corpo / locomoção | Precisa de |
|---|---|---|---|---|---|
| c1 | Barkling | cervo de casca e galhadas | terra | quadrúpede, cauda | rig quadrúpede |
| c2 | Buzzle | vespa-guerreira de cristal | ar | voa, asas-lâmina | rig com asas / anim. de voo |
| c3 | Sporo | tartaruga-sapo com cogumelos | água/terra | quadrúpede baixo | rig quadrúpede |
| c4 | Bramblor | golem de espinhos | terra | bípede | rig humanoide |
| c5 | Ashskull | dino de crânio blindado | fogo/terra | bípede, cauda | rig bípede com cauda |
| c6 | Duskhood | raptor-ninja de capuz | fogo | bípede, cauda | rig bípede com cauda |
| c7 | Gnawbone | hiena de ossos, mandíbula enorme | terra | quadrúpede, cauda | rig quadrúpede |
| c8 | Hexie | serpente-feiticeira | fogo/ar | flutua | sem pernas: balanço por código |
| c9 | Flitwing | morcego-dragão | ar | voa, asas de membrana | rig com asas |
| c10 | Stingeye | escorpião de olho único | fogo/terra | pinças, cauda | rig de 6+ patas (manual) |
| c11 | Dunehorn | rinoceronte-carneiro blindado | ar/fogo | quadrúpede | rig quadrúpede |
| c12 | Chilimp | dragão de fogo alado | fogo | quadrúpede alado | rig quadrúpede com asas |
| c13 | Dewby | cavaleiro aquático de barbatanas | água | bípede, cauda | rig humanoide |
| c14 | Snapclaw | caranguejo-tanque | água/terra | pinças | rig de patas (manual) |
| c15 | Voltfin | tubarão-arraia elétrico | água/ar | flutua, cauda | sem pernas: balanço por código |
| c16 | Inkmaw | kraken lendário | água | flutua, tentáculos | tentáculos (manual) |

### Outras entidades
- **Duelistas:** criador de personagem (`core/avatar.gd` + `avatar_parts.gd`), com peças trocáveis
  sobre os esqueletos KayKit (`Barbarian/Knight/Mage/Rogue*.glb`, `gear.glb`). **Não trocar por IA:**
  um modelo inteiro de IA quebraria a troca de rosto, cabelo e roupa.
- **Dragão Titã:** gerado em código ao longo de uma curva enrolada na parede (`core/arena_world.gd`),
  e a esfera sobe pelas costas dele. Também não dá para trocar por um modelo estático.
- **Peças de jogo da arena** (rampas, turbos, pilares, portais, gemas, esferas): são primitivas com a
  mesma medida da física. **Não trocar**: qualquer diferença visual faria a colisão parecer errada.
- **Decoração (sem colisão):** obeliscos, cristais, rochas flutuantes, telões, cenário do Modo
  História (vila, trilha, clareira), baú 3D das Caixas, as 6 armas (`WEAP`). **São os melhores
  candidatos para IA**, porque não mexem na jogabilidade.
- `M_*.glb` e `Skeleton_*.glb` em `assets/models/` estão em `Data.MON_MDL`, mas as criaturas já vêm
  do `Forge`. Parecem sobras da versão anterior (vale confirmar antes de apagar).

---

## 2. O que muda se as criaturas virarem .glb de IA

1. **Animação:** o `Beast` já tem um caminho para .glb com `AnimationPlayer` (`Beast._setup` e
   `ACT_MON`). Ele espera clipes chamados `Idle`, `Walk`, `Bite_Front`, `HitRecieve`, `Death` e
   `Yes`/`Dance`/`Jump`, e `Flying` para os voadores. O modelo de IA precisa chegar **riggado e com
   esses clipes** (o auto-rig do Meshy/Tripo cobre humanoide e quadrúpede; patas de inseto, pinças e
   tentáculos precisam de rig manual no Blender).
2. **Skins:** um modelo de IA vem com **uma textura pintada**, então as 15 skins deixam de funcionar
   como hoje. Saídas possíveis: (a) gerar a textura em tons de cinza com máscaras e tingir por shader;
   (b) gerar uma versão por skin (caro); (c) manter o `Forge` para as skins e usar a IA só na base.
3. **Golpes especiais:** os golpes de `SUPER` animam peças do rig por nome (cauda, asas, pinças).
   Com .glb, esses golpes precisam ser refeitos com ossos.

**Recomendação:** começar por **um piloto com 2 criaturas** (por exemplo c4 Bramblor, bípede, e c11
Dunehorn, quadrúpede), as duas com auto-rig. Comparar no jogo com a câmera real antes de fazer o lote.

---

## 3. Lista de revisão (preencher a cada modelo gerado)

| Arquivo | Origem | Tris | Escala ok (pegada ≤ r 0,55 @ h 1,4) | Rig | Clipes | Skins | Status |
|---|---|---|---|---|---|---|---|
| (vazio: nenhum modelo gerado ainda) | | | | | | | |
