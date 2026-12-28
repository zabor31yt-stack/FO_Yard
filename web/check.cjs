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
    // the buttons are tried in the quiet yard: in the quarry the scorpions kill the hero meanwhile
    await one.mouse.move(640, 300); await one.keyboard.press('Home'); await sleep(900)
    await one.keyboard.press('r'); await one.keyboard.press('a'); await sleep(300)
    await until('the page buttons follow the keys', async () => await one.getAttribute('#run', 'aria-pressed') === 'true' && await one.getAttribute('#aim', 'aria-pressed') === 'true')
    await one.keyboard.press('a')
    // the panel is 640 by 99 pixels in the middle of the bottom edge
    const panel = (x, y) => [320 + x, 621 + y], window = n => first.filter(t => t.includes('yard|window|')).pop()?.endsWith('|' + n)
    stops = count(/yard_arrival=/g)
    await one.mouse.click(...panel(358, 58))
    await until('the weapon on the panel turns the sight on', async () => await one.getAttribute('#aim', 'aria-pressed') === 'true')
    await one.mouse.click(...panel(358, 58))
    await until('and off', async () => await one.getAttribute('#aim', 'aria-pressed') === 'false')
    await one.mouse.click(...panel(227, 50))
    await until('INV opens the inventory', () => window(2)); await sleep(400); await one.screenshot({ path: out + '/7-inventory.png' })
    await one.mouse.click(640, 520); await sleep(300)
    if (!window(2)) throw new Error('failed: a click inside the window must not close it')
    await one.mouse.click(...panel(227, 50))
    await until('INV closes it', () => window(0))
    await one.keyboard.press('i'); await until('the I key opens it', () => window(2))
    await one.mouse.click(764, 443); await until('the cross closes it', () => window(0))
    await one.mouse.click(...panel(542, 65))
    await until('CHA opens the character sheet', () => window(7))
    await one.mouse.click(...panel(542, 65))
    await until('CHA closes the character sheet', () => window(0))
    await one.keyboard.press('c')
    await until('C opens the character sheet', () => window(7))
    await one.keyboard.press('c')
    await until('C closes the character sheet', () => window(0))
    await one.mouse.click(...panel(226, 75))
    await until('the round button opens controls', () => window(3))
    await one.mouse.click(...panel(226, 75))
    await until('the round button closes controls', () => window(0))
    await one.mouse.click(...panel(534, 16)); await sleep(500); await one.screenshot({ path: out + '/7-not-ready.png' })
    if (count(/yard_arrival=/g) !== stops) throw new Error('failed: a click on the panel or the window must not move the hero')
    console.log('ok   clicks on the panel and the window do not move the hero')
    stops = count(/yard_arrival=/g); await one.mouse.click(640 - 128, 360 - 48); await sleep(350); await one.screenshot({ path: out + '/7-run.png' })
    await until('running works', () => count(/yard_arrival=/g) > stops)
    await one.keyboard.press('r')
    const second = [], two = await join(browser, second)
    await until('the second player has a hero of his own', () => log().includes('yard_occupancy=2'))
    await sleep(500); await one.screenshot({ path: out + '/2-two-players.png' })
    await two.close()
    await until('a closed tab takes the hero away', () => log().includes('yard_player_out'), 90000)
    await one.click('[data-key=KeyM]')
    await until('the quarry opens', () => log().includes('travel=Quarry'))
    await sleep(2500); await one.screenshot({ path: out + '/3-quarry.png' })
    // scorpions stand about eleven hexes away: one is shot at from afar, comes over and stings
    const hp = () => +(log().match(/hero_hp=(\d+)/g) || ['=50']).pop().split('=')[1]
    // the pointer goes round the hero, F shoots only when an enemy is under it
    const around = [[0, -20], [32, -20], [16, -36], [48, -20], [-32, -20], [-16, -36], [16, -8], [-16, -8], [32, -40], [-32, -40], [-48, -20], [0, -50]]
    const hunt = async re => { const from = count(re), end = Date.now() + 90000; while (Date.now() < end) { if (count(/travel=Quarry/g) <= count(/hero_back/g)) await one.keyboard.press('m'); await one.keyboard.press('Home'); await sleep(400); for (const [x, y] of around) { await one.mouse.move(640 + x, 360 + y); await one.keyboard.press('f'); await sleep(120); if (count(re) > from) return true } } return false }
    const bug = [640 + 378, 360 + 30]
    await one.mouse.move(...bug); await sleep(200); await one.screenshot({ path: out + '/4-aim.png' }); await one.mouse.click(...bug)
    await until('a click on an enemy shoots', () => log().includes('mob_hp='))
    await sleep(500); await one.screenshot({ path: out + '/4-shot.png' })
    await until('the scorpion comes over and stings', () => hp() < 50, 60000)
    await sleep(250); await one.screenshot({ path: out + '/4-sting.png' })
    if (!await hunt(/mob_hp=0/g)) throw new Error('failed: a moving scorpion can be shot')
    console.log('ok   a moving scorpion can be shot'); await sleep(1500); await one.screenshot({ path: out + '/5-body.png' })
    if (!await hunt(/loot=QuarryScorpion/g)) throw new Error('failed: the loot can be taken')
    console.log('ok   the loot can be taken')
    await one.mouse.move(640, 200)
    const before = await one.evaluate(() => new Promise(r => { let n = 0, t = performance.now(); requestAnimationFrame(function f(x) { n++; x - t < 3000 ? requestAnimationFrame(f) : r(Math.round(n * 1000 / (x - t))) }) }))
    console.log('     frames per second here: ' + before)
    await one.screenshot({ path: out + '/5-loot.png' })
    await one.mouse.move(1279, 360, { steps: 4 }); await sleep(900); await one.screenshot({ path: out + '/6-camera.png' })
    await one.mouse.move(640, 300); await one.keyboard.press('Home'); await sleep(900)
    await one.setViewportSize({ width: 1500, height: 940 }); await sleep(2500); await one.screenshot({ path: out + '/8-bigger-window.png' })
    await one.setViewportSize({ width: 1280, height: 720 }); await sleep(1500)
    await one.mouse.click(...panel(547, 47))
    await until('the MAP button opens the yard', () => log().includes('travel=TutorialMap')); await sleep(2000)
    await one.mouse.move(640 + 368, 360 + 30); await sleep(200); await one.screenshot({ path: out + '/9-yard.png' })
    await one.mouse.click(640 + 368, 360 + 30)
    await until('the raider shoots back', () => { const t = log(); return /hero_hp=/.test(t.slice(t.lastIndexOf('travel='))) }, 60000)
    await sleep(300); await one.screenshot({ path: out + '/10-raider.png' })
    const falls = count(/hero_hp=0\b/g)
    await until('the hero can die', () => count(/hero_hp=0\b/g) > falls, 150000)
    await sleep(1800); await one.screenshot({ path: out + '/11-dead.png' })
    await until('the hero comes back', () => count(/hero_back/g) > falls, 15000)
    await sleep(1500); await one.screenshot({ path: out + '/12-back.png' })
    const errors = first.concat(second).filter(t => /PAGEERROR|exception|abort/i.test(t))
    if (errors.length) throw new Error(errors.join('\n'))
  } catch (e) { failed = e }
  fs.writeFileSync(out + '/client.log', first.join('\n')); fs.writeFileSync(out + '/server.log', log())
  if (failed && browser) for (const [i, p] of browser.contexts().flatMap(c => c.pages()).entries()) await p.screenshot({ path: `${out}/failed-${i}.png` }).catch(() => {})
  await browser?.close(); demo.kill('SIGTERM'); await sleep(500)
  if (failed) { console.error(failed.message); console.error(first.slice(-15).join('\n')); console.error(log().split('\n').slice(-15).join('\n')); process.exit(1) }
  console.log('The demo works'); process.exit(0)
})()
