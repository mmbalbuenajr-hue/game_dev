import gzip,base64,hashlib,re
w='/home/claude/webbuild/'
z=gzip.compress(open('/tmp/index.pck','rb').read(),9); h=hashlib.md5(z).hexdigest()[:10]
half=(len(z)//2)//3*3
for n,part in (('a',z[:half]),('b',z[half:])):
    t='(window.GAME_PACK = window.GAME_PACK || []).push("'+base64.b64encode(part).decode()+'");\n'
    open(w+f'game_{n}.js','w').write(t); print(n,round(len(t)/2**20,2),'MiB')
s=open(w+'index.html').read()
s=re.sub(r'<!--PACK-->.*?<!--/PACK-->',f'<!--PACK--><script src="game_a.js?v={h}"></script><script src="game_b.js?v={h}"></script><!--/PACK-->',s,flags=re.S)
open(w+'index.html','w').write(s); print(len(s),h)
