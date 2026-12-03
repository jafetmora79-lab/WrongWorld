// node tools/sig_test.js - every world type's signature bounty must be solvable (held >= hold ticks) on most seeds within 14000 ticks, with the free start laws
for (const f of ['rng','laws','worldgen','evolve','phenotype','sim','requests']) require('../src/'+f+'.js'); const WW=globalThis.WW; let bad=0;
for (const req of WW.REQUESTS.filter(r=>r.world)) { let ok=0, tries=['WRONG-1','EMBER-212','ALPHA-7','MOSS-3','DUNE-9','TIDE-4'], times=[];
  for (const nm of tries) { const w=WW.createWorld(nm+'|'+req.world); for(const l of WW.LAWS)w.law[l.id]=false; let run=0, done=-1;
    for(let t=0;t<14000&&done<0;t++){ WW.step(w); if(t%50===49){ if(WW.matches(w,req).length){run+=50; if(run>=req.hold)done=t;} else run=0; } if(!WW.totalOrgs(w))break; }
    if(done>=0){ok++;times.push(done);} }
  console.log(req.world.padEnd(12),req.id.padEnd(13),ok+'/'+tries.length,'at',times.join(',')); if(ok<3)bad++; }
process.exit(bad?1:0);
