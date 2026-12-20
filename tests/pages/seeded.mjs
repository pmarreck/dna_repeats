import {createHash} from 'node:crypto'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'

const html = readFileSync(process.argv[2], 'utf8')
assert.ok(html.includes('Elm.Main.init'), 'missing Elm entry point')
const metadata = JSON.parse(html.match(/id="frontmatter">(.+?)<\/script>/)[1])
const {seed, starts, unit} = metadata.example
const corpus = html.match(/<code id="corpus" tabindex="0">([ACGT]+)<\/code>/)?.[1]
assert.equal(seed, 42)
assert.equal(corpus?.length, 65536)
// Fingerprint from the independently rendered seed-42 prototype.
assert.equal(createHash('sha256').update(corpus).digest('hex'), '193f5f37f4fd1a1981fba3c3b237f5588f741aebe0b7fc9520d94179b9e96b46')
assert.equal(unit.length, 24)
assert.ok(starts[0] >= 32 && starts.at(-1) + unit.length <= corpus.length - 32)
assert.ok(html.includes('24.88%'))
assert.equal(metadata.example.recipe, 1)
assert.equal(starts.length, 14)
assert.ok(2 * unit.length * starts.length < corpus.length)
const found = []
for (let i = 0; i <= corpus.length - unit.length; i++) {
  if (corpus.startsWith(unit, i)) found.push(i)
}
assert.deepEqual(found, starts)
for (const [index, start] of starts.entries()) {
  if (index) assert.ok(start - starts[index-1] - unit.length >= 128)
  assert.ok(html.includes('id="copy-' + (index + 1) + '"'))
  assert.ok(html.includes(corpus.slice(start-4, start) + '<mark>' + unit + '</mark>' + corpus.slice(start+unit.length, start+unit.length+4)))
}
