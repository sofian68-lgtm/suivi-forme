localStorage.setItem('suivi-forme:v1',JSON.stringify(DONNEES));
{const A=Element.prototype.animate,S=window.setTimeout;window.AA=[];window.GEL=0;window.ERR=[];addEventListener('error',e=>ERR.push(e.message));addEventListener('unhandledrejection',e=>ERR.push(''+e.reason));
Element.prototype.animate=function(...x){const a=A.apply(this,x);if(GEL){a.pause();AA.push(a)}return a};window.setTimeout=(f,ms,...x)=>GEL&&(ms===550||ms===510||ms===185)?(window.FIN=f,0):S(f,ms,...x)}
