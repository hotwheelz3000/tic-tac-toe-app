// The same database connection as ../live.src.js, plus the server's clock, which live races start by.
// Build: npx esbuild live.src.js --bundle --minify --format=esm --outfile=live.js
export * from '../live.src.js';
import {getDatabase, ref, onValue} from 'firebase/database';
export const offset = seen => onValue(ref(getDatabase(), '.info/serverTimeOffset'), v => seen(v.val() || 0));
