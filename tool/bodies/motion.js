// Plays every exercise at 60 frames a second and measures how far each bone turns between frames. A big turn shows as a snap.
const fs=require('fs');let s=fs.readFileSync(__dirname+'/../../assets/talim-3d/talim-3d.js','utf8');
const at=s.indexOf('const MUS=');
s=s.slice(0,at)+';globalThis.__x={solve,pose,bones,M};'+s.slice(at);
globalThis.window=globalThis;globalThis.document={createElement:()=>({getContext:()=>null,style:{}})};
(0,eval)(s);
const{solve,pose,bones,M}=__x;const ez=x=>x*x*(3-2*x);
const run=(id,fem,ph)=>{const m=M[id],p=ph%1;let u=0;if(!m.cont)u=p<.07?0:p<.45?ez((p-.07)/.38):p<.54?1:p<.93?1-ez((p-.54)/.39):0;if(m.y)u=p<.05?0:p<.30?ez((p-.05)/.25):p<.80?1:p<.97?1-ez((p-.80)/.17):0;const b=new Float32Array(444);b.k=1;b.el=new Float32Array(2);b.kn=new Float32Array(2);b.sw=new Float32Array(8);b.up=new Float32Array(8);bones(solve(pose(m,u,ph),fem,m),fem,.3,b);return b};
const out=[];for(const id in M)for(const fem of[false,true]){const n=Math.round((M[id].T||4)*60);let p=run(id,fem,0),worst=0,wb=0,wp=0,nan=0;for(let k=1;k<=n;k++){const q=run(id,fem,k/n);for(let b=0;b<37;b++){let t=0;for(let r=0;r<3;r++)for(let c=0;c<3;c++)t+=q[b*12+r*4+c]*p[b*12+r*4+c];const a=Math.acos(Math.max(-1,Math.min(1,(t-1)/2)))*57.3;if(a!==a)nan++;if(a>worst){worst=a;wb=b;wp=k/n}}for(let z=0;z<2;z++){const d=Math.hypot(...[0,1,2].map(j=>q.sw[z*4+j]*q.sw[z*4+3]-p.sw[z*4+j]*p.sw[z*4+3]))*57.3;if(d>worst){worst=d;wb='swing'+z;wp=k/n}const w=Math.abs(q.up[z*4+3]-p.up[z*4+3])*57.3;if(w>worst){worst=w;wb='twist'+z;wp=k/n}}p=q}out.push([worst,id,fem?'f':'m',wb,wp.toFixed(3),nan])}
out.sort((a,b)=>b[0]-a[0]);console.log(out.length,'runs; degrees per frame, worst first');out.slice(0,14).forEach(x=>console.log(x[0].toFixed(1),...x.slice(1)));
const bad=out.filter(x=>x[0]>20||x[5]);if(bad.length){console.error(bad.length+' runs snap');process.exit(1)}
