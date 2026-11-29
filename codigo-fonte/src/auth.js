import {createClient} from '@supabase/supabase-js';
const auth=createClient('https://cijjkkjyhalfbijfrvds.supabase.co',"sb_publishable_X2Tr5vsRACxCy57ZW893Ww_skq38dBj",{auth:{flowType:'pkce'}});
window.ChaosAuth={
 async fetch(url,options={}){
  const {data,error}=await auth.auth.getSession();
  if(error||!data.session)return Response.json({error:'Sessão encerrada.'},{status:401});
  const headers=new Headers(options.headers);headers.set('Authorization','Bearer '+data.session.access_token);
  return fetch(url,{...options,headers});
 },
 async logout(){const {error}=await auth.auth.signOut();if(error){document.querySelector('#cloud-status').textContent='Não foi possível sair. Tente novamente.';return false;}location.assign('/game/index.html');return true;}
};
document.querySelector('#login').addEventListener('click',async event=>{
 event.preventDefault();
 const {error}=await auth.auth.signInWithOAuth({provider:'github',options:{redirectTo:'https://project-chaos-thiagohv.vercel.app/game/index.html'}});
 if(error)document.querySelector('#cloud-status').textContent='Não foi possível entrar: '+error.message;
});
