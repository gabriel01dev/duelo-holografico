#!/usr/bin/env python3
"""Monta o trailer a partir das gravações do Movie Maker (tools/trailer/rec.gd).

Uso: python3 tools/trailer/montar.py PASTA_GRAVACOES FONTE_TTF MUSICA SAIDA_PT SAIDA_EN [ICONE]
As gravações se chamam <take>-<lang>.avi (ex.: arena-pt.avi).
"""
import os, subprocess, sys

REC, FONT, MUSIC, OUT_PT, OUT_EN = sys.argv[1:6]
ICON = sys.argv[6] if len(sys.argv) > 6 else ''
GRAD = os.path.join(REC, 'grad.png')   # faixa escura em degradê atrás das legendas
W, H, FPS, XF = 1280, 720, 30, 0.35

# (take, início, duração, legenda pt, legenda en)
CLIPS = [
    ('arena', None, None, '', ''),
    ('creator', 0.9, 7.2, 'Robôs, caveiras, elfos: crie o seu', 'Robots, skulls, elves: make yours'),
    ('collection', 0.8, 5.6, '16 criaturas blindadas', '16 armored creatures'),
    ('story', 3.7, 5.3, 'Modo História', 'Story Mode'),
    ('boxes', 1.8, 5.0, 'Caixas, Passe e skins', 'Boxes, Pass and skins'),
    ('tower', 0.6, 3.2, 'Torre de Desafios', 'Challenge Tower'),
]
# trechos da partida (início, duração), escolhidos na gravação arena-<lang>.avi
DEF = {'pt': '12.0,4.0,27.5,3.5,36.5,3.0,49.5,3.0,64.5,5.0', 'en': '5.0,3.5,18.5,3.0,25.0,4.0,55.5,4.0,63.5,2.6'}
# legenda de cada trecho da partida
ACAP = {'pt': ['Guie a esfera numa arena gigante', 'Turbos, rampas e combos', '', 'Efeitos em cada jogada', 'Capture 3 portais'],
        'en': ['Steer your sphere in a giant arena', 'Turbos, ramps and combos', '', 'Effects on every throw', 'Capture 3 portals']}
ARENA = {l: [float(x) for x in os.environ.get('ARENA_' + l.upper(), DEF[l]).split(',')] for l in ('pt', 'en')}
END = {'pt': ('Versão 2.2 · Grátis para Android e Windows', 'holobeasts.pages.dev'), 'en': ('Version 2.2 · Free on Android and Windows', 'holobeasts.pages.dev')}


def esc(t):
    return t.replace('\\', '\\\\').replace(':', '\\:').replace("'", "’")


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        print(' '.join(cmd)[:600]); print(r.stderr[-2000:]); sys.exit(1)


def caption(text, dur):
    if not text:
        return ''
    a = f"if(lt(t,0.5),0,if(lt(t,0.85),(t-0.5)/0.35,if(lt(t,{dur - 0.5:.2f}),1,max(0,({dur - 0.15:.2f}-t)/0.35))))"
    return (f",drawtext=fontfile='{FONT}':text='{esc(text)}':fontsize=50:fontcolor=white:alpha='{a}':"
            f"x=64:y=h-108:shadowcolor=black@0.6:shadowx=0:shadowy=3,"
            f"drawbox=x=64:y=ih-46:w=84:h=5:color=0xffc233@1:t=fill:enable='gt(t,0.7)*lt(t,{dur - 0.3:.2f})'")


def clip(src, start, dur, text, out):
    base = f"scale={W}:{H},fps={FPS},setpts=PTS-STARTPTS"
    if text and os.path.exists(GRAD):
        fc = (f"[0:v]{base}[b];[1:v]format=rgba,fade=t=in:st=0.35:d=0.4:alpha=1,fade=t=out:st={dur - 0.5:.2f}:d=0.4:alpha=1[g];"
              f"[b][g]overlay=0:H-h:shortest=1{caption(text, dur)}[v]")
        args = ['-ss', str(start), '-t', str(dur), '-i', src, '-loop', '1', '-t', str(dur), '-i', GRAD, '-filter_complex', fc, '-map', '[v]']
    else:
        args = ['-ss', str(start), '-t', str(dur), '-i', src, '-vf', base + caption(text, dur)]
    run(['ffmpeg', '-v', 'error', '-y', *args, '-an', '-c:v', 'libx264', '-crf', '17', '-preset', 'medium', '-pix_fmt', 'yuv420p', out])


