import {readFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
const seed=Number(process.argv[2])
if(!Number.isSafeInteger(seed)||seed<0)throw Error("Invalid seed")
const n=65536, margin=32, space=128, columns=512
const draws=execFileSync('randomz',['--seed',String(seed),'--count','66000','0..4294967295'],{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim().split('\n').map(Number)
let cursor=0
// @big_o {"function":"illustration.draw","id":"bounded_draw","n":"available words","work":"words consumed","model":"O(1)","basis":"expected"}
function draw(bound) {
  if(!Number.isInteger(bound)||bound<=0||bound>2**32)throw Error("Invalid draw bound")
  const limit=2**32-2**32%bound
  while(cursor<draws.length){
    const value=draws[cursor++]
    if(value<limit)return value%bound
  }
  throw Error("Random stream exhausted")
}
const L=12+draw(13), K=9+draw(8), free=n-K*L-2*margin-(K-1)*space
if(2*K*L>=n||free<0)throw Error('No room for copies and gaps')
let unit=''
for(let j=0;j<L;j++)unit+='ACGT'[draw(4)]
// Each distinct set of bars chooses one allocation of the free letters.
const cuts=new Set()
while(cuts.size<K)cuts.add(draw(free+K))
const starts=Array.from(cuts).sort((a,b)=>a-b).map((cut,i)=>margin+cut-i+i*(L+space))
const pieces=[]
let end=0
for(const offset of [...starts,n]){
  const chunk=[]
  for(let j=end;j<offset;j++)chunk.push('ACGT'[draw(4)])
  pieces.push(chunk.join(''))
  end=offset+L
}
const corpus=pieces.join(unit)
const palette=['#103243','#2c5a6a','#3c817e','#83b0a4']
const tiles=[[],[],[],[]]
let same=0
for(let j=0;j<n;j++){
  if(j && corpus[j]===corpus[j-1])same++
  tiles['ACGT'.indexOf(corpus[j])].push(`M${j%columns} ${Math.floor(j/columns)}h1v1h-1z`)
}
const field=`<svg xmlns="http://www.w3.org/2000/svg" width="512" height="128">${tiles.map((cells,i)=>`<path fill="${palette[i]}" d="${cells.join('')}"/>`).join('')}</svg>`
const picture=execFileSync('rsvg-convert',[],{input:field}).toString('base64')
let css='', controls='', pins='', cards='', rows=''
const gaps=[]
for(const [i,start] of starts.entries()){
  const id=i+1, label=String(id).padStart(2,'0')
  const stop=start+L, gap=i?start-starts[i-1]-L:start
  if(i)gaps.push(gap)
  controls+=`<a id="copy-${id}" href="#copy-${id}" aria-label="Copy ${id}, offset ${start}">${label}</a>`
  for(let pos=start;pos<stop;){
    const x=pos%columns, y=Math.floor(pos/columns), size=Math.min(stop-pos,columns-x)
    pins+=`<a tabindex="-1" class="pin p${id}" title="Copy ${id} at ${start}" aria-label="Copy ${id}" href="#copy-${id}" style="left:${100*x/columns}%;top:${100*y/128}%;width:${100*size/columns}%"></a>`
    pos+=size
  }
  cards+=`<div class="card c${id}"><div class="row"><b>Copy ${label}</b><span>${start.toLocaleString('en-US')} – ${(stop-1).toLocaleString('en-US')}</span></div><div class="zoom">${corpus.slice(start-4,start)}<mark>${unit}</mark>${corpus.slice(stop,stop+4)}</div><div class="gap">${gap.toLocaleString('en-US')} letters ${i?'since the previous copy':'before the first copy'}</div>${start%columns+L>columns?'<p class="wrap">This copy continues on the next row of the map.</p>':''}</div>`
  rows+=`<tr><td><a href="#copy-${id}">${label}</a></td><td>${start}</td><td>${stop-1}</td><td>${i?gap:'–'}</td></tr>`
  css+=`#fallback:has(#copy-${id}:target) .c${id}{display:block}#fallback:has(#copy-${id}:target) .p${id}{background:#fff;border-color:white;outline:2px solid #102b39;box-shadow:0 0 0 5px #f8b469;z-index:2}\n`
}
const META = JSON.stringify({
  ...JSON.parse(process.env.frontmatter),
  example: {seed, unit, starts, randomz: '0.4.0', recipe: 1}
}).replaceAll('<', '\\u003c')
const file = path => readFileSync(path, 'utf8').trimEnd()
const {base: BASE, repo: REPO, revision: REVISION, out} = process.env
const values = {
  META, BASE, REPO, REVISION,
  ICON: readFileSync(out + '/icon.png').toString('base64'),
  lead: file('lead'), caption: file('caption'), notes: file('notes'),
  seed, unit, css, controls, pins, cards, rows, picture, corpus, K, L,
  coverage: K * L,
  random: (n - K * L).toLocaleString('en-US'),
  min: Math.min(...gaps), max: Math.max(...gaps).toLocaleString('en-US'),
  same: (100 * same / (n - 1)).toFixed(2)
}
for (const name of ['graphic', 'style', 'bootstrap', 'javascript']) {
  values[name] = file(process.env[name])
  if (/<\/script/i.test(values[name])) throw Error('Unexpected script boundary in ' + name)
}
process.stdout.write(file(process.env.template).replace(/@@(\w+)@@/g, (_, key) => {
  if (!Object.hasOwn(values, key)) throw Error('Unknown template variable ' + key)
  return values[key]
}) + '\n')
