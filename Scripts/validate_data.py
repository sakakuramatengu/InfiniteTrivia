import re, argparse, hashlib, json, pathlib, collections, struct, zlib
p=argparse.ArgumentParser(); p.add_argument('root',type=pathlib.Path); p.add_argument('--reference',type=pathlib.Path); a=p.parse_args(); root=a.root
records=[r for f in sorted((root/'TriviaData').glob('*.json')) for r in json.loads(f.read_text(encoding='utf-8'))]; ids=[r['id'] for r in records]; scenes=json.loads((root/'TriviaScenes.json').read_text(encoding='utf-8')); assets={f.stem:f for f in (root/'MangaAssets').glob('*.png')}; used={x['name'] for s in scenes.values() for x in s['assets']}; counts=collections.Counter(r['genre'] for r in records)
assert len(records)==len(set(ids))==700; assert len(counts)==7 and set(counts.values())=={100}; assert set(scenes)==set(ids); assert len(assets)==481; assert used<=assets.keys(); assert all(s['assets'] or s.get('diagrams') for s in scenes.values()); assert not any(r.get('imageName') for r in records); assert not list(root.rglob('*.jpg'))
for f in assets.values():
 b=f.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n',f; pos=8
 while pos<len(b):
  n=struct.unpack_from('>I',b,pos)[0]; end=pos+8+n; assert end+4<=len(b),f; assert zlib.crc32(b[pos+4:end])==struct.unpack_from('>I',b,end)[0],f; pos=end+4
  if b[end-n-4:end-n]==b'IEND': break
 assert pos==len(b),f
kinds={'orbit','rotation','axis','rays','shadow','magnetic','wave','spectrum','compare','gravity','heat','water'}
renderer=pathlib.Path(__file__).resolve().parents[1]/'Sources/MathDiagramRenderer.swift'
kinds |= set(re.findall(r'"([a-z_]+)"', '\n'.join(l for l in renderer.read_text(encoding='utf-8').splitlines() if 'case ' in l)))
assert len(kinds)==43
for scene in scenes.values():
 for d in scene.get('diagrams',[]): assert d['kind'] in kinds and d['w']>0 and d['h']>0
if a.reference:
 for f in [*root.joinpath('TriviaData').glob('*.json'),*assets.values(),root/'TriviaScenes.json',root/'TitleBackground.png']:
  assert f.read_bytes()==(a.reference/f.relative_to(root)).read_bytes(),f
print(json.dumps({'records':len(records),'genres':counts,'scenes':len(scenes),'assets':len(assets),'unused':sorted(assets.keys()-used)},ensure_ascii=False,indent=2))
