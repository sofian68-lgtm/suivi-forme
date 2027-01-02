/* Hors connexion : la page récente d'abord, la copie si le réseau manque ou traîne. Aucune donnée personnelle ici. */
const V='app-e3e5677506',P='polices-1',O='ocr-1',F=['./','manifest.webmanifest','icones/180.png','icones/192.png','icones/512.png'],L='lieux-1';
addEventListener('install',e=>e.waitUntil(caches.open(V).then(c=>c.addAll(F.map(u=>new Request(u,{cache:'reload'})))).then(()=>skipWaiting())));
addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x!==V&&x!==P&&x!==O&&x!==L).map(x=>caches.delete(x)))).then(()=>clients.claim())));
const copie=async(n,q,r)=>{if(r.ok){const c=await caches.open(n);await c.put(q,r.clone())}return r};
addEventListener('fetch',e=>{const q=e.request,u=new URL(q.url);if(q.method!=='GET')return;
  if(/^fonts\.(googleapis|gstatic)\.com$/.test(u.hostname)){e.respondWith(caches.match(q.url).then(r=>r||fetch(q.url,{mode:'cors',credentials:'omit'}).then(r=>copie(P,q.url,r))));return}
  if(u.origin!==location.origin)return;
  if(/\/ocr\//.test(u.pathname)){e.respondWith(caches.match(q.url).then(r=>r||fetch(q).then(r=>copie(O,q.url,r))));return}
  /* carte du monde : la récente, sinon celle déjà vue */
  if(/\/lieux\.json$/.test(u.pathname)){e.respondWith(fetch(q).then(r=>copie(L,q.url,r)).catch(()=>caches.match(q.url).then(r=>r||Response.error())));return}
  if(q.mode==='navigate'){const net=fetch(q).then(r=>copie(V,'./',r));e.waitUntil(net.catch(()=>{}));
    e.respondWith(caches.match('./').then(c=>c?Promise.race([net,new Promise((_,n)=>setTimeout(n,2500))]).then(r=>r.ok?r:c,()=>c):net));return}
  e.respondWith(caches.match(q).then(r=>r||fetch(q)))});
