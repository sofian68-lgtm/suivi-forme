addEventListener('load',()=>setTimeout(async()=>{const w=t=>new Promise(r=>NAT(r,t)),$1=q=>document.querySelector(q),dit=t=>fetch('/dit',{method:'POST',body:t}),photo=n=>fetch('/photo?'+n);
try{await dit('début');$1('dialog[open]')?.close();
const V={a0:'',b_calque:'.p3d>b{will-change:transform!important}',c_z1:'.p3d>b{transform:translateZ(1px)!important}',d_z40:'.p3d>b{transform:translateZ(40px) scale(.913)!important}',e_plat:'.p3d>span{transform-style:flat!important}',f_isole:'.p3d>span{opacity:.999!important}',g_perso:'.p3d{transform-style:preserve-3d!important}',z0:''};
const vols=()=>[...document.querySelectorAll('.vol')].map(x=>x.shadowRoot);
const film=async(n,q)=>{PREM=null;LENT=3000;$1(q).click();for(let k=0;k<300&&!PREM;k++)await w(50);await w(1500);
 for(const s of vols())for(const a of s.getAnimations())if(!a.animationName)a.currentTime=Math.min(n==='o'?30:250,a.effect.getTiming().duration);
 for(const k in V){const S=vols().map(s=>{const e=document.createElement('style');e.textContent=V[k];s.append(e);return e});await w(2500);await photo(n+'-'+k);await dit(n+' '+k+' à '+Math.round(PREM.currentTime)+' ms, '+S.length+' calques');S.forEach(e=>e.remove())}
 LENT=0};
const q='.tl[data-arg=seances]',pose=()=>{scrollTo(0,0);scrollTo(0,$1(q).getBoundingClientRect().top-innerHeight*.5)};
pose();await w(2000);await photo('avant');await film('o',q);
if($1('html').dataset.tab==='seances')await film('f','.dock [data-arg=accueil]');else await dit('pas ouvert')
await w(300000>0?3000:0);await photo('fin')}catch(e){await dit('PANNE '+e.stack)}await dit('FINI')},3500))
