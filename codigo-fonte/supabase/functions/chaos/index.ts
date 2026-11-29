import {createClient} from 'npm:@supabase/supabase-js@2.57.4';
import {GET,PUT} from './progress.ts';
import {transaction} from './db.ts';
const origin='https://project-chaos-thiagohv.vercel.app';
const admin=createClient(Deno.env.get('SUPABASE_URL')!,Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,{auth:{persistSession:false,autoRefreshToken:false}});
const headers={'Access-Control-Allow-Origin':origin,'Access-Control-Allow-Headers':'authorization,content-type,x-chaos-account','Access-Control-Allow-Methods':'GET,PUT,OPTIONS','Cache-Control':'private, no-store','Vary':'Origin','X-Content-Type-Options':'nosniff'};
const reply=(body:unknown,status=200)=>Response.json(body,{status,headers});
Deno.serve(async request=>{
 if(request.headers.get('origin')&&request.headers.get('origin')!==origin)return reply({error:'Origem não permitida.'},403);
 if(request.method==='OPTIONS')return new Response(null,{status:204,headers});
 if(!['GET','PUT'].includes(request.method))return reply({error:'Método não permitido.'},405);
 if(new URL(request.url).pathname.split('/').pop()!=='progress')return reply({error:'Rota não encontrada.'},404);
 const token=request.headers.get('authorization')?.match(/^Bearer (.+)$/i)?.[1];
 if(!token)return reply({error:'Entre com GitHub para jogar.'},401);
 const {data,error}=await admin.auth.getUser(token);
 if(error||!data.user||!data.user.identities?.some(i=>i.provider==='github'))return reply({error:'Sessão inválida.'},401);
 const user={userId:data.user.id,displayName:data.user.user_metadata?.user_name||data.user.user_metadata?.name||'Jogador'};
 try{
  const h=new Headers(request.headers);h.set('origin',origin);h.delete('sec-fetch-site');
  const forwarded=new Request(origin+'/api/progress',{method:request.method,headers:h,body:request.method==='PUT'?request.body:undefined,duplex:'half'} as RequestInit);
  const response=await transaction(db=>request.method==='GET'?GET(db,user):PUT(forwarded,db,user));
  const combined=new Headers(response.headers);Object.entries(headers).forEach(([k,v])=>combined.set(k,v));
  return new Response(response.body,{status:response.status,headers:combined});
 }catch(e){console.error('chaos_request_failed',e instanceof Error?e.name:'unknown');return reply({error:'Não foi possível sincronizar agora.'},503);}
});
