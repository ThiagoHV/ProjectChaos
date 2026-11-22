import { env } from 'cloudflare:workers';
import { getChatGPTUser } from '../../chatgpt-auth';
import { validPayload } from '../../../lib/save-validation';
export const dynamic = 'force-dynamic';
const reply = (body: unknown, status = 200) => Response.json(body, {status, headers: {'Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff','Vary':'Cookie'}});
type Row={payload:string,revision:number,updated_at:string,operation_id:string|null};
export async function GET() {
  const user = await getChatGPTUser();
  if (!user) return reply({error:'Entre na sua conta para jogar.'},401);
  const row = await env.DB!.prepare('SELECT payload, revision, updated_at, operation_id FROM player_saves WHERE user_id = ?').bind(user.userId).first<Row>();
  return reply({user:{id:user.userId,name:user.displayName},revision:row?.revision??0,updatedAt:row?.updated_at??null,operationId:row?.operation_id??null,payload:row?JSON.parse(row.payload):{}});
}
export async function PUT(request: Request) {
  const user = await getChatGPTUser();
  if (!user) return reply({error:'Sua sessão terminou. Entre novamente.',code:'SESSION_EXPIRED'},401);
  // This header is a consistency guard, never an authentication credential.
  if (request.headers.get('X-Chaos-Account') !== user.userId) return reply({error:'A conta mudou. Reabra o jogo na conta correta.',code:'ACCOUNT_CHANGED'},409);
  if (request.headers.get('Origin') !== new URL(request.url).origin || request.headers.get('Sec-Fetch-Site')==='cross-site' || request.headers.get('Content-Type')?.split(';')[0].trim().toLowerCase()!=='application/json') return reply({error:'Origem inválida.'},403);
  const reader = request.body?.getReader();
  if (!reader) return reply({error:'Dados ausentes.'},400);
  const chunks: Uint8Array[]=[]; let size=0;
  try {
    for (;;) { const {done,value}=await reader.read(); if(done)break; size+=value.length; if(size>1048576){await reader.cancel();return reply({error:'Save muito grande.'},413);} chunks.push(value); }
  } catch {return reply({error:'Envio interrompido.'},400);}
  const bytes = new Uint8Array(size); let offset=0; for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
  let data; try {data=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes));} catch{return reply({error:'JSON inválido.'},400);}
  if(!data || typeof data!=='object' || Object.keys(data).some(k=>!['revision','payload','operationId'].includes(k)) || !Number.isSafeInteger(data.revision) || data.revision<0 || data.revision>=Number.MAX_SAFE_INTEGER || typeof data.operationId!=='string' || !/^[a-zA-Z0-9-]{16,80}$/.test(data.operationId) || !validPayload(data.payload))return reply({error:'Save inválido.',code:'INVALID_SAVE'},400);
  const previous=await env.DB!.prepare('SELECT payload, revision, updated_at, operation_id FROM player_saves WHERE user_id = ?').bind(user.userId).first<Row>();
  const payload=JSON.stringify(data.payload);
  // A committed request can be retried after its acknowledgement is lost.
  if(previous && previous.operation_id===data.operationId && previous.revision===data.revision+1 && previous.payload===payload)return reply({revision:previous.revision,updatedAt:previous.updated_at});
  if(previous){
    const old=JSON.parse(previous.payload);
    if(Object.keys(old).some(k=>!(k in data.payload)))return reply({error:'O save está incompleto.',code:'INVALID_SAVE'},400);
  }
  const now=new Date().toISOString();
  const result=data.revision===0
    ? await env.DB!.prepare('INSERT INTO player_saves (user_id,payload,revision,updated_at,operation_id) VALUES (?,?,1,?,?) ON CONFLICT(user_id) DO NOTHING').bind(user.userId,payload,now,data.operationId).run()
    : await env.DB!.prepare('UPDATE player_saves SET previous_payload=payload,payload=?,revision=revision+1,updated_at=?,operation_id=? WHERE user_id=? AND revision=?').bind(payload,now,data.operationId,user.userId,data.revision).run();
  if(result.meta.changes!==1){
    const committed=await env.DB!.prepare('SELECT payload, revision, updated_at, operation_id FROM player_saves WHERE user_id = ?').bind(user.userId).first<Row>();
    if(committed && committed.operation_id===data.operationId && committed.revision===data.revision+1 && committed.payload===payload)return reply({revision:committed.revision,updatedAt:committed.updated_at});
    return reply({error:'Há progresso mais recente em outra aba ou computador.',code:'SAVE_CONFLICT'},409);
  }
  return reply({revision:data.revision+1,updatedAt:now});
}


