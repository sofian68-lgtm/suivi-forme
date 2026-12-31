import http.server,subprocess,sys,os,signal,threading,time
ID,OUT=sys.argv[1:3]; ici=os.path.dirname(os.path.abspath(__file__)); rac=os.path.dirname(ici)
lit=lambda f:open(os.path.join(ici,f),encoding='utf8').read()
h=open(rac+'/index.html',encoding='utf8').read(); i=h.index('<head>')+6; k=h.rindex('</body>')
PAGE=(h[:i]+'<script>'+lit('avant.js').replace('DONNEES',lit('donnees.json'))+'</script>'+h[i:k]+'<script>'+lit(sys.argv[4])+'</script>'+h[k:]).encode()
J=open(OUT+'/mesures.txt','a',encoding='utf8',buffering=1); V=None;LENT=0; fini=threading.Event()
class S(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a):pass
    def rep(s,b=b'ok',t='text/plain',c=200):
        s.send_response(c);s.send_header('Content-Type',t+'; charset=utf-8');s.send_header('Content-Length',str(len(b)));s.send_header('Cache-Control','no-store');s.end_headers();s.wfile.write(b)
    def do_POST(s):
        t=s.rfile.read(int(s.headers['Content-Length'])).decode();print(t,flush=True);J.write(t+'\n');s.rep()
        if t=='FINI':fini.set()
    def do_GET(s):
        global V
        p,_,a=s.path.partition('?')
        if p=='/':return s.rep(PAGE,'text/html')
        if p=='/photo':
            global LENT
            if not LENT:
                try:subprocess.run(['xcrun','simctl','io',ID,'screenshot','--type=jpeg',f'{OUT}/{a}.jpg'],timeout=45,stderr=subprocess.DEVNULL)
                except Exception:LENT=1;J.write('photo par simctl bloquée\n')
            if LENT:
                try:subprocess.run(['screencapture','-x','-t','jpg',f'{OUT}/{a}.jpg'],timeout=45)
                except Exception as e:J.write('photo écran '+str(e)+'\n')
            return s.rep()
        if p=='/rafale':
            def tire(n):
                for i in range(5):
                    time.sleep(3);d=time.time()
                    try:subprocess.run(['screencapture','-x','-t','jpg',f'{OUT}/{n}-{i}.jpg'],timeout=30)
                    except Exception as e:J.write('rafale '+str(e)[:60]+'\n')
                    J.write(f'{n}-{i} prise en {time.time()-d:.1f} s\n')
            threading.Thread(target=tire,args=(a,),daemon=True).start();return s.rep()
        if p=='/film':
            if a=='on':V=subprocess.Popen(['xcrun','simctl','io',ID,'recordVideo','--codec=h264','--force',OUT+'/film.mp4'],stderr=subprocess.DEVNULL);time.sleep(3)
            elif V:
                V.send_signal(signal.SIGINT)
                try:V.wait(20)
                except Exception:V.kill()
            return s.rep()
        s.rep(b'',c=404)
srv=http.server.ThreadingHTTPServer(('127.0.0.1',8799),S);threading.Thread(target=srv.serve_forever,daemon=True).start()
for i in range(4):
    d=time.time()
    try:subprocess.run(['screencapture','-x','-t','jpg',f'{OUT}/essai-{i}.jpg'],timeout=50)
    except Exception:pass
    J.write(f'essai photo {i} : {time.time()-d:.1f} s\n')
time.sleep(1);subprocess.run(['xcrun','simctl','openurl',ID,'http://127.0.0.1:8799/?'+sys.argv[4]],timeout=240)
print('fini' if fini.wait(int(sys.argv[3])) else 'PAS FINI',flush=True)
