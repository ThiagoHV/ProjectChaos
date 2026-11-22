import {readFileSync,readdirSync} from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import assert from 'node:assert/strict';
import ts from 'typescript';
const db=new DatabaseSync(':memory:');
for(const f of readdirSync('drizzle').filter(f=>f.endsWith('.sql')).sort()) db.exec(readFileSync('drizzle/'+f,'utf8'));
const validation=ts.transpile(readFileSync('lib/save-validation.ts','utf8').replace(/export /g,''),{target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ESNext});
const {validPayload}=new Function(validation+';return {validPayload};')();
let user=null;
const env={DB:{prepare(sql){
  return {bind(...args){
    return {
      async first(){return db.prepare(sql).get(...args);},
      async run(){return {meta:{changes:db.prepare(sql).run(...args).changes}};}
    };
  }};
}}};
let source=readFileSync('app/api/progress/route.ts','utf8').replace(/^import .*;$/gm,'').replace(/export /g,'');
source=ts.transpile(source,{target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ESNext});
const {GET,PUT}=new Function('env','getChatGPTUser','validPayload',source+'\nreturn {GET,PUT};')(env,async()=>user,validPayload);
const request=(revision,payload,origin='https://chaos.test')=>new Request('https://chaos.test/api/progress',{method:'PUT',headers:{Origin:origin,'Content-Type':'application/json','X-Chaos-Account':user?.userId??''},body:JSON.stringify({revision,payload,operationId:crypto.randomUUID()})});
assert.equal((await GET()).status,401);
assert.equal((await PUT(request(0,{}))).status,401);
user={userId:'alice',displayName:'Alice'};
assert.equal((await GET()).status,200);
assert.equal((await PUT(request(0,{settings:{music:0.5}}))).status,200);
assert.equal((await PUT(request(0,{settings:{music:0.9}}))).status,409);
assert.equal((await PUT(request(1,{},'https://attacker.test'))).status,403);
assert.equal((await PUT(request(1,{campaigns:{slots:[]}}))).status,400);
assert.equal((await PUT(request(1,{userId:'bob'}))).status,400);
assert.equal((await PUT(request(1,{settings:{huge:'a'.repeat(1048576)}}))).status,413);
user={userId:'bob',displayName:'Bob'};
assert.deepEqual((await (await GET()).json()).payload,{});
assert.equal((await PUT(request(1,{settings:{music:1}}))).status,409);
assert.equal((await PUT(request(0,{settings:{music:1}}))).status,200);
user={userId:'alice',displayName:'Alice'};
assert.equal((await (await GET()).json()).payload.settings.music,0.5);
const outcomes=await Promise.all([PUT(request(1,{settings:{music:0.1}})),PUT(request(1,{settings:{music:0.2}}))]);
assert.deepEqual(outcomes.map(r=>r.status).sort(),[200,409]);
assert.equal((await (await GET()).json()).revision,2);
console.log('PASS: authentication, separate accounts, restore, revision conflicts, concurrent saves, origin, schema and size limits.');

const before=(await (await GET()).json());
const switched=request(2,{settings:{music:0.4}});user={userId:'bob',displayName:'Bob'};
assert.equal((await PUT(switched)).status,409);
assert.equal((await (await GET()).json()).payload.settings.music,1);
user={userId:'alice',displayName:'Alice'};
assert.deepEqual((await (await GET()).json()).payload,before.payload);
const retry=request(2,{settings:{music:0.6}}),clone=retry.clone();
assert.equal((await PUT(retry)).status,200);assert.equal((await PUT(clone)).status,200);
assert.equal((await (await GET()).json()).revision,3);
assert.equal(JSON.parse(db.prepare('SELECT previous_payload FROM player_saves WHERE user_id=?').get('alice').previous_payload).settings.music,before.payload.settings.music);
let count=0;
const hostile=[null,[],true,42,'x',{}, {settings:[]}, {campaigns:{slots:[{},null,{}],active:0}},JSON.parse('{"settings":{"__proto__":{"polluted":true}}}'),JSON.parse('{"settings":{"constructor":{"prototype":{"admin":true}}}}'),{settings:{text:'a'.repeat(8193)}}, {settings:{items:Array(2001).fill(0)}}];
let deep={};for(let i=0;i<20;i++)deep={nested:deep};hostile.push({settings:deep});
for(const payload of hostile){assert.equal((await PUT(request(3,payload))).status,400);count++;}
for(let i=0;i<100;i++){
 user={userId:'attacker-'+i,displayName:'attacker'};
 const attack=request(3,{settings:{music:i/100}});attack.headers.set('X-Chaos-Account','alice');
 assert.equal((await PUT(attack)).status,409);count++;
}
user={userId:'alice',displayName:'Alice'};
assert.equal((await (await GET()).json()).payload.settings.music,0.6);
for(const origin of ['', 'null','https://chaos.test.attacker.invalid','http://chaos.test','https://attacker.test']){assert.equal((await PUT(request(3,{settings:{}},origin))).status,403);count++;}
for(const raw of ['{"revision":','{"revision":3,"payload":{"settings":{"volume":1e999}},"operationId":"aaaaaaaaaaaaaaaa"}']){
 const malformed=new Request('https://chaos.test/api/progress',{method:'PUT',headers:{Origin:'https://chaos.test','Content-Type':'application/json','X-Chaos-Account':'alice'},body:raw});
 assert.equal((await PUT(malformed)).status,400);count++;
}
user={userId:"' OR 1=1 --",displayName:'SQL probe'};
assert.deepEqual((await (await GET()).json()).payload,{});
assert.equal((await PUT(request(0,{settings:{music:0.8}}))).status,200);
user={userId:'alice',displayName:'Alice'};assert.equal((await (await GET()).json()).payload.settings.music,0.6);
assert.match((await GET()).headers.get('Cache-Control'),/no-store/);assert.equal({}.polluted,undefined);
console.log('PASS: '+count+' adversarial cases plus account switching, replay, SQL isolation and previous-save backup.');
const identical=request(3,{settings:{music:0.7}}), identicalCopy=identical.clone();
assert.deepEqual((await Promise.all([PUT(identical),PUT(identicalCopy)])).map(r=>r.status),[200,200]);
assert.equal((await (await GET()).json()).revision,4);
console.log('PASS: duplicate requests racing return a single committed revision.');
