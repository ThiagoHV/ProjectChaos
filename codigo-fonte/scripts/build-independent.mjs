import {cp,mkdir,rm,readFile} from 'node:fs/promises';
import {build} from 'esbuild';
await rm('dist/client',{recursive:true,force:true});
await mkdir('dist/client',{recursive:true});
await cp('public','dist/client',{recursive:true});
await build({entryPoints:['src/auth.js'],bundle:true,minify:true,platform:'browser',format:'iife',target:'es2022',outfile:'dist/client/game/auth.js'});
const html=await readFile('dist/client/game/index.html','utf8');
if(html.includes('signin-with-chatgpt')||html.includes('signout-with-chatgpt'))throw new Error('Legacy authentication found in build');
console.log('Standalone game assets and GitHub authentication built.');
