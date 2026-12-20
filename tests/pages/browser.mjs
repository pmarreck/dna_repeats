import {spawn} from 'node:child_process'
import fs from 'node:fs'
import assert from 'node:assert/strict'
import path from 'node:path'
import {pathToFileURL} from 'node:url'
// Release smoke check. Pass a local HTML file or a deployed URL.
const target = process.argv[2]
const local = !target.startsWith('https://')
const destination = local ? pathToFileURL(path.resolve(target)).href : target
const folder = path.resolve('.pages-work')
fs.mkdirSync(folder, {recursive:true})
const profile = fs.mkdtempSync(path.join(folder,'browser-'))
console.log('Browser evidence', profile)
const errors = []
let loaded

const p=spawn('chromium',['--headless','--disable-gpu','--no-first-run','--disable-background-networking','--remote-debugging-pipe','--user-data-dir='+profile,'about:blank'],{stdio:['ignore','ignore','ignore','pipe','pipe']})
let id=0,buf=''
const callbacks=new Map()
p.stdio[4].setEncoding('utf8').on('data',data=>{
 buf+=data
 while(buf.includes('\0')){
 const j=buf.indexOf('\0'),msg=JSON.parse(buf.slice(0,j))
 buf=buf.slice(j+1)
 if (msg.method === 'Page.loadEventFired') loaded?.()
 if (msg.method === 'Runtime.exceptionThrown'
     || (msg.method === 'Runtime.consoleAPICalled' && msg.params.type === 'error')
     || (msg.method === 'Log.entryAdded' && msg.params.entry.level === 'error')) {
     errors.push(JSON.stringify(msg.params).slice(0, 600))
 }
 if(callbacks.has(msg.id)){callbacks.get(msg.id)(msg);callbacks.delete(msg.id)}
 }
})
const send=(method,params={},sessionId)=>new Promise((resolve,reject)=>{
 const current=++id
 callbacks.set(current,m=>m.error?reject(Error(m.error.message)):resolve(m.result))
 p.stdio[3].write(JSON.stringify({id:current,method,params,sessionId})+'\0')
})
try{
 const {targetId}=await send('Target.createTarget',{url:'about:blank'})
 const {sessionId}=await send('Target.attachToTarget',{targetId,flatten:true})
 const dom=(m,a)=>send(m,a,sessionId)
 const js=async expression=>{
 const r=await dom('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true})
 if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description||r.exceptionDetails.text)
 return r.result.value
 }
 for (const name of ['Runtime','Page','Log']) await dom(name+'.enable')
 const navigate = async (url, reload=false) => {
   const ready = new Promise(resolve => { loaded = resolve })
   const result = reload ? await dom('Page.reload') : await dom('Page.navigate',{url})
   assert.ok(!result.errorText,result.errorText)
   await ready
   assert.deepEqual(errors,[])
 }
 const check = async expression => assert.equal(await js(expression),true,expression)
 const settle = () => js('new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(()=>done(true))))')
 const key = async (key,code) => {
   for (const type of ['keyDown','keyUp']) {
     await dom('Input.dispatchKeyEvent',{type,key,code:key,windowsVirtualKeyCode:code,text:type==='keyDown'&&key==='Enter'?'\r':''})
   }
   await settle()
 }
 const click = async selector => {
   await js(`document.querySelector('${selector}').click()`)
   await settle()
 }
 const snapshot = async name => {
   const {data} = await dom('Page.captureScreenshot')
   fs.writeFileSync(path.join(profile,name+'.png'),Buffer.from(data,'base64'))
 }
 const size = (width,height) => dom('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:width<500})
 await size(1360,950)
 await navigate(destination+'?share=1#copy-6')
 await check('document.querySelector("#copy-6").ariaCurrent==="true" && document.querySelectorAll(".pin.active").length===2')
 await navigate(null,true)
 await check('document.querySelector(".wrap").textContent.includes("next row")')
 await js('document.querySelector("#copy-6").focus()')
 await key('Tab',9)
 await check('document.activeElement.id==="copy-7" && getComputedStyle(document.activeElement).outlineStyle!=="none"')
 await key('Enter',13)
 await check('location.search+location.hash==="?share=1#copy-7"')
 await js('new Promise(resolve=>{window.addEventListener("hashchange",()=>resolve(true),{once:true});history.back()})')
 await settle()
 await check('document.querySelector("#copy-6").ariaCurrent==="true"')
 await click('button')
 await check('!document.querySelector(".pin")')
 await click('button')
 await check('document.querySelectorAll(".pin").length>=14')
 await js('document.querySelector("input").focus()')
 await dom('Input.insertText',{text:'65536'})
 await settle()
 await check('document.querySelector("#interactive [role=alert]").textContent.includes("65535")')
 await js('document.querySelector("input").select()')
 await dom('Input.insertText',{text:'397'})
 await key('ArrowLeft',37)
 await dom('Input.insertText',{text:'1'})
 await settle()
 await check('document.querySelector(".card b").textContent==="Offset 3917" && document.querySelector(".card mark").textContent===document.getElementById("corpus").textContent[3917]')
 await size(680,475)
 await dom('Emulation.setPageScaleFactor',{pageScaleFactor:2})
 await check('document.activeElement.value==="3917" && document.documentElement.scrollWidth<=innerWidth')
 await dom('Emulation.setPageScaleFactor',{pageScaleFactor:1})
 await click('aside .row a')
 await check('location.hash==="#map" && document.querySelector("input").value===""')
 await js('location.hash="#copy-99"')
 await settle()
 await check('document.querySelector("#interactive [role=alert]").textContent.includes("Unknown")')
 await click('#copy-1')
 for (const [width,height] of [[320,710],[390,850],[1360,950],[3440,1440]]) {
   await size(width,height)
   await check('document.querySelector(".chart img").naturalWidth===512 && document.querySelector(".mini img").naturalWidth>0')
   await check('new Set([...document.querySelectorAll("[id]")].map(e=>e.id)).size===document.querySelectorAll("[id]").length')
   await check('Array.from(document.querySelectorAll("a,button,summary")).every(n=>getComputedStyle(n).cursor==="pointer")')
   await check('document.querySelector("footer a").href==="https://usgraphics.com/products/berkeley-mono" && document.querySelector("footer a").offsetWidth>0')
   for (let i=1;i<=14;i++) {
     await click('#copy-'+i)
     await check(`document.querySelector("#copy-${i}").ariaCurrent==="true" && document.querySelector(".card b").textContent==="Copy ${i}"`)
     await check('document.querySelector(".zoom").scrollWidth<=document.querySelector(".zoom").clientWidth && document.documentElement.scrollWidth<=innerWidth')
     await check('document.querySelector(".zoom mark").textContent===JSON.parse(document.scripts[0].textContent).example.unit')
   }
   await click('#copy-6')
   await js('window.scrollTo(0,0)')
   await settle()
   await snapshot(String(width))
   if (width===3440) await check('document.querySelector(".spread").clientWidth>=2100 && document.querySelector(".reference").getBoundingClientRect().left>document.querySelector("#map").getBoundingClientRect().right')
   await js('document.querySelector("footer summary").focus()')
   await key('Enter',13)
   await check('document.querySelector("footer details").open && document.documentElement.scrollWidth<=innerWidth')
   await key('Enter',13)
   await check('!document.querySelector("footer details").open')
   await js('document.querySelectorAll("main details").forEach(e=>e.open=true)')
   await check('document.getElementById("corpus").innerText.length===65536 && document.documentElement.scrollWidth<=innerWidth')
   await js('document.querySelectorAll("main details").forEach(e=>e.open=false)')
   for (let i=1;i<=3;i++){
     await click('#hit-'+i)
     await check(`document.querySelector("#hit-${i}").ariaCurrent==="true" && decodeURIComponent(document.querySelector(".mini img").src).split("#a9c2ca").length===3`)
   }
   if (width===390) {
     await dom('Emulation.setTouchEmulationEnabled',{enabled:true})
     const point = await js('(()=>{const a=document.querySelector("#copy-12");a.scrollIntoView({block:"center"});const r=a.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}})()')
     await js('window.touchClick = new Promise(resolve=>document.addEventListener("click",()=>resolve(true),{once:true}));true')
     await dom('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[point]})
     await dom('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
     await js('window.touchClick')
     await settle()
     await check('document.querySelector("#copy-12").ariaCurrent==="true"')
     await dom('Emulation.setTouchEmulationEnabled',{enabled:false})
   }
   console.log(width,'all copies, old links, disclosure controls and geometry passed')
 }
 await navigate(destination+'?legacy=1#hit-2')
 await check('document.querySelector("#hit-2").ariaCurrent==="true"')
 await dom('Emulation.setScriptExecutionDisabled',{value:true})
 await navigate(destination+'?fallback=1#copy-6')
 await dom('Emulation.setScriptExecutionDisabled',{value:false})
 await check('document.querySelector("#fallback .c6").offsetWidth>0 && !document.querySelector("#interactive")')
 await click('#hit-3')
 await check('getComputedStyle(document.querySelector("#unit-3")).fill==="rgb(189, 250, 120)"')
 if (local) {
   const source = fs.readFileSync(target,'utf8')
   for (const [name,broken] of [
     ['bad-data',source.replace('"starts":[839,','"starts":[840,')],
     ['missing-script',source.replace(/<script>[^]*?<\/script>/,'')]
   ]) {
     const testFile = path.join(profile,name+'.html')
     fs.writeFileSync(testFile,broken)
     await navigate(pathToFileURL(testFile).href)
     await check('!!document.querySelector("#fallback") && Array.from(document.querySelectorAll("[role=alert]")).some(e=>e.offsetHeight>0)')
   }
 }
 assert.deepEqual(errors,[])
 console.log('Navigation, keyboard editing, recovery, touch, zoom and fallback passed')
} finally {await send('Browser.close')}
