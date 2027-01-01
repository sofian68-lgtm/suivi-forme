addEventListener('load',()=>setTimeout(async()=>{const w=t=>new Promise(r=>NAT(r,t)),$1=q=>document.querySelector(q),dit=t=>fetch('/dit',{method:'POST',body:t}),photo=n=>fetch('/photo?'+n);
try{await dit('début '+navigator.userAgent);$1('dialog[open]')?.close();await photo('chauffe');
const t=()=>PREM?Math.round(PREM.currentTime||0):-1;
const film=async(n,q)=>{await photo(n+'-avant');PREM=null;LENT=140;$1(q).click();let i=0;for(let k=0;k<200&&!PREM;k++)await w(50);
 while(document.querySelector('.vol')&&i<16){const a=t();await photo(n+'-'+String(i).padStart(2,'0'));await dit(n+' photo '+i+' entre '+a+' et '+t()+' ms');i++}
 for(let k=0;k<400&&(document.querySelector('.vol')||document.documentElement.dataset.vt);k++)await w(100);LENT=0;await photo(n+'-fin');await w(600)};
for(const k of['seances','records','coeur','passeport']){const q=`.tl[data-arg="${k}"]`;$1(q).scrollIntoView({block:'center'});await w(1500);await film(k+'-o',q);await film(k+'-f','.dock [data-arg=accueil]')}
}catch(e){await dit('PANNE '+e.stack)}await dit('erreurs '+JSON.stringify(ERR));await dit('FINI')},3500))
