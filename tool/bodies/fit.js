// Moves a MakeHuman body into the engine's rest pose and size.
const M=require('./mesh.js'),fs=require('fs');const{add,sub,mul,dot,cross,len,nrm,mix,ss,orth}=require('./vec.js');
const sk=JSON.parse(fs.readFileSync(M.D+'default.mhskel')),W=JSON.parse(fs.readFileSync(M.D+'default_weights.mhw')).weights;
const D=Math.PI/180;
module.exports=function fit(g){const fem=g==='female',h=M.human(g),V=h.v,J=n=>{const l=sk.joints[n];return[0,1,2].map(k=>l.reduce((s,i)=>s+V[i][k],0)/l.length)},H=b=>J(sk.bones[b].head),Tl=b=>J(sk.bones[b].tail);
 const lo=Math.min(...[...new Set(h.f.flat())].map(i=>V[i][1])),top=Math.max(...[...new Set(h.f.flat())].map(i=>V[i][1]));
 // torso: heights are matched at the joints, widths follow
 const sw=fem?.158:.19,hip=H('upperleg01.L'),sho=H('upperarm01.L'),nk=H('neck01.L'in sk.bones?'neck01.L':'neck01'),hd=H('head');
 const K=[[lo,-.0],[hip[1],.942],[sho[1],1.437],[nk[1],fem?1.512:1.515],[hd[1],fem?1.606:1.612],[top,fem?1.768:1.785]];
 const Y=y=>{for(let i=1;i<K.length;i++)if(y<=K[i][1-1]||i===K.length-1){const[a,A]=K[i-1],[b,B]=K[i];return A+(B-A)*(y-a)/(b-a)}};
 const sx=y=>{const t=ss(hip[1],sho[1],y);const s=(fem?.094:.092)*(1-t)+t*(fem?.0935:.0915);return s+(.1-s)*ss(nk[1]-.3,nk[1]+.6,y)};
 const zoff=y=>-.012+.010*ss(nk[1]-.5,hd[1],y);
 const torso=p=>[p[0]*sx(p[1]),Y(p[1]),p[2]*sx(p[1])+zoff(p[1])];
 const T={};const X=(name,oldH,oldT,oldN,newH,newT,newN,rad)=>{const A=orth(sub(oldT,oldH),oldN),B=orth(sub(newT,newH),newN),la=len(sub(newT,newH))/len(sub(oldT,oldH));T[name]=p=>{const d=sub(p,oldH);return add(add(add(newH,B[0],dot(d,A[0])*la),B[1],dot(d,A[1])*rad),B[2],dot(d,A[2])*rad)}};
 const map={};
 for(const[S,s]of[['L',1],['R',-1]]){const a0=[s*Math.sin(40*D),-Math.cos(40*D),0],pn=[-s*Math.cos(40*D),-Math.sin(40*D),0],S0=[s*sw,1.437,0],E0=add(S0,a0,.29),W0=add(E0,a0,.26),t0=nrm([s*.10,-.995,0]),H0=[s*.095,.942,0],K0=add(H0,t0,.44),A0=add(K0,t0,.43),r=.1,b=n=>n+'.'+S;
  const s0=H(b('upperarm01')),e0=H(b('lowerarm01')),w0=H(b('wrist'));const hinge=cross(sub(e0,s0),sub(w0,e0)); // elbow axis
  const fwdU=cross(hinge,sub(e0,s0)),fwdF=cross(hinge,sub(w0,e0));
  X('ua'+S,s0,e0,fwdU,S0,E0,[0,0,1],r*(fem?.95:.96));
  // hand frame from the knuckles
  const k=[2,3,4,5].map(f=>H(b(`finger${f}-1`))),mid=mix(k[1],k[2],.5),hdir=sub(mid,w0),side=sub(k[0],k[3]);let palm=nrm(cross(hdir,side));const curl=sub(Tl(b('finger3-3')),k[1]);if(dot(palm,curl)<0)palm=mul(palm,-1);
  X('fa'+S,e0,w0,fwdF,E0,W0,[0,0,1],r*(fem?.94:.96));
  const la=(fem?.092:.102)/len(hdir);const A=orth(hdir,palm),B=orth(a0,pn);const Hh=p=>{const d=sub(p,w0);return add(add(add(W0,B[0],dot(d,A[0])*la),B[1],dot(d,A[1])*r),B[2],dot(d,A[2])*r)};T['ha'+S]=Hh;
  if(S==='L')console.log(g,'hand axial scale',la.toFixed(3),'side flips',dot(cross(A[0],A[1]),A[2]).toFixed(1),'index at z',Hh(k[0])[2].toFixed(3));
  for(let f=2;f<=5;f++){let head=Hh(k[f-2]);const fan=(3.5-f)*.035;const dir=nrm(add(a0,[0,0,1],Math.sign(Hh(k[0])[2])*fan));for(let j=1;j<=3;j++){const n=`finger${f}-${j}`,o=H(b(n)),t=Tl(b(n)),L=len(sub(t,o))*.1,nt=add(head,dir,L);X(n+S,o,t,palm,head,nt,pn,.098);map[b(n)]=n+S;head=nt}}
  const th=[H(b('upperleg01')),H(b('lowerleg01')),H(b('foot'))];const toe=H(b('toe1-1'));
  X('th'+S,th[0],th[1],[0,0,1],H0,K0,[0,0,1],r*(fem?.95:.96));X('sh'+S,th[1],th[2],[0,0,1],K0,A0,[0,0,1],r*(fem?.95:.96));
  const ft=[sub(toe,th[2])[0],0,sub(toe,th[2])[2]],fl=orth(ft,[0,1,0]),nl=orth([s*.05,0,1],[0,1,0]),fs_=A0[1]/(th[2][1]-lo);T['fo'+S]=p=>{const d=sub(p,th[2]);return add(add(add(A0,nl[0],dot(d,fl[0])*.098),nl[1],dot(d,fl[1])*fs_),nl[2],dot(d,fl[2])*.098)};
  for(const[n,t]of Object.entries({upperarm01:'ua',upperarm02:'ua',lowerarm01:'fa',lowerarm02:'fa',wrist:'ha',upperleg01:'th',upperleg02:'th',lowerleg01:'sh',lowerleg02:'sh',foot:'fo'}))map[b(n)]=t+S;
  for(const n in sk.bones)if(n.endsWith('.'+S)){if(/^(metacarpal|finger1)/.test(n))map[n]='ha'+S;if(/^toe/.test(n))map[n]='fo'+S}}
 T.torso=torso;const acc=V.map(()=>null);for(const n in W){const t=map[n]||'torso';for(const[i,w]of W[n]){const a=acc[i]??={};a[t]=(a[t]||0)+w}}
 const out=V.map((p,i)=>{const a=acc[i];if(!a)return torso(p);let q=[0,0,0],s=0;for(const t in a){q=add(q,T[t](p),a[t]);s+=a[t]}return mul(q,1/s)});
 const m=M.compact(out,h.f);m.group=m.v.map(()=>null);for(const[o,n]of m.map)m.group[n]=acc[o]||{torso:1};
 // how much each point follows each joint, from MakeHuman's own weights
 const NK={neck01:.25,neck02:.5,neck03:.75},LK=[['arm',/^(upperarm|lowerarm|wrist|metacarpal|finger)/],['clav',/^(clavicle|shoulder01)/],['fore',/^(lowerarm|wrist|metacarpal|finger)/],['hand',/^(wrist|metacarpal|finger)/],['fing',/^finger[2-5]/],['leg',/^(upperleg|lowerleg|foot|toe)/],['shin',/^(lowerleg|foot|toe)/],['foot',/^(foot|toe)/]];const J0=V.map(()=>({s:0}));
 for(const n in W){const S=/\.[LR]$/.test(n)?n.slice(-1):'',trunk=/^(root|spine|pelvis|breast|clavicle|shoulder|upper|lower|wrist|meta|finger|foot|toe)/.test(n);for(const[i,w]of W[n]){const a=J0[i];a.s+=w;if(S)for(const[k,r]of LK)if(r.test(n))a[k+S]=(a[k+S]||0)+w;const q=NK[n]??(trunk?0:1);if(q)a.neck=(a.neck||0)+w*q}}
 m.share=m.v.map(()=>null);for(const[o,n]of m.map){const a={...J0[o]},t=a.s||1;delete a.s;for(const k in a)a[k]/=t;m.share[n]=a}
 const eye=S=>torso(H('eye.'+S));m.eyes=[eye('L'),eye('R')];m.fem=fem;
 // the eyeballs and lashes come from MakeHuman's own eye pieces
 {m.balls=['l','r'].map(k=>{const v=[...new Set(h.g['helper-'+k+'-eye'].flat())].map(i=>torso(V[i])),lo=[0,1,2].map(a=>Math.min(...v.map(p=>p[a]))),hi=[0,1,2].map(a=>Math.max(...v.map(p=>p[a])));return{c:mix(lo,hi,.5),r:(hi[0]-lo[0]+hi[1]-lo[1])/4,front:hi[2]}});m.lashes=['l','r'].flatMap(k=>[1,2].map(n=>({up:n===2,...M.compact(V.map(torso),h.g['helper-'+k+'-eyelashes-'+n])})));}
 // his head sits a little higher and further back, so the neck shows above his shoulders
 if(!fem){const UP=.020,BK=.012,up=p=>[p[0],p[1]+UP,p[2]-BK];m.v=m.v.map((p,i)=>{const k=Math.min(1,m.share[i].neck||0);return[p[0],p[1]+UP*k,p[2]-BK*k]});m.balls.forEach(b=>b.c=up(b.c));m.lashes.forEach(l=>l.v=l.v.map(up))}
 return m};
