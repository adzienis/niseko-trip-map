// Walking/driving distances along OSM roads (OSRM, routing.openstreetmap.de). Writes `const routes=...` into index.html.
import fs from 'node:fs';
const f = new URL('../index.html', import.meta.url);
let s = fs.readFileSync(f, 'utf8');
const stays = [...s.matchAll(/\{n:"([^"]*)",ll:\[([\d.]+),([\d.]+)\]/g)].map(m => ({ n: m[1], ll: [+m[2], +m[3]] }));
const bars = eval(s.match(/const bars=(\[.*?\]\]);/s)[1]).filter(b => b[4]);
const lifts = eval(s.match(/const lifts=(\[.*?\]\]);/s)[1]);
const dest = [...bars.map(b => [b[0], b[1]]), ...lifts.map(l => [l[0], l[1]])];
const pts = [...stays.map(x => x.ll), ...dest.map(d => d[1])].map(([a, o]) => `${o},${a}`).join(';');
const src = stays.map((_, i) => i).join(';'), dst = dest.map((_, i) => i + stays.length).join(';');
const table = async p => { const r = await fetch(`https://routing.openstreetmap.de/routed-${p}/table/v1/${p === 'foot' ? 'foot' : 'driving'}/${pts}?sources=${src}&destinations=${dst}&annotations=distance,duration`); const j = await r.json(); if (j.code !== 'Ok') throw new Error(JSON.stringify(j)); return j; };
const [foot, car] = [await table('foot'), await table('car')];
const best = (t, i, from, to) => { let b = null; for (let k = from; k < to; k++) { const d = t.distances[i][k]; if (d != null && (!b || d < b.d)) b = { d: Math.round(d), t: Math.round(t.durations[i][k] / 60), name: dest[k][0] }; } return b; };
const out = {};
stays.forEach((x, i) => {
  out[x.n] = { bar: best(foot, i, 0, bars.length), lift: best(foot, i, bars.length, dest.length),
    barCar: best(car, i, 0, bars.length), liftCar: best(car, i, bars.length, dest.length) };
});
const line = `const routes=${JSON.stringify(out)};`;
s = /const routes=.*;\n/.test(s) ? s.replace(/const routes=.*;\n/, line + '\n') : s.replace('const lifts=', line + '\nconst lifts=');
fs.writeFileSync(f, s);
for (const [n, r] of Object.entries(out)) console.log(n, '| bar', r.bar.d, 'm', r.bar.t, 'min', r.bar.name, '| lift', r.lift.d, 'm', r.lift.t, 'min', r.lift.name, '| car', r.barCar.t, 'min');
