const fs=require('fs'),{spawn,execFile}=require('child_process')
const html=fs.readFileSync(__dirname+'/viewer.html','utf8').replace('/*CURSORS*/null',fs.readFileSync(__dirname+'/cursor.json','utf8'))
const http=require('http').createServer((req,res)=>{
 res.writeHead(200,{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store'})
 res.end(html)
})
const wss=new (require('ws').WebSocketServer)({server:http,maxPayload:120,perMessageDeflate:false})
let capture
wss.on('connection',(s,req)=>{
 if(req.headers.origin){
 try{const origin=new URL(req.headers.origin).host
 if(![req.headers.host,req.headers['x-forwarded-host'],process.env.CODEX_PREVIEW_HOST].includes(origin))return s.close()
 }catch{return s.close()}
 }
 s.on('error',()=>s.terminate())
 // Serialize clicks and coalesce pointer motion. A hover must never displace a click.
 let running=false,hover=null,actions=[]
 function dispatch(){
  if(running||s.readyState!==1)return
  const args=actions.shift()||hover
  if(!args)return
  if(args===hover)hover=null
  running=true
  execFile('xdotool',args,{timeout:1200},()=>{running=false;dispatch()})
 }
 const arrows=['Left','Right','Up','Down']
 let mask=0,watch
 function scroll(n){
  clearTimeout(watch)
  if(n)watch=setTimeout(()=>scroll(0),850)
  const args=[]
  arrows.forEach((k,i)=>{if((mask^n)&(1<<i))args.push(n&(1<<i)?'keydown':'keyup',k)})
  mask=n
  if(args.length){actions.push(args);dispatch()}
 }
 s.on('message',msg=>{
  let v
  try{v=JSON.parse(msg)}catch{return}
  if(Number.isInteger(v)&&v>=0&&v<=15)return scroll(v)
  if(v==='a'||v==='z'||v==='m'||v==='Home'||v==='space'){
   if(actions.length<5)actions.push(['key',v])
  }else{
   if(!Array.isArray(v)||v.length!==3||!v.every(Number.isInteger))return
   const [x,y,key]=v
   if(x<0||x>=1024||y<0||y>=768||key<0||key>4)return
   const move=['mousemove',String(x),String(y)]
   if(key===0)hover=move
   else if(actions.length<5){
    hover=null
    actions.push(key===4?[...move,"key","f"]:[...move,'mousedown',String(key),'sleep','0.025','mouseup',String(key)])
   }
  }
  dispatch()
 })
 s.on('close',()=>{clearTimeout(watch);if(mask)execFile('xdotool',['keyup',...arrows]);if(!wss.clients.size&&capture){capture.kill();capture=null}})
 if(capture)return
 // Independent JPEG frames keep pans bounded even when every tile changes.
 const ff=spawn('ffmpeg',['-loglevel','error','-probesize','32','-analyzeduration','0','-f','x11grab','-video_size','1024x768','-draw_mouse','0','-framerate','30','-i',process.env.DISPLAY,'-filter_threads','1','-vf','format=yuvj444p,mpdecimate=max=20:hi=64:lo=32:frac=0.001','-fps_mode','passthrough','-threads','1','-q:v','5','-c:v','mjpeg','-f','image2pipe','pipe:1'],{stdio:['ignore','pipe','inherit']})
 capture=ff
 let pending=Buffer.alloc(0)
 const end=Buffer.from([255,217])
 ff.stdout.on('data',chunk=>{
  pending=Buffer.concat([pending,chunk])
  for(let i;(i=pending.indexOf(end))>=0;){
   const jpg=pending.subarray(0,i+2)
   pending=pending.subarray(i+2)
   for(const c of wss.clients)if(c.readyState===1&&c.bufferedAmount<64000)c.send(jpg)
  }
  if(pending.length>4000000)pending=Buffer.alloc(0)
 })
 ff.on('exit',()=>{if(capture===ff){capture=null;for(const c of wss.clients)c.close()}})
})
http.listen(Number(process.env.PORT||3000),'0.0.0.0')
