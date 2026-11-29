'use strict';const http=require('node:http');const net=require('node:net');const os=require('node:os');const fs=require('node:fs');const PORT=Number(process.env.PORT||8099);const services=(process.env.DIAGNOSTICS_SERVICES||'').split(',').map(s=>s.trim()).filter(Boolean).map(s=>{const [name,url]=s.split('|');return {name,url}});const check=async ({name,url})=>{const start=Date.now();try{const r=await fetch(url,{signal:AbortSignal.timeout(2500)});return {name,ok:r.ok,latencyMs:Date.now()-start}}catch{return {name,ok:false,latencyMs:Date.now()-start}}};function tcp(host,port){return new Promise(resolve=>{const s=net.connect({host,port:Number(port)});s.setTimeout(2000);s.once('connect',()=>{s.destroy();resolve(true)});s.once('error',()=>{s.destroy();resolve(false)});s.once('timeout',()=>{s.destroy();resolve(false)})})}function docker(path){return new Promise((resolve,reject)=>{const req=http.get({socketPath:'/var/run/docker.sock',path,timeout:2500},r=>{let body='';r.on('data',c=>body+=c);r.on('end',()=>{try{if(r.statusCode!==200)throw Error('docker status');resolve(JSON.parse(body))}catch(e){reject(e)}})});req.on('timeout',()=>req.destroy());req.on('error',reject)})}async function rabbit(){const host=process.env.RABBITMQ_HOST||'rabbitmq';const port=process.env.RABBITMQ_MANAGEMENT_INTERNAL_PORT||'15672';const user=process.env.RABBITMQ_USERNAME||'';const pass=process.env.RABBITMQ_PASSWORD||'';if(!user||!pass)return {ok:null,queues:[]};try{const base='http://'+host+':'+port;const headers={Authorization:'Basic '+Buffer.from(user+':'+pass).toString('base64')};const [overview,queues]=await Promise.all([fetch(base+'/api/overview',{headers,signal:AbortSignal.timeout(2500)}),fetch(base+'/api/queues',{headers,signal:AbortSignal.timeout(2500)})]);if(!overview.ok||!queues.ok)return {ok:false,queues:[]};const q=await queues.json();return {ok:true,queues:q.map(queueStatus)}}catch{return {ok:false,queues:[]}}}
function queueStatus(x){
  const messages=Number(x.messages??0),consumers=Number(x.consumers??0);
  const ready=Number(x.messages_ready??messages),unacked=Number(x.messages_unacknowledged??0);
  const configured=Number(process.env.DIAGNOSTICS_QUEUE_WARNING_THRESHOLD??100);
  const threshold=Number.isFinite(configured)&&configured>0?configured:100;
  const level=ready>0&&consumers===0?'critical':ready>=threshold?'warning':consumers===0?'inactive':'healthy';
  return {name:x.vhost+'/'+x.name,messages,ready,unacked,consumers,level};
}
async function nodeStatus(){
  try{
    const response=await fetch(process.env.DIAGNOSTICS_NODES_URL||'http://node-manager-service:8097/api/nodes',{signal:AbortSignal.timeout(2500)});
    if(!response.ok)return {ok:false,connected:false,nodes:[]};
    const data=await response.json();
    if(!Array.isArray(data.nodes))return {ok:false,connected:false,nodes:[]};
    const connected=data.rabbitmqConnected===true;
    return {ok:connected,connected,nodes:data.nodes.map(n=>({
      nodeId:n.nodeId??null,hostname:n.hostname??null,
      status:connected?(n.status==='ONLINE'?'ONLINE':n.status==='OFFLINE'?'OFFLINE':'UNKNOWN'):'UNKNOWN',
      lastHeartbeatAt:n.lastHeartbeatAt??null,applicationVersion:n.applicationVersion??null
    }))};
  }catch{return {ok:false,connected:false,nodes:[]}}
}
function buildAlerts({services=[],rabbitmq={},postgres={},nodes={}}){
  const alerts=[];
  const add=(id,severity,title,description)=>alerts.push({id,severity,title,description});
  for(const s of services)if(s.ok===false)add('service:'+s.name,'critical','Mikroserwis niedostępny: '+s.name,'Health-check nie powiódł się.');
  if(rabbitmq.ok===false)add('rabbitmq','critical','RabbitMQ niedostępny','Nie udało się odczytać RabbitMQ Management API.');
  if(postgres.ok===false)add('postgres','critical','PostgreSQL niedostępny','Nie udało się zestawić połączenia TCP.');
  if(nodes.ok===false)add('node-manager-registry','warning','Rejestr Alice Node niedostępny','Status hostów jest nieznany.');
  else for(const n of nodes.nodes||[])if(n.status==='OFFLINE')add('node:'+n.nodeId,'warning','Alice Node offline: '+(n.hostname||n.nodeId),'Ostatni heartbeat: '+(n.lastHeartbeatAt||'brak danych')+'. Host może być wyłączony planowo.');
  for(const q of rabbitmq.queues||[])if(q.level==='critical'||q.level==='warning')add('queue:'+q.name,q.level,'Problem kolejki: '+q.name,'Gotowe: '+q.ready+'; konsumenci: '+q.consumers+'.');
  return alerts;
}
async function snapshot(){const [results,rabbitStatus,pg,dockerData,nodes]=await Promise.all([Promise.all(services.map(check)),rabbit(),tcp(process.env.POSTGRES_HOST||'postgres',5432),docker('/containers/json?all=1').catch(()=>null),nodeStatus()]);const postgres={ok:pg,detail:'TCP connectivity only'};const alerts=buildAlerts({services:results,rabbitmq:rabbitStatus,postgres,nodes});return {nodes,alerts,timestamp:new Date().toISOString(),services:results,rabbitmq:rabbitStatus,postgres,docker:{ok:dockerData!==null,containers:(dockerData||[]).map(x=>({name:(x.Names?.[0]||'').replace(/^\//,''),state:x.State,restarts:null}))},host:{'CPU (liczba rdzeni)':os.cpus().length,'RAM kontenera / widoczny system (MB)':Math.round(os.totalmem()/1048576),'Wolny RAM widoczny (MB)':Math.round(os.freemem()/1048576),'Uwaga':'Wskaźniki hosta nie są jeszcze pełnymi metrykami Proxmox'}}}const server=http.createServer(async(req,res)=>{if(req.url!=='/api/diagnostics/status'&&req.url!=='/health'){res.writeHead(404);return res.end()}if(req.method!=='GET'){res.writeHead(405);return res.end()}if(req.url==='/health'){res.writeHead(200);return res.end('OK')}try{const data=await snapshot();res.writeHead(200,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'});res.end(JSON.stringify(data))}catch{res.writeHead(503);res.end()}});if(require.main===module)server.listen(PORT,'0.0.0.0');module.exports={check,tcp,rabbit,queueStatus,nodeStatus,buildAlerts,snapshot,server};