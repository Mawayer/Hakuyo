// The two Tier 4 weapon icons pack 41 left out, in its own ink style: Stormfork, Cinder & Gale.
//   node tools/gear_art/icons_t4.cjs <folder>        writes the SVGs
//   .\tools\godot.ps1 --headless -s tools/gear_art/icons_t4.gd '--' <folder>   puts them in the atlas's two free cells
const fs = require('fs'), path = require('path')
const pack = fs.readFileSync(path.join(__dirname, '../../Deliverables/astra/41-item-icons/source/draw.cjs'), 'utf8')
const helpers = pack.slice(pack.indexOf('const ink='), pack.indexOf('const rows=[]'))
const icons = new Function(helpers + `
palettes.ember = ['ffd98a', 'e8622c', '7a1d24']; palettes.gale = ['e6ffe9', '52cf9f', '1b6a5c']; palettes.storm = ['9a86d6', '54408f', '261a4a']
const defs2 = defs.replace('</defs>', ['ember', 'gale', 'storm'].map(k => '<linearGradient id="' + k + '" x1=".2" y1="0" x2=".65" y2="1"><stop stop-color="#' + palettes[k][0] + '"/><stop offset=".48" stop-color="#' + palettes[k][1] + '"/><stop offset="1" stop-color="#' + palettes[k][2] + '"/></linearGradient>').join('') + '</defs>')
const fork = rot(-37, B(56, 65, 16, 65, 3, 'storm', 4) + L('M60 88V126', '#c9b6ff', 2)
  + sym(A('M57 66 34 58 20 34 30 37 22 6 41 28 37 34 50 48 58 50Z', 'sun', 4.5) + P('M32 50 27 38 35 41 30 20 38 30 34 37 47 51Z', '#54408f'))
  + A('M64 -6 80 24 72 27 82 44 71 72 57 72 46 44 56 27 48 24Z', 'sun', 5) + P('M64 4 62 62 52 43 60 28 54 23Z', iv) + P('M66 18 73 25 67 30 76 44 66 66Z', '#54408f')
  + B(50, 71, 28, 17, 2, 'storm', 4) + L('M55 77H74', gold, 3) + gem(64, 62, 11, 'plum'))
const grip = f => B(57, 83, 14, 44, 4, f, 4) + L('M60 99 68 104M60 109 68 114', iv, 2.5)
const cinder = grip('ruby') + A('M50 82 43 62 54 50 44 34 56 22 60 -3 74 14 71 27 83 40 74 54 82 68 77 82Z', 'ember', 4)
  + P('M61 8 60 26 52 35 60 50 53 62 58 76 63 76 66 50 62 36Z', '#fff0b0') + P('M68 22 67 34 75 41 69 54 74 68 69 78 66 78Z', '#7a1d24')
  + A('M34 66 52 76 64 69 76 76 94 66 90 88 64 95 38 88Z', 'copper', 4) + gem(64, 84, 8, 'red')
const gale = grip('pine') + A('M54 84Q46 40 88 -4Q92 36 76 84Z', 'gale', 4) + P('M61 78Q55 42 83 9Q70 40 66 78Z', iv) + P('M83 22Q85 48 73 78H69Q72 48 83 22Z', '#1b6a5c')
  + A('M34 80Q44 66 64 74Q84 66 94 80Q82 92 64 92Q46 92 34 80Z', 'sun', 4) + gem(64, 83, 8, 'sea')
return [defs2, {stormfork: fork, cinder_gale: rot(-39, gale) + rot(39, cinder)}]`)()
for (const [name, body] of Object.entries(icons[1]))
  fs.writeFileSync(path.join(process.argv[2], name + '.svg'), '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128" stroke-linejoin="round" stroke-linecap="round">' + icons[0] + body + '</svg>')
