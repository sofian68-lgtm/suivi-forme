localStorage.setItem('suivi-forme:v1',JSON.stringify(DONNEES));
{const A=Element.prototype.animate,S=window.setTimeout;window.AA=[];window.GEL=0;window.ERR=[];addEventListener('error',e=>ERR.push(e.message));addEventListener('unhandledrejection',e=>ERR.push(''+e.reason));
Element.prototype.animate=function(...x){const a=A.apply(this,x);if(GEL){a.pause();AA.push(a)}return a};window.setTimeout=(f,ms,...x)=>GEL&&(ms===550||ms===510||ms===185)?(window.FIN=f,0):S(f,ms,...x)}

{const A=Element.prototype.animate,S=window.setTimeout;window.NAT=S.bind(window);window.LENT=0;window.PREM=null;
Element.prototype.animate=function(...x){const a=A.apply(this,x);if(LENT){a.playbackRate=1/LENT;if(!PREM&&x[1].duration>400)PREM=a}return a};
window.setTimeout=(f,ms,...x)=>S(f,LENT&&document.querySelector('.vol')?ms*LENT:ms,...x)}
