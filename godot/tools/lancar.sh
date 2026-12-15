#!/usr/bin/env bash
# Prepara um lançamento do Holobeasts (Godot). NÃO publica nada sozinho:
# monta tudo em uma pasta e mostra os comandos finais para conferir antes.
#
#   tools/lancar.sh base  TAG   -> EXE + APK completos (precisa da chave do Android)
#   tools/lancar.sh pacote TAG  -> só os pacotes .pck de atualização (PC e Android)
#
# TAG é o nome da Release no GitHub (ex.: v50). A versão vem de core/game.gd (VERSION)
# e a versão de fábrica de core/patch.gd (BASE).
#
# Variáveis para assinar o APK (nunca coloque a senha no repositório):
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER, GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
set -euo pipefail
MODO=${1:?use: base|pacote}
TAG=${2:?informe a TAG, ex.: v50}
cd "$(dirname "$0")/.."
REPO=gabriel01dev/duelo-holografico
VER=$(grep -oP '^const VERSION := \K[0-9]+' core/game.gd)
BASE=$(grep -oP '^const BASE := \K[0-9]+' core/patch.gd)
OUT=${OUT:-/tmp/holobeasts-$TAG}
URL=https://github.com/$REPO/releases/download/$TAG
rm -rf "$OUT" && mkdir -p "$OUT/files"
echo "versão $VER, fábrica $BASE -> $OUT"

if [ "$MODO" = base ]; then
  [ "$VER" = "$BASE" ] || { echo "num lançamento base, VERSION ($VER) e BASE ($BASE) devem ser iguais"; exit 1; }
  : "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?falta a senha da chave do Android}"
  godot --headless --path . --export-release "Windows" "$OUT/files/Holobeasts.exe"
  godot --headless --path . --export-release "Android" "$OUT/files/Holobeasts.apk"
  rm -f "$OUT/files/"*.idsig
else
  [ "$VER" -gt "$BASE" ] || { echo "um pacote precisa de VERSION ($VER) maior que BASE ($BASE)"; exit 1; }
  godot --headless --path . --export-pack "Windows" "$OUT/files/game-desktop-$VER.pck"
  godot --headless --path . --export-pack "Android" "$OUT/files/game-android-$VER.pck"
fi

# partes de até 90 MB para o ramo temporário bin-TAG (o workflow monta e publica a Release)
python3 - "$OUT" "$TAG" "$VER" "$BASE" "$URL" "$MODO" <<'PY'
import hashlib, json, os, sys
out, tag, ver, base, url, modo = sys.argv[1:]
ver, base = int(ver), int(base)
files = {}
for name in sorted(os.listdir(out + '/files')):
    p = out + '/files/' + name
    h = hashlib.sha256(); parts = []
    with open(p, 'rb') as f:
        i = 0
        while True:
            b = f.read(90 * 1024 * 1024)
            if not b: break
            h.update(b)
            part = 'parts/%s.%02d' % (name, i)
            os.makedirs(out + '/branch/parts', exist_ok=True)
            open(out + '/branch/' + part, 'wb').write(b)
            parts.append(part); i += 1
    files[name] = {'parts': parts, 'sha': h.hexdigest(), 'size': os.path.getsize(p)}
    print(name, files[name]['size'], files[name]['sha'])
json.dump({'files': files}, open(out + '/branch/release.json', 'w'), indent=1)
open(out + '/branch/notes.md', 'w').write('Holobeasts %s (versão do jogo %d)\n' % (tag, ver))
# manifesto lido pelo jogo (release/godot.json no ramo main)
m = {'ver': ver, 'base': base, 'notes': {'pt': [], 'en': []}, 'pck': {}, 'full': {}}
if modo == 'base':
    m['full'] = {'desktop': url + '/Holobeasts.exe', 'android': url + '/Holobeasts.apk'}
else:
    for k in ('desktop', 'android'):
        n = 'game-%s-%d.pck' % (k, ver)
        m['pck'][k] = {'url': url + '/' + n, 'sha': files[n]['sha'], 'size': files[n]['size']}
json.dump(m, open(out + '/godot.json', 'w'), ensure_ascii=False, indent=1)
print('\nmanifesto:', json.dumps(m, ensure_ascii=False))
PY

cat <<EOF

Pronto em $OUT. Para publicar (confira antes!):
  1) Release: copie $OUT/branch para um ramo novo "bin-$TAG" (a partir do main) e dê push;
     o workflow .github/workflows/release.yml monta os arquivos, confere o SHA-256 e cria a Release $TAG.
  2) Depois que a Release existir: escreva as novidades em "notes" (pt e en, frases curtas, sem explicações) e copie $OUT/godot.json
     para release/godot.json no main (é o que o jogo consulta para se atualizar).
  3) Só no lançamento base: em version.json, suba shell.win.ver e shell.android.ver apontando
     para $URL/Holobeasts.exe e .apk (com sha e size acima) para os apps antigos instalarem o novo.
EOF
