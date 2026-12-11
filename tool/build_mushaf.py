"""Bangun assets/mushaf/pages_v1.json dari dataset zonetecde/mushaf-layout,
memperbaiki kepala surah yang hilang/salah letak, lalu memverifikasi."""
import json, os, sys
LAYOUT, OUT = sys.argv[1], sys.argv[2]
A=[7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6]
expected=[(s+1,a+1) for s in range(114) for a in range(A[s])]
raw=[]
for p in range(1,605):
    pg=json.load(open(f'{LAYOUT}/page-{p:03d}.json')); assert pg['page']==p
    lines=[]
    for l in sorted(pg['lines'],key=lambda x:x['line']):
        t=l['type']
        if t=='surah-header': lines.append(['h',None])
        elif t=='basmala': lines.append(['b'])
        elif t=='text': lines.append(['t',[[*map(int,w['location'].split(':')[:2]),w['qpcV1'].replace(' ','')] for w in l['words']]])
        else: raise SystemExit('tipe baris tidak dikenal: '+t)
    raw.append(lines)

def flat(): return [(pi,li) for pi,pg in enumerate(raw) for li in range(len(pg))]
def next_text(k,F):
    for pj,lj in F[k+1:]:
        if raw[pj][lj][0]=='t': return raw[pj][lj][1][0]
    return None
log=[]
# 1) kepala surah salah letak (tidak diikuti ayat 1) -> pindah ke akhir halaman
F=flat()
moves=[]
for k,(pi,li) in enumerate(F):
    if raw[pi][li][0]=='h':
        w=next_text(k,F)
        if w[1]!=1: moves.append((pi,li))
for pi,li in reversed(moves):
    h=raw[pi].pop(li); raw[pi].append(h); log.append(f'pindah kepala surah hal.{pi+1} baris {li+1} -> akhir halaman')
# 2) beri nomor kepala surah dari ayat sesudahnya
F=flat()
for k,(pi,li) in enumerate(F):
    if raw[pi][li][0]=='h': raw[pi][li][1]=next_text(k,F)[0]
# 3) sisipkan kepala surah yang hilang
have={l[1] for pg in raw for l in pg if l[0]=='h'}
for s in sorted(set(range(1,115))-have):
    for pi,pg in enumerate(raw):
        li=next((i for i,l in enumerate(pg) if l[0]=='t' and l[1][0][:2]==[s,1]),None)
        if li is None: continue
        if li>0 and pg[li-1][0]=='b':
            if li-1==0 and len(raw[pi-1])<15:
                raw[pi-1].append(['h',s]); log.append(f'sisip kepala surah {s} di akhir hal.{pi}')
            else:
                pg.insert(li-1,['h',s]); log.append(f'sisip kepala surah {s} hal.{pi+1}')
        else:
            pg[li:li]=[['h',s]]+([['b']] if s not in (1,9) else []); log.append(f'sisip kepala+basmalah surah {s} hal.{pi+1}')
        break
# ---- verifikasi ----
seen=[]
for pg in raw:
    for l in pg:
        if l[0]=='t':
            for w in l[1]:
                if not seen or seen[-1]!=(w[0],w[1]): seen.append((w[0],w[1]))
assert seen==expected, 'urutan/kelengkapan ayat tidak cocok'
heads=[l[1] for pg in raw for l in pg if l[0]=='h']
assert heads==list(range(1,115)), heads
assert sum(1 for pg in raw for l in pg if l[0]=='b')==112
bad=[(i+1,len(pg)) for i,pg in enumerate(raw) if i>1 and len(pg)!=15]
assert not bad, bad
F=flat()
for k,(pi,li) in enumerate(F):
    l=raw[pi][li]
    if l[0]=='h':
        nxt=raw[F[k+1][0]][F[k+1][1]]
        if l[1] in (1,9): assert nxt[0]=='t' and nxt[1][0][:2]==[l[1],1]
        else: assert nxt[0]=='b', (pi+1,l)
    if l[0]=='b':
        nxt=raw[F[k+1][0]][F[k+1][1]]; assert nxt[0]=='t' and nxt[1][0][1]==1
json.dump({'mushaf':'Mushaf Madinah cetakan 1405 H (glyph QCF V1)',
           'source':'Tata letak & kode glyph: github.com/zonetecde/mushaf-layout (diperbaiki); font: QCF V1 King Fahd Complex via quran.com',
           'pages':raw}, open(OUT,'w'), ensure_ascii=False, separators=(',',':'))
print('\n'.join(log)); print('OK: 604 halaman x 15 baris (hal.1-2:',len(raw[0]),len(raw[1]),'), 114 surah, 112 basmalah, 6236 ayat;', os.path.getsize(OUT)//1024,'KB')
