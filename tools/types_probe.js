// node tools/types_probe.js [laws,csv] - how each world type plays: first branch, species made, island-born species, forms reached, land share
for (const f of ['rng','laws','worldgen','evolve','phenotype','sim','requests']) require('../src/'+f+'.js'); const WW=globalThis.WW;
const LAWS=(process.argv[2]||'').split(',').filter(Boolean);
for (const type of Object.keys(WW.WORLD_TYPES)) { const rows=[];
  for (const nm of ['WRONG-1','EMBER-212','ALPHA-7']) { const w=WW.createWorld(nm+(type==='temperate'?'':'|'+type)); for(const l of WW.LAWS)w.law[l.id]=LAWS.includes(l.id);
    let land=0,rock=0; for(let i=0;i<WW.NN;i++){if(!w.isWater[i])land++; if(w.terrain[i]===WW.T.ROCK)rock++;} let first=-1; const forms=new Set();
    for(let t=0;t<10000;t++){WW.step(w); if(first<0&&w.species.some(s=>s.parent>=0))first=t; if(t%500===499)for(const s of w.species){if(s.extinct||s.count<6||!s.found.set)continue;const l=WW.speciesLook(s);forms.add(l.form+(l.variant?':'+l.variant:''));} if(!WW.totalOrgs(w)&&t>500)break;}
    rows.push({nm,land,rock,first,sp:w.species.length,iso:w.species.filter(s=>s.iso).length,isl:w.nIsl,alive:WW.totalOrgs(w),forms:[...forms].join(' ')}); }
  console.log(type); for(const r of rows)console.log('  ',JSON.stringify(r)); }
