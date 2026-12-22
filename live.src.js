import {initializeApp} from 'firebase/app';
import {getDatabase, ref, onValue, set, update, runTransaction, serverTimestamp} from 'firebase/database';
const db = getDatabase(initializeApp({databaseURL: 'https://tic-tac-toe-eb0f9-default-rtdb.firebaseio.com'}));
const at = id => ref(db, 'games/' + id);
export const create = (id, game) => set(at(id), {...game, t: serverTimestamp()});
export const watch = (id, seen, failed) => onValue(at(id), v => seen(v.val()), failed);
export const patch = (id, change) => update(at(id), change);
export const change = (id, fn) => runTransaction(at(id), g => {
  if (!g) return g;
  const next = fn(g);
  return next && {...next, t: serverTimestamp()};
}).then(r => r.committed);
export const online = seen => onValue(ref(db, '.info/connected'), v => seen(v.val()));
