addEventListener('load',()=>setTimeout(async()=>{const w=t=>new Promise(r=>setTimeout(r,t)),I=()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))),$1=q=>document.querySelector(q);
const dit=t=>fetch('/dit',{method:'POST',body:t}),photo=async n=>{await I();await fetch('/photo?'+n)};
try{await dit('début '+navigator.userAgent+' '+innerWidth+'x'+innerHeight+' @'+devicePixelRatio);
document.querySelector('dialog[open]')?.close();const T=['records','seances','progression','retro','semaine','muscles','courses','sang','coeur','nutrition','sommeil','passeport'];
let m=0,l0=performance.now();for(let i=0;i<60;i++)await new Promise(requestAnimationFrame);await dit('repos : '+Math.round(60000/(performance.now()-l0))+' images/s');
const carte=()=>{const v=document.documentElement.dataset.vt;return v==='ouvre'?$1('#zsc'):v?[...document.querySelectorAll('.vol')].map(x=>[...x.shadowRoot.children].find(y=>y.className==='ztot')).find(Boolean):0};
const film=(q,n)=>new Promise(d=>{const L=[],F=[],t=performance.now();let l=0,dep=0,vide=0;$1(q).click();const g=()=>{const x=performance.now(),c=carte(),a=c&&c.getAnimations()[0];if(a&&a.currentTime>0){if(!dep)dep=x-t;L.push(a.currentTime);if(l)F.push(x-l);l=x}else l=0;x-t<900?requestAnimationFrame(g):d(n+' : départ '+Math.round(dep)+' ms, '+F.length+' images, '+Math.round(1000*F.length/F.reduce((a,b)=>a+b,0.001))+'/s, pire '+Math.round(Math.max(0,...F))+' ms, reste '+document.querySelectorAll('.vol').length)};requestAnimationFrame(g)});
const vers=async k=>{const q=`.tl[data-arg="${k}"]`;$1(q).scrollIntoView({block:'center'});await w(500);return q};
await fetch('/film?on');for(let tour=1;tour<3;tour++)for(const k of T){if(!$1(`.tl[data-arg="${k}"]`)){await dit(k+' absent');continue}const q=await vers(k);await dit(tour+' ouvre '+await film(q,k));await w(200);await dit(tour+' ferme '+await film('.dock [data-arg=accueil]',k));await w(200)}
await fetch('/film?off');
const F=[0,60,110,170,240,330,440],pose=async(q,n)=>{await photo(n+'-avant');GEL=1;$1(q).click();await w(400);await I();for(const f of F){AA.forEach(a=>a.currentTime=Math.min(f,a.effect.getTiming().duration));await photo(n+'-'+String(f).padStart(3,'0'))}AA=[];FIN();GEL=0;await w(60);await photo(n+'-fin');await w(500)};
for(const k of T){if(!$1(`.tl[data-arg="${k}"]`))continue;const q=await vers(k);await w(900);await pose(q,k+'-o');await pose('.dock [data-arg=accueil]',k+'-f')}
scrollTo(0,0);await w(700);await pose('.hero-map>button','poids-o');await pose('.dock [data-arg=accueil]','poids-f');
}catch(e){await dit('PANNE '+e.stack)}await dit('erreurs '+JSON.stringify(ERR));await dit('FINI')},3500))
