// Her gym shoes: a cushioned sole, a knit upper, a padded collar and laces. Made for the foot at x > 0, then mirrored. Metres, rest pose.
// Each piece has a code that the body shader uses for its colour: 0 upper, 40 sole, 80 laces, 120 inside.
const{add,sub,mul,dot,cross,nrm,mix,ss}=require('./vec.js');
const N=64,CX=.186,HEEL=-.066,LEN=.252;
const run=(l,t)=>{const x=Math.max(0,Math.min(1,t))*(l.length-1),i=Math.min(l.length-2,Math.floor(x)),u=x-i;return l[i]+(l[i+1]-l[i])*u*u*(3-2*u)};
const OUT=[.040,.039,.038,.043,.047,.045],IN=[.040,.037,.031,.036,.042,.040];
// i goes round the shoe from the heel: along the outside to the toe, back along the inside
const at=i=>{const a=i/N*2*Math.PI,t=(1-Math.cos(a))/2,s=Math.sin(a);return{a,t,s}};
const edge=(i,grow)=>{const{t,s}=at(i),w=(run(s>=0?OUT:IN,t)+grow)*Math.sqrt(Math.max(0,1-Math.abs(2*t-1)**3.2));return[CX+.004*t+Math.sign(s)*w,HEEL-grow+(LEN+2*grow)*t]};
const lift=t=>.011*ss(.68,1,t)**1.4+.006*ss(.14,0,t),deck=t=>.030-.012*ss(.15,.75,t)+lift(t)*.9;
const loft=(rings)=>{const v=[].concat(...rings),t=[];for(let j=0;j<rings.length-1;j++)for(let i=0;i<N;i++){const a=j*N+i,b=j*N+(i+1)%N;t.push(a,a+N,b,b,a+N,b+N)}return{v,t}};
function sole(){const R=[[0,-.012],[.10,-.004],[.22,0],[.45,.0035],[.62,.0020],[.70,.0030],[.90,.0015],[1,-.003]].map(([h,g])=>[...Array(N).keys()].map(i=>{const{t}=at(i),[x,z]=edge(i,g),lo=-.011+lift(t);return[x,lo+(deck(t)-lo)*h,z]}));
 const m=loft(R);
 // the underside goes straight across, so it follows the lift at the toe and heel
 for(let i=0;i<N/2;i++){const a=i,b=i+1,c=(N-i)%N,d=N-i-1;if(a!==c)m.t.push(a,b,c);if(b!==d)m.t.push(b,d,c)}
 return m}
const collar=(i,r)=>{const{a,s,t}=at(i);return[CX-.001+Math.sin(a)*(.0305+r),.079+.024*ss(.30,0,t)+.010*ss(.62,1,t),.003-Math.cos(a)*(.0450+r)]};
function upper(){const M=16,R=[];for(let j=0;j<=M;j++){const u=j/M;R.push([...Array(N).keys()].map(i=>{const{t}=at(i),[x,z]=edge(i,-.0035),c=collar(i,.0015),k=ss(.45,.95,t),h=u**1.7*(1-k)+u*k,v=Math.sin(u*Math.PI/2)**.95*(1-k)+(.35*u**.42+.65*u**1.05)*k;return[x+(c[0]-x)*h,deck(t)-.003+(c[1]-deck(t)+.003)*v,z+(c[2]-z)*h]}))}
 // padded edge, rolling into the shoe
 for(const[r,y]of[[.0022,.0030],[.0005,.0056],[-.0026,.0058],[-.0048,.0030],[-.0056,-.004]])R.push([...Array(N).keys()].map(i=>add(collar(i,r),[0,1,0],y)));return loft(R)}
const inside=()=>loft([-.004,-.014,-.026].map((y,j)=>[...Array(N).keys()].map(i=>add(collar(i,-.0056-.001*j),[0,1,0],y))));
// a round cord through points
function cord(P,r,flat=1){const n=8,v=[],t=[];P.forEach((p,j)=>{const T=nrm(sub(P[Math.min(P.length-1,j+1)],P[Math.max(0,j-1)])),B=nrm(cross(T,[0,1,.35])),U=cross(B,T),e=j===0||j===P.length-1?.35:1;for(let i=0;i<n;i++){const a=i/n*2*Math.PI;v.push(add(add(p,B,Math.cos(a)*r*e),U,Math.sin(a)*r*flat*e))}});
 for(let j=0;j<P.length-1;j++)for(let i=0;i<n;i++){const a=j*n+i,b=j*n+(i+1)%n;t.push(a,b,a+n,b,b+n,a+n)}return{v,t}}
module.exports=()=>{const up=upper(),top=(x,z)=>{let y=0;for(let i=0;i<up.t.length;i+=3){const[a,b,c]=[0,1,2].map(k=>up.v[up.t[i+k]]),d=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2]);if(Math.abs(d)<1e-12)continue;const p=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/d,q=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/d,r=1-p-q;if(p<-1e-6||q<-1e-6||r<-1e-6)continue;y=Math.max(y,p*a[1]+q*b[1]+r*c[1])}return y};
 const out=[[sole(),40],[up,0],[inside(),120]],X=CX+.002,on=(x,z,h=.0014)=>[x,top(x,z)+h,z];
 // laces cross over the tongue
 for(let k=0;k<5;k++){const z=.064+k*.0125,w=.0150+.0008*k;for(const s of[1,-1])out.push([cord([...Array(9).keys()].map(i=>{const u=i/8*2-1;return on(X+s*u*w,z+u*.0052,.0012+.0012*(1-u*u)+(s>0?.0006:0))}),.0021,.65),80])}
 const kn=on(X,.0600,.0040);for(const s of[1,-1]){out.push([cord([...Array(15).keys()].map(i=>{const a=i/14*2*Math.PI,l=(1-Math.cos(a))/2;const x=X+s*l*.021,z=.0600+Math.sin(a)*.0062+l*.007;return[x,Math.max(kn[1]-l*.004,top(x,z)+.0022),z]}),.0016,.8),80]);
  out.push([cord([...Array(8).keys()].map(i=>{const l=i/7,x=X+s*l*.015,z=.0605+l*.026;return[x,Math.max(kn[1]-l*.006,top(x,z)+.0024),z]}),.0016,.8),80])}
 out.push([cord([-1,-.4,.4,1].map(u=>[X+u*.0042,kn[1]+.0008,.0605]),.0032,.8),80]);
 // make every piece face outward
 for(const[m,code]of out){let vol=0;for(let i=0;i<m.t.length;i+=3){const[a,b,c]=[0,1,2].map(k=>sub(m.v[m.t[i+k]],[CX,.03,.05]));vol+=dot(a,cross(b,c))}if((vol<0)!==(code===120))for(let i=0;i<m.t.length;i+=3)[m.t[i],m.t[i+1]]=[m.t[i+1],m.t[i]]}
 return out};
