addEventListener('load',()=>setTimeout(async()=>{const w=t=>new Promise(r=>NAT(r,t)),$1=q=>document.querySelector(q),dit=t=>fetch('/dit',{method:'POST',body:t}),photo=n=>fetch('/photo?'+n);
try{await dit('début');$1('dialog[open]')?.close();const vols=()=>[...document.querySelectorAll('.vol')].map(x=>x.shadowRoot);
const regle=t=>{for(const s of vols())for(const a of s.getAnimations())if(!a.animationName)a.currentTime=Math.min(t,a.effect.getTiming().duration);for(const e of ['#zsc','#zsi','main'])for(const a of $1(e).getAnimations())if(!a.animationName)a.currentTime=Math.min(t,a.effect.getTiming().duration)};
const film=async(n,q,L)=>{PREM=null;LENT=3000;$1(q).click();for(let k=0;k<300&&!PREM;k++)await w(50);await w(1500);for(const t of L){regle(t);await w(1500);await photo(n+'-'+String(t).padStart(3,'0'));await dit(n+' '+t)}LENT=0};
const pose=q=>{scrollTo(0,0);scrollTo(0,$1(q).getBoundingClientRect().top-innerHeight*.5)};await photo('chauffe');
for(const k of['seances','passeport','sang']){const q=`.tl[data-arg=${k}]`;pose(q);await w(1500);await film(k+'-o',q,[20,60]);await film(k+'-f','.dock [data-arg=accueil]',[60,140,260,400]);LENT=0;$1('.dock [data-arg=accueil]').click();await w(1800);await photo(k+'-g')}
}catch(e){await dit('PANNE '+e.stack)}await dit('FINI')},3500))
