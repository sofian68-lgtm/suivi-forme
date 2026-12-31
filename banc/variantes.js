addEventListener('load',()=>setTimeout(async()=>{const w=t=>new Promise(r=>setTimeout(r,t)),$1=q=>document.querySelector(q),dit=t=>fetch('/dit',{method:'POST',body:t});
try{await dit('début variantes');document.querySelector('dialog[open]')?.close();
const suivi=(agir,ms)=>new Promise(d=>{const t=performance.now(),F=[];let l=t;agir();const js=performance.now()-t;const g=()=>{const x=performance.now();F.push(Math.round(x-l));l=x;x-t<ms||document.documentElement.dataset.vt&&x-t<9000?requestAnimationFrame(g):d('script '+Math.round(js)+', images '+F.slice(0,14).join(' ')+' (total '+Math.round(x-t)+')')};requestAnimationFrame(g)});
const A0=document.body.append,css=(q,t)=>(y)=>{if(y.matches?.(q)){const s=document.createElement('style');s.textContent=t;y.shadowRoot.append(s)}};
const V={complet:()=>{},
'dessous sans animations':css('.zu0','.zR *,.zR *::before,.zR *::after{animation:none!important}'),
'dessous sans filtres ni ombres':css('.zu0','.zR *,.zR *::before,.zR *::after{filter:none!important;text-shadow:none!important;box-shadow:none!important;backdrop-filter:none!important;-webkit-backdrop-filter:none!important}'),
'dessous sans les deux':css('.zu0','.zR *,.zR *::before,.zR *::after{animation:none!important;filter:none!important;text-shadow:none!important;box-shadow:none!important;backdrop-filter:none!important;-webkit-backdrop-filter:none!important}'),
'dessous coupé à l écran':y=>{if(y.matches?.('.zu0')){const R=y.shadowRoot.querySelector('.zR'),d=document.createElement('div');d.style.cssText='position:absolute;inset:0;overflow:hidden;contain:strict';R.replaceWith(d);d.append(R);[...R.querySelectorAll('.zloin')].forEach(e=>e.style.background='none')}},
'dessous sans voile':y=>{if(y.matches?.('.zu0'))y.shadowRoot.querySelector('.vovo').style.display='none'},
'dessous sans masques ni svg':css('.zu0','.zR svg{display:none!important}.zR *{mask:none!important;-webkit-mask:none!important}'),
'sans dessous':y=>{if(y.matches?.('.zu0'))y.style.display='none'}};
const H=document.createElement('div');
for(let tour=0;tour<2;tour++){for(const k of['records','coeur']){for(const[n,c]of Object.entries(V)){const q=`.tl[data-arg="${k}"]`;$1(q).scrollIntoView({block:'center'});await w(1200);document.body.append=function(...x){for(const y of x)c(y);A0.apply(this,x)};await dit(k+' '+n+' : '+await suivi(()=>$1(q).click(),700));document.body.append=A0;await w(500);document.querySelector('.dock [data-arg=accueil]').click();await w(1500);while(document.documentElement.dataset.vt)await w(200)}}
for(const k of['reglages','accueil','sport','accueil']){await dit('barre '+k+' : '+await suivi(()=>$1(`.dock [data-arg=${k}]`).click(),900));await w(800)}}
}catch(e){await dit('PANNE '+e+' '+e.stack)}await dit('erreurs '+JSON.stringify(ERR));await dit('FINI')},3500))
