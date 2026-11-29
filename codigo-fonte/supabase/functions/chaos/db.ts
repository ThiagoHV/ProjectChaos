import postgres from 'npm:postgres@3.4.7';
const sql = postgres(Deno.env.get('SUPABASE_DB_URL')!, {prepare:false,max:2,ssl:'require',idle_timeout:20});
export function translate(query:string) {
 query=query.replace(/json_extract\(body,'\$\.file\.size'\)/g,"((body::jsonb #>> '{file,size}')::bigint)").replace(/json_extract\(body,'\$\.file\.id'\)/g,"(body::jsonb #>> '{file,id}')").replace('SET count=count+1','SET count=limits.count+1');
 let index=0,quoted=false,out='';
 for(let i=0;i<query.length;i++) {const ch=query[i]; if(ch==="'"){out+=ch;if(quoted&&query[i+1]==="'"){out+=query[++i];continue;}quoted=!quoted;}else out+=ch==='?'&&!quoted?'$'+(++index):ch;}
 return out;
}
function normalize(row:Record<string,unknown>) {for(const key of ['id','created','expires','joined','seen','n','size'])if(typeof row[key]==='string'&&/^-?\d+$/.test(row[key] as string)){const n=Number(row[key]);if(Number.isSafeInteger(n))row[key]=n;}return row;}
export function adapter(tx:any) {
 const prepare=(query:string,params:unknown[]=[])=>({
  bind(...values:unknown[]){return prepare(query,values);},
  async all(){const rows=await tx.unsafe(translate(query),params);return {results:rows.map(normalize),meta:{changes:rows.count},success:true};},
  async first(){return (await this.all()).results[0]??null;},
  async run(){return this.all();}
 });
 return {prepare,async batch(statements:any[]){const out=[];for(const s of statements)out.push(await s.run());return out;}};
}
export async function transaction(fn:(db:any,tx:any)=>Promise<Response>){
 return sql.begin(async tx=>{
  await tx`set local search_path = chaos, pg_catalog`;
  // Serialize membership/quota transitions: D1's writer semantics must survive the PostgreSQL migration.
  await tx`select pg_advisory_xact_lock(3818003)`;
  await tx`set local statement_timeout = '10s'`;
  const response=await fn(adapter(tx),tx);
  return response;
 });
}
