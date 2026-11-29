'use strict';
(() => {
  let payload={}, revision=0, generation=0, dirty=false, blocked=false, key='', ready=false, account='', inFlight=null, running=null;
  const message=document.querySelector('#cloud-status'),start=document.querySelector('#start');
  const login=document.querySelector('#login'),logout=document.querySelector('#logout'),recovery=document.querySelector('#recovery');
  const say=text=>{message.textContent=text;};
  const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
  function backup(){try{localStorage.setItem(key,JSON.stringify({revision,payload,inFlight}));return true;}catch{return false;}}
  function stop(text){blocked=true;recovery.hidden=false;start.disabled=true;say(text);}
  function conflict(){stop('Conflito: outra partida salvou progresso. Baixe sua cópia antes de carregar a versão da nuvem.');}
  async function flush(){
    if(running)return running;
    if(!dirty||blocked||!ready)return;
    running=(async()=>{
      say('Salvando na nuvem…');
      if(!inFlight)inFlight={revision,operationId:crypto.randomUUID(),payload:JSON.parse(JSON.stringify(payload))};
      backup();
      try{
        const response=await window.ChaosAuth.fetch('/api/progress',{method:'PUT',headers:{'Content-Type':'application/json','X-Chaos-Account':account},body:JSON.stringify(inFlight),signal:AbortSignal.timeout(15000)});
        const result=await response.json();
        if(response.status===401||result.code==='ACCOUNT_CHANGED'){
          login.hidden=false;stop('A sessão terminou ou a conta mudou em outra aba. Esta partida não será enviada para outra pessoa. Entre na conta original para recuperar sua cópia.');return;
        }
        if(response.status===409){conflict();return;}
        if(response.status===400||response.status===413){stop('O servidor recusou este save. Baixe uma cópia e carregue a versão da nuvem.');return;}
        if(!response.ok)throw new Error('Falha ao salvar');
        revision=result.revision;dirty=!same(payload,inFlight.payload);inFlight=null;
        if(dirty)backup();else{try{localStorage.removeItem(key);}catch{}}
        say(dirty?'Há progresso aguardando envio.':'Salvo na nuvem · '+new Date(result.updatedAt).toLocaleTimeString('pt-BR'));
      }catch{say('Sem sincronização. Não feche esta página até aparecer “Salvo na nuvem”. Tentaremos novamente.');}
    })();
    try{await running;}finally{running=null;}
  }
  async function claimAccount(){
    if(!navigator.locks)return true;
    return new Promise(resolve=>{
      navigator.locks.request('chaos-player:'+account,{ifAvailable:true},lock=>{
        resolve(!!lock);
        if(lock)return new Promise(()=>{}); // Released automatically when the document closes.
      }).catch(()=>resolve(false));
    });
  }
  window.ChaosCloud={
    read(name){return JSON.stringify(payload[name]??null);},
    write(name,json){
      if(!ready||!['settings','campaigns'].includes(name))return false;
      try{payload[name]=JSON.parse(json);}catch{return false;}
      generation++;dirty=true;
      if(!backup())say('O navegador não guardou uma cópia de segurança. Aguarde a confirmação da nuvem.');
      void flush();return true;
    },
    async load(){
      start.disabled=true;
      try{
        const response=await window.ChaosAuth.fetch('/api/progress',{cache:'no-store',signal:AbortSignal.timeout(15000)});
        if(response.status===401){login.hidden=false;start.hidden=true;say('Entre com sua conta GitHub para jogar e continuar em qualquer computador.');return;}
        if(!response.ok)throw new Error('Não foi possível consultar sua conta.');
        const data=await response.json();payload=data.payload;revision=data.revision;account=data.user.id;key='chaos-pending:'+account;
        document.querySelector('#account-name').textContent=data.user.name;logout.hidden=false;
        if(!await claimAccount()){start.hidden=true;say('Esta conta já está jogando em outra aba. Feche aquela aba e recarregue aqui.');return;}
        let pending;try{pending=JSON.parse(localStorage.getItem(key)||'null');}catch{}
        if(pending){
          if(!pending.payload||typeof pending.payload!=='object'||Array.isArray(pending.payload)||!Number.isSafeInteger(pending.revision))throw new Error('A cópia local está inválida.');
          if(pending.revision===revision){payload=pending.payload;inFlight=pending.inFlight??null;dirty=true;}
          else if(pending.inFlight && pending.inFlight.operationId===data.operationId && same(pending.inFlight.payload,data.payload)){
            payload=pending.payload;dirty=!same(payload,data.payload);inFlight=null;
            if(dirty)backup();else localStorage.removeItem(key);
          }
          else if(same(pending.payload,payload)){localStorage.removeItem(key);}
          else{payload=pending.payload;conflict();start.hidden=true;return;}
        }
        ready=true;start.disabled=false;
        say('Conta conectada. Campanhas e configurações sincronizadas.');await flush();
      }catch(error){recovery.hidden=false;say(error.message+' Recarregue a página para tentar novamente.');}
    },flush
  };
  document.querySelector('#download-save').onclick=()=>{
    const blob=new Blob([JSON.stringify({revision,payload},null,2)],{type:'application/json'});
    const url=URL.createObjectURL(blob),a=document.createElement('a');a.href=url;a.download='chaos-progresso-reserva.json';a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
  };
  document.querySelector('#use-cloud').onclick=()=>{
    if(confirm('Descartar a cópia pendente deste navegador e carregar o progresso da nuvem? Baixe a cópia antes se quiser preservá-la.')){localStorage.removeItem(key);dirty=false;location.reload();}
  };
  logout.addEventListener('click',async event=>{
    event.preventDefault();
    // Drain saves queued while an earlier request was in flight.
    for(let i=0;i<3 && dirty && !blocked;i++)await flush();
    if(dirty){recovery.hidden=false;say('Ainda há progresso sem sincronizar. Aguarde ou baixe uma cópia antes de sair.');return;}
    ready=false;if(!await window.ChaosAuth.logout())ready=true;
  });
  window.addEventListener('online',()=>void flush());
  window.addEventListener('beforeunload',event=>{if(dirty){event.preventDefault();event.returnValue='';}});
  document.addEventListener('visibilitychange',()=>{if(document.hidden)void flush();});
  setInterval(()=>void flush(),5000);
  void window.ChaosCloud.load();
})();
