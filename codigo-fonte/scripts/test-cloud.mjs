import vm from 'node:vm';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const source=readFileSync('shell/cloud.js','utf8');
function setup(initial={},saved=null){
  const elements=new Map(), storage=new Map(saved?[['chaos-pending:test',JSON.stringify(saved)]]:[]);
  const el=id=>{if(!elements.has(id))elements.set(id,{hidden:true,addEventListener(){}});return elements.get(id);};
  let mode='ok',remote=structuredClone(initial),revision=0,lastOperation=null;
  const context={window:{addEventListener(){}},document:{querySelector:el,addEventListener(){}},localStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)},setInterval(){},setTimeout,AbortSignal,console,crypto,navigator:{},location:{reload(){}},
    async fetch(url,options){
      if(options?.method==='PUT'){
        if(mode==='offline')throw Error('offline');
        if(mode==='conflict')return {status:409,json:async()=>({code:'SAVE_CONFLICT'})};
        if(mode==='account')return {status:409,json:async()=>({code:'ACCOUNT_CHANGED'})};
        if(mode==='expired')return {status:401,json:async()=>({})};
        if(mode==='invalid')return {status:400,json:async()=>({})};
        assert.equal(options.headers['X-Chaos-Account'],'test');
        const sent=JSON.parse(options.body);
        if(lastOperation===sent.operationId)return {ok:true,status:200,json:async()=>({revision,updatedAt:new Date().toISOString()})};
        lastOperation=sent.operationId;
        remote=JSON.parse(options.body).payload;revision++;
        if(mode==='lost-ack')throw Error('Response lost after commit');
        return {ok:true,status:200,json:async()=>({revision,updatedAt:new Date().toISOString()})};
      }
      return {ok:true,status:200,json:async()=>({user:{id:'test',name:'Tester'},payload:structuredClone(remote),revision})};
    }};
  vm.runInNewContext(source,context);
  return {cloud:context.window.ChaosCloud,storage,el,setMode:v=>mode=v,remote:()=>remote,revision:()=>revision};
}
const tick=()=>new Promise(resolve=>setImmediate(resolve));
const t=setup();await tick();
t.setMode('offline');assert.equal(t.cloud.write('settings',JSON.stringify({music:0.2})),true);await tick();
assert.ok(t.storage.has('chaos-pending:test'));
assert.match(t.el('#cloud-status').textContent,/Sem sincronização/);
t.setMode('ok');await t.cloud.flush();
assert.equal(t.remote().settings.music,0.2);assert.equal(t.storage.size,0);
t.setMode('conflict');t.cloud.write('settings',JSON.stringify({music:0.8}));await tick();
assert.equal(t.el('#recovery').hidden,false);assert.equal(t.remote().settings.music,0.2);
assert.ok(t.storage.has('chaos-pending:test'));
const pending=setup({}, {revision:0,payload:{settings:{music:0.7}}});await tick();
assert.equal(pending.remote().settings.music,0.7);assert.equal(pending.storage.size,0);
const conflict=setup({settings:{music:1}}, {revision:5,payload:{settings:{music:0.3}}});await tick();
assert.equal(conflict.el('#start').hidden,true);assert.equal(conflict.remote().settings.music,1);
console.log('PASS: offline backup, retry, restore pending progress, conflict protection, cloud acknowledgement.');

for(const mode of ['account','expired','invalid']){
 const c=setup({settings:{music:0.1}});await tick();c.setMode(mode);c.cloud.write('settings','{"music":0.9}');await tick();
 assert.equal(c.remote().settings.music,0.1);assert.equal(c.el('#recovery').hidden,false);assert.ok(c.storage.size);c.setMode('ok');await c.cloud.flush();assert.equal(c.remote().settings.music,0.1);
}
const lost=setup();await tick();lost.setMode('lost-ack');lost.cloud.write('settings','{"music":0.4}');await tick();
assert.equal(lost.revision(),1);assert.ok(lost.storage.size);lost.setMode('ok');await lost.cloud.flush();assert.equal(lost.revision(),1);assert.equal(lost.storage.size,0);
const queued=setup();await tick();queued.cloud.write('settings','{"music":0.2}');queued.cloud.write('settings','{"music":0.9}');await tick();await queued.cloud.flush();assert.equal(queued.remote().settings.music,0.9);assert.equal(queued.storage.size,0);
console.log('PASS: switched account, expired session, invalid save, lost acknowledgement retry and queued changes.');

