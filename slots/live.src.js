// The same database connection as ../live.src.js, plus the server's clock, which live races start by, and Ranked.
// Build: npx esbuild live.src.js --bundle --minify --format=esm --outfile=live.js
export * from '../live.src.js';
import {getDatabase, ref, onValue, get, update, query, orderByChild, equalTo, startAt, endAt, limitToFirst, limitToLast} from 'firebase/database';
export const offset = seen => onValue(ref(getDatabase(), '.info/serverTimeOffset'), v => seen(v.val() || 0));
export const read = path => get(ref(getDatabase(), path)).then(v => v.val());
/// Ranked games waiting for someone in a tier, by id.
export const pool = tier => get(query(ref(getDatabase(), 'ranked'), orderByChild('q'), equalTo(tier), limitToFirst(30))).then(v => v.val() || {});
/// The best 50 players between two scores, as [id, player], lowest first.
export const top = (low, high) => get(query(ref(getDatabase(), 'players'), orderByChild('p'), startAt(low), endAt(high), limitToLast(50))).then(all => { const list = []; all.forEach(v => { list.push([v.key, v.val()]); }); return list; });
/// Several changes at once: all of them happen, or none.
export const write = changes => update(ref(getDatabase()), changes);
