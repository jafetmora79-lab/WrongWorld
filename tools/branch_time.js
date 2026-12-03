// node tools/branch_time.js [evolve] - tick of the first branch per seed with the 5 non-evolve start laws
for (const f of ['rng','laws','worldgen','evolve','phenotype','sim','requests']) require('../src/'+f+'.js'); const WW=globalThis.WW;
const withEvo=process.argv[2]==='evolve', START=(process.argv[3]||'').split(',').filter(Boolean), res=[];
for (const seed of ['WRONG-1','EMBER-212','ALPHA-7','MOSS-3','DUNE-9','TIDE-4']) {
  const w=WW.createWorld(seed); for (const id of WW.LAWS.map(l=>l.id)){w.law[id]=START.includes(id)||(withEvo&&id==='evolve');w.lawS[id]=1;}
  let first=-1; for(let t=0;t<9000;t++){ WW.step(w); if(first<0&&w.species.some(s=>s.parent>=0)){first=t;break;} if(!WW.totalOrgs(w))break; } res.push(first); }
console.log((withEvo?'evolve ':'base   ')+res.join(' '), ' (ticks; TPS in laws/sim)');