def endcard(bg_src, lang, out, dur=4.2):
    l1, l2 = END[lang]
    fin = "if(lt(t,0.3),0,min(1,(t-0.3)/0.5))"
    fin2 = "if(lt(t,0.8),0,min(1,(t-0.8)/0.5))"
    inputs = ['-ss', '17.0', '-t', str(dur), '-i', bg_src]
    fc = (f"[0:v]scale={W}:{H},fps={FPS},setpts=PTS-STARTPTS,gblur=sigma=22,eq=brightness=-0.38:saturation=0.7[bg];")
    if ICON:
        inputs += ['-loop', '1', '-t', str(dur), '-i', ICON]
        fc += f"[1:v]scale=128:128,format=rgba,fade=t=in:st=0.2:d=0.5:alpha=1[ic];[bg][ic]overlay=x=(W-w)/2:y=170[b2];"
    else:
        fc += "[bg]null[b2];"
    fc += (f"[b2]drawtext=fontfile='{FONT}':text='Holobeasts':fontsize=104:fontcolor=white:alpha='{fin}':x=(w-tw)/2:y=322:shadowcolor=black@0.5:shadowy=4,"
           f"drawtext=fontfile='{FONT}':text='{esc(l1)}':fontsize=40:fontcolor=0xffc233:alpha='{fin2}':x=(w-tw)/2:y=450,"
           f"drawtext=fontfile='{FONT}':text='{esc(l2)}':fontsize=30:fontcolor=white@0.85:alpha='{fin2}':x=(w-tw)/2:y=510[v]")
    run(['ffmpeg', '-v', 'error', '-y', *inputs, '-filter_complex', fc, '-map', '[v]', '-c:v', 'libx264', '-crf', '17',
         '-preset', 'medium', '-pix_fmt', 'yuv420p', out])


def dur_of(p):
    return float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', p]))


def build(lang, out):
    tmp = os.path.join(REC, 'cut-' + lang)
    os.makedirs(tmp, exist_ok=True)
    parts = []
    for take, st, d, tpt, ten in CLIPS:
        src = os.path.join(REC, f'{take}-{lang}.avi')
        if take == 'arena':
            A = ARENA[lang]
            for i in range(0, len(A), 2):
                p = os.path.join(tmp, f'arena{i}.mp4')
                cap = ACAP[lang][i // 2] if i // 2 < len(ACAP[lang]) else ''
                clip(src, A[i], A[i + 1], cap, p)
                parts.append(p)
            continue
        p = os.path.join(tmp, take + '.mp4')
        clip(src, st, d, tpt if lang == 'pt' else ten, p)
        parts.append(p)
    p = os.path.join(tmp, 'end.mp4')
    endcard(os.path.join(REC, f'arena-{lang}.avi'), lang, p)
    parts.append(p)
    # transições suaves entre os trechos
    durs = [dur_of(p) for p in parts]
    ins = []
    for p in parts:
        ins += ['-i', p]
    fc, prev, off = [], '[0:v]', 0.0
    for i in range(1, len(parts)):
        off += durs[i - 1] - XF
        lab = f'[x{i}]'
        fc.append(f"{prev}[{i}:v]xfade=transition=fade:duration={XF}:offset={off:.3f}{lab}")
        prev = lab
    total = sum(durs) - XF * (len(parts) - 1)
    fc.append(f"{prev}fade=t=in:st=0:d=0.5[v]")
    fc.append(f"[{len(parts)}:a]atrim=0:{total:.2f},afade=t=in:st=0:d=0.4,afade=t=out:st={total - 2.2:.2f}:d=2.2,volume=0.9[a]")
    run(['ffmpeg', '-v', 'error', '-y', *ins, '-i', MUSIC, '-filter_complex', ';'.join(fc), '-map', '[v]', '-map', '[a]',
         '-c:v', 'libx264', '-crf', '21', '-preset', 'slow', '-pix_fmt', 'yuv420p', '-profile:v', 'high',
         '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', out])
    print(lang, out, round(total, 1), 's', os.path.getsize(out) // 1024, 'KB')


for lang, out in (('pt', OUT_PT), ('en', OUT_EN)):
    if os.path.exists(os.path.join(REC, f'arena-{lang}.avi')):
        build(lang, out)
