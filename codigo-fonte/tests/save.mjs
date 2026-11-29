import {test} from 'node:test';import assert from 'node:assert/strict';import {DatabaseSync} from 'node:sqlite';
import {GET,PUT} from '../supabase/functions/chaos/progress.ts';
function database(){
 const sql=new DatabaseSync(':memory:');
 sql.exec('CREATE TABLE player_saves(user_id TEXT PRIMARY KEY,payload TEXT,revision INTEGER,updated_at TEXT,operation_id TEXT,previous_payload TEXT)');
 return {sql,prepare(query){
  return {bind(...params){
   const statement=sql.prepare(query);
   return {async first(){return statement.get(...params);},async run(){return {meta:{changes:Number(statement.run(...params).changes)}};}};
  }};
 }};
}
const user={userId:'user-a',displayName:'Test'};
function request(body,account='user-a'){return new Request('https://project-chaos-thiagohv.vercel.app/api/progress',{method:'PUT',headers:{Origin:'https://project-chaos-thiagohv.vercel.app','Content-Type':'application/json','X-Chaos-Account':account},body:JSON.stringify(body)});}
test('save lifecycle: new account, cross-device load, idempotent retry, stale revision and user isolation',async()=>{const db=database();try{
 assert.deepEqual((await (await GET(db,user)).json()).payload,{});
 const save={revision:0,operationId:crypto.randomUUID(),payload:{settings:{volume:0.5}}};
 const first=await PUT(request(save),db,user);assert.equal(first.status,200);assert.equal((await first.json()).revision,1);
 assert.equal((await PUT(request(save),db,user)).status,200);
 const loaded=await (await GET(db,user)).json();assert.deepEqual(loaded.payload,save.payload);assert.equal(loaded.revision,1);
 assert.equal((await PUT(request({...save,operationId:crypto.randomUUID(),payload:{settings:{volume:0.7}}}),db,user)).status,409);
 assert.deepEqual((await (await GET(db,{userId:'user-b',displayName:'Other'})).json()).payload,{});
 assert.equal((await PUT(request({...save,revision:1},'user-b'),db,user)).status,409);
 const next={...save,revision:1,operationId:crypto.randomUUID(),payload:{settings:{volume:0.9}}};assert.equal((await PUT(request(next),db,user)).status,200);
 assert.equal(db.sql.prepare('SELECT previous_payload FROM player_saves').get().previous_payload,JSON.stringify(save.payload));
}finally{db.sql.close()}});
test('rejects malformed or dangerous saves and preserves existing state',async()=>{const db=database();try{
 for(const payload of [{},[],{settings:[]},{settings:JSON.parse('{"__proto__":{"polluted":true}}')},{campaigns:{slots:[],active:0}},{settings:{text:'x'.repeat(8193)}}])assert.equal((await PUT(request({revision:0,operationId:crypto.randomUUID(),payload}),db,user)).status,400);
 assert.deepEqual((await (await GET(db,user)).json()).payload,{});
 assert.equal((await PUT(new Request('https://project-chaos-thiagohv.vercel.app/api/progress',{method:'PUT',headers:{Origin:'https://evil.example','X-Chaos-Account':'user-a','Content-Type':'application/json'},body:'{}'}),db,user)).status,403);
}finally{db.sql.close()}});
