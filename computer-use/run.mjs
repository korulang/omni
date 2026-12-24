import {spawn, execFileSync} from 'node:child_process'
import {createInterface} from 'node:readline'
import {fileURLToPath, pathToFileURL} from 'node:url'
import {parseArgs} from 'node:util'
import assert from 'node:assert/strict'
import {parse, locate} from './command.mjs'

const here = path => fileURLToPath(new URL(path, import.meta.url))
const {values: opts} = parseArgs({options: {
  test: {type:'boolean'}, audio: {type:'string'}, file: {type:'string'}, headless: {type:'boolean'}
}})
if (opts.test && opts.file) throw Error('Tests only run against demo.html')
const {chromium} = await import('playwright-core').catch(() =>
  import('../../6digit-studio/node_modules/playwright-core/index.mjs'))

function transcribe(path) {
  const pcm = execFileSync('ffmpeg', ['-loglevel','error','-i',path,'-t','15','-ar','16000','-ac','1','-f','f32le','-'])
  const input = JSON.stringify({pcm_b64: pcm.toString('base64'), language:'en'})+'\n'
  const result = execFileSync(here('../../6digit-voice/.venv-whistle/bin/python'),
    ['-B',here('../../6digit-voice/src/whistle_sidecar.py')], {input,encoding:'utf8',env:{...process.env,NEEDLE_TELEMETRY:'0',HF_HUB_OFFLINE:'1'}})
  const reply = JSON.parse(result.trim().split('\n').at(-1))
  if (!reply.ok) throw Error(reply.error)
  return reply.text
}

const browser = await chromium.launch({channel:'chrome', chromiumSandbox:true, headless:!!(opts.test || opts.headless)})
const eyes = spawn(here('../../6digit-vision/.venv/bin/python'), ['-B',here('see.py')], {stdio:['pipe','pipe','inherit']})
const replies = createInterface({input:eyes.stdout})[Symbol.asyncIterator]()
async function see(png) {
  eyes.stdin.write(png.toString('base64')+'\n')
  const {value,done} = await replies.next()
  if (done) throw Error('Vision worker exited')
  const records = JSON.parse(value)
  console.log(records.map(r => r.string).join('  |  '))
  return records
}

try {
  const page = await browser.newPage({viewport:{width:1000,height:660}, offline:true, serviceWorkers:'block'})
  await page.goto(pathToFileURL(opts.file || here('demo.html')).href)
  const capture = () => page.screenshot({scale:'css',caret:'hide'})
  async function act(line) {
    const command = parse(line)
    if (command.verb === 'quit') return
    const start = performance.now()
    const frame = await capture()
    const records = await see(frame)
    if (command.verb === 'look') return records
    const {x,y} = locate(records,command.label,page.viewportSize())
    if (!frame.equals(await capture())) throw Error('Screen changed before click')
    // Hover can reveal a different control under the pointer.
    await page.mouse.move(x,y)
    const hovered = await capture()
    if (!frame.equals(hovered)) {
      const target = locate(await see(hovered),command.label,page.viewportSize())
      if (Math.hypot(target.x-x, target.y-y) > 3 || !hovered.equals(await capture()))
        throw Error('Target changed on hover')
    }
    await page.mouse.click(x,y)
    await page.mouse.move(0,0)
    const after = await capture()
    console.log(`Clicked ${command.label} at (${x}, ${y}) · ${frame.equals(after) ? 'no visible change' : 'pixels changed'}`)
    const observed = await see(after)
    console.log(`${Math.round(performance.now()-start)} ms including OCR`)
    return observed
  }
  if (opts.test) {
    for (const [line,expected] of [
      [opts.audio ? transcribe(opts.audio) : 'Click Settings.', 'Audio options'],
      ['>>> Click mute!', 'Sound off'], ['click unmute','Sound on'], ['click back','Ready']
    ]) {
      const observed = await act(line)
      assert(observed.some(r => r.string === expected), `Expected to see ${expected}`)
    }
    await assert.rejects(act('click missing'), /0 matches/)
  } else {
    await act('look')
    if (opts.audio) await act(transcribe(opts.audio))
    console.log('Enter look, click <label>, or quit')
    const input = createInterface({input:process.stdin, output:process.stdout})
    for await (const line of input) {
      if (!line.trim()) continue
      try { if (!await act(line)) break }
      catch (err) { console.error(err.message) }
    }
  }
} finally {
  eyes.stdin.end()
  await browser.close()
}
