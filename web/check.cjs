// Plays the packed demo in a real browser: node web/check.cjs FOLDER [CHROME]
const { chromium } = require('playwright-core'), { spawn } = require('child_process'), fs = require('fs'), path = require('path')
const folder = path.resolve(process.argv[2]), out = path.resolve('check')
const chrome = process.argv[3] || ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/usr/bin/google-chrome'].find(p => fs.existsSync(p))
fs.mkdirSync(out, { recursive: true })
const sleep = ms => new Promise(r => setTimeout(r, ms))
const log = () => { try { return fs.readFileSync(folder + '/game/server.out', 'utf8') } catch { return '' } }
const count = re => (log().match(re) || []).length
async function until(what, test, ms = 30000) {
  const end = Date.now() + ms
  while (Date.now() < end) { if (await test()) { console.log('ok   ' + what); return } await sleep(100) }
  throw new Error('failed: ' + what)
}
async function join(browser, seen) {
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } })
  page.on('console', m => seen.push(m.text())); page.on('pageerror', e => seen.push('PAGEERROR ' + e))
  await page.goto('http://localhost:8090/')
  await until('the map is on the screen', () => seen.some(t => t.includes('tutorial_client_map_loaded')), 120000)
  await page.click('#window'); await sleep(1500)
  return page
}
;(async () => {
  const demo = spawn('bash', [folder + '/Start.command'], { env: { ...process.env, DEMO_TEST: '1' }, stdio: 'inherit' })
  let browser, failed, first = []
  try {
    await until('the server started', () => log().includes('tutorial_server_started'), 90000)
    await sleep(1500)
    browser = await chromium.launch({ executablePath: chrome, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
    const one = await join(browser, first)
    await one.screenshot({ path: out + '/1-start.png' })
    // the hero stands in the middle of the window: a click beside him is a walk
    let stops = count(/yard_arrival=/g)
    await one.mouse.click(640 + 128, 360 + 48)
    await until('a click walks', () => count(/yard_arrival=/g) > stops)
    const second = [], two = await join(browser, second)
    await until('the second player has a hero of his own', () => log().includes('yard_occupancy=2'))
    await sleep(500); await one.screenshot({ path: out + '/2-two-players.png' })
    await two.close()
    await until('a closed tab takes the hero away', () => log().includes('yard_player_out'), 90000)
    await one.click('[data-key=KeyM]')
    await until('the quarry opens', () => log().includes('travel=Quarry'))
    await sleep(2500); await one.screenshot({ path: out + '/3-quarry.png' })
    const errors = first.concat(second).filter(t => /PAGEERROR|exception|abort/i.test(t))
    if (errors.length) throw new Error(errors.join('\n'))
  } catch (e) { failed = e }
  fs.writeFileSync(out + '/client.log', first.join('\n')); fs.writeFileSync(out + '/server.log', log())
  if (failed && browser) for (const [i, p] of browser.contexts().flatMap(c => c.pages()).entries()) await p.screenshot({ path: `${out}/failed-${i}.png` }).catch(() => {})
  await browser?.close(); demo.kill('SIGTERM'); await sleep(500)
  if (failed) { console.error(failed.message); console.error(first.slice(-15).join('\n')); console.error(log().split('\n').slice(-15).join('\n')); process.exit(1) }
  console.log('The demo works'); process.exit(0)
})()
