"""Copie le site dans l'app, avec ses polices, pour qu'elle marche sans réseau."""
import pathlib, re, shutil, urllib.request
ici = pathlib.Path(__file__).resolve().parent.parent
web = ici / 'App/web'
shutil.rmtree(web, ignore_errors=True)
web.mkdir(parents=True)
s = (ici.parent / 'index.html').read_text()
lien = re.search(r'<link rel="stylesheet" href="(https://fonts\.googleapis\.com/[^"]+)">', s)
def lire(u):
    q = urllib.request.Request(u, headers={'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1'})
    return urllib.request.urlopen(q, timeout=60).read()
css = lire(lien[1].replace('&amp;', '&')).decode()
blocs = re.findall(r'/\* ([\w-]+) \*/\s*(@font-face \{.*?\})', css, re.S)
n = 0; sortie = ''
for sous, b in blocs:
    if sous not in ('latin', 'latin-ext'): continue
    u = re.search(r'url\((https://fonts\.gstatic\.com/[^)]+)\)', b)[1]
    nom = f'police-{n}.woff2'; n += 1
    (web / nom).write_bytes(lire(u)); sortie += b.replace(u, nom) + '\n'
assert n >= 6, n
s = s.replace(lien[0], '<style>' + sortie + '</style>')
s = re.sub(r'<link rel="(?:manifest|apple-touch-icon|icon)"[^>]*>', '', s)
(web / 'index.html').write_text(s)
shutil.copy(ici.parent / 'lieux.json', web / 'lieux.json')
shutil.copytree(ici.parent / 'ocr', web / 'ocr', dirs_exist_ok=True)
print(n, 'polices', len(s), 'octets')
