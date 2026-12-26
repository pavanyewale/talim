// Turns how much each point follows each joint into the engine's bones. A joint turns in two halves: with a share of one half,
// a point follows the half bone, which has half the bend.
const{sub,dot,ss}=require('./vec.js');const D=Math.PI/180;
const half=x=>{x=Math.max(0,Math.min(1,x));return[Math.max(0,1-2*x),1-Math.abs(2*x-1),Math.max(0,2*x-1)]};
module.exports=(P,share,fem)=>{const sw=fem?.158:.19,g=fem?.88:1,a0=[Math.sin(40*D),-Math.cos(40*D),0];
 return P.map((p,i)=>{const s=share[i],W={};let trunk=1;const put=(b,w)=>{if(w>1e-4)W[b]=(W[b]||0)+w};
  for(const[S,e]of[['L',0],['R',16]]){const q=n=>s[n+S]||0,leg=q('leg');
   // the ribs below the armpit stay with the chest, or the chest would swell with the arms overhead
   const arm=q('arm')**(1+1.6*ss(.03,.15,1.437-p[1]));
   if(arm>.002){const t=dot(sub([Math.abs(p[0]),p[1],p[2]],[sw,1.437,0]),a0);const[,h,A]=half(arm);trunk-=h+A;put(5+e,h);
    const[u,m,f]=half(q('fore')/arm).map(x=>x*A);put(9+e,m);
    // the twist grows along the upper arm and the forearm
    const u1=ss(.05,.15,t),u2=ss(.15,.25,t);put(6+e,u*(1-u1));put(7+e,u*(u1-u2));put(8+e,u*u2);
    const hand=f*Math.min(1,q('hand')/Math.max(q('fore'),1e-6)),l=f-hand,w1=ss(.33,.43,t),w2=ss(.43,.54,t);put(10+e,l*(1-w1));put(11+e,l*(w1-w2));put(12+e,l*w2);
    const x=t-.55,k1=Math.min(1,q('fing')/Math.max(q('hand'),1e-6))*ss(-.007,.009,x-.102*g),k2=k1*ss(-.008,.008,x-.140*g);put(13+e,hand*(1-k1));put(14+e,hand*(k1-k2));put(15+e,hand*k2)}
   if(leg>.002){const[,h,A]=half(leg);trunk-=h+A;put(16+e,h);const[u,m,f]=half(q('shin')/leg).map(x=>x*A),foot=f*Math.min(1,q('foot')/Math.max(q('shin'),1e-6));put(17+e,u);put(18+e,m);put(19+e,f-foot);put(20+e,foot)}}
  trunk=Math.max(0,trunk);const n=s.neck||0;if(n>.002)half(n).forEach((w,k)=>put(2+k,w*trunk));else half(ss(1.05,1.33,p[1])).forEach((w,k)=>put(k,w*trunk));
  return W})};
