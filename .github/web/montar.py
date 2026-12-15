# Monta o site a partir de files/ (a versão do EXE/APK).
# Uso: python3 .github/web/montar.py SAIDA          -> site completo: página de downloads na raiz e o jogo em jogar/
#      python3 .github/web/montar.py SAIDA --jogo   -> só o jogo na raiz (pacote do itch.io)
import os, re, shutil, sys, json, html
out = sys.argv[1]; so_jogo = '--jogo' in sys.argv
if os.path.exists(out): shutil.rmtree(out)
jogo = out if so_jogo else os.path.join(out, 'jogar')
shutil.copytree('files', jogo)
p = os.path.join(jogo, 'index.html'); s = open(p, encoding='utf-8').read()
s = s.replace('<script>window.DH_EXE=true</script>', '')   # sem atualizador: o site já é sempre a última versão
s = s.replace('"/fonts/', '"fonts/')
s = re.sub(r"(['\"])/npm/", r"\1https://cdn.jsdelivr.net/npm/", s)
assert 'DH_EXE=true' not in s and "'/npm/" not in s
open(p, 'w', encoding='utf-8').write(s)
c = os.path.join(jogo, 'fonts', 'fonts.css'); f = open(c, encoding='utf-8').read()
open(c, 'w', encoding='utf-8').write(f.replace('url(/fonts/', 'url('))
if so_jogo:
    pv = open('web/privacidade.html', encoding='utf-8').read().replace(' · <a href="jogar/">Jogar</a>', '')
    open(os.path.join(out, 'privacidade.html'), 'w', encoding='utf-8').write(pv)
else:
    shutil.copytree('web', out, dirs_exist_ok=True)          # página de downloads, privacidade, imagens, trailers
    v = json.load(open('version.json', encoding='utf-8'))
    mb = lambda k: str(round(v['shell'][k]['size'] / 1048576))
    g = json.load(open('release/godot.json', encoding='utf-8'))   # versão atual do jogo (Godot)
    gv = int(g['ver']); n = max(0, gv - 100); gver = '2.%d' % (n // 10) if n % 10 == 0 else '2.%d.%d' % (n // 10, n % 10)
    li = lambda l: ''.join(f'<li>{html.escape(n)}</li>' for n in g.get('notes', {}).get(l, []))
    ip = os.path.join(out, 'index.html'); t = open(ip, encoding='utf-8').read()
    # links fixos para o instalador atual (a "última Release" pode ser só um pacote de atualização)
    win_url = v['shell']['win']['parts'][0]; rel = win_url.rsplit('/', 1)[0]
    t = t.replace('https://github.com/gabriel01dev/duelo-holografico/releases/latest/download/Holobeasts.apk', v['shell']['android']['parts'][0])
    t = t.replace('https://github.com/gabriel01dev/duelo-holografico/releases/latest/download/Holobeasts.exe', win_url)
    t = t.replace('https://github.com/gabriel01dev/duelo-holografico/releases/latest/download/', rel + '/')
    assert 'releases/latest/download' not in t
    t = t.replace('{{GVER}}', gver).replace('{{APK_MB}}', mb('android')).replace('{{EXE_MB}}', mb('win')).replace('{{NOTES_PT}}', li('pt')).replace('{{NOTES_EN}}', li('en'))
    assert '{{' not in t
    open(ip, 'w', encoding='utf-8').write(t)
open(os.path.join(out, '.nojekyll'), 'w').close()
print('web montada em', out, sum(len(x[2]) for x in os.walk(out)), 'arquivos')
