import fs from 'node:fs'
import path from 'node:path'
import {hash} from 'node:crypto'

const apply = process.argv.includes('--apply')
const selected = process.argv.slice(2).filter(s => !s.startsWith('--')).map(s => path.normalize(s))
const read = f => fs.readFileSync(f)
const digest = b => hash('sha256', b)
const files = fs.globSync('models/**/*').sort()
const textures = new Map()
for (const f of files.filter(f => /\.(png|jpg)$/i.test(f))) {
  if (!fs.existsSync(f+'.import')) continue
  const key = digest(read(f))
  if (!textures.has(key)) textures.set(key, [])
  textures.get(key).push(f)
}
const params = f => read(f+'.import').toString().split('[params]')[1]
  .replaceAll('res://'+f.replaceAll('\\','/'), '@self').trim()

for (const f of files.filter(f => f.endsWith('.glb'))) {
  if (selected.length && !selected.includes(path.normalize(f))) continue
  const b = read(f)
  const start = 28+b.readUInt32LE(12)
  const j = JSON.parse(b.toString('utf8',20,start-8))
  const removed = new Set()
  for (const image of j.images || []) {
    if (image.bufferView == null) continue
    const v = j.bufferViews[image.bufferView]
    const pos = start+(v.byteOffset || 0)
    const matches = textures.get(digest(b.subarray(pos,pos+v.byteLength)))
    if (!matches) continue
    const own = matches.find(t => t.slice(0,-4) === f.slice(0,-4)+'_'+image.name)
    const target = matches.find(t => !own || params(t) === params(own))
    if (!target || (!own && matches.some(t => params(t) !== params(target)))) continue
    image.uri = path.relative(path.dirname(f),target).replaceAll('\\','/').split('/').map(encodeURIComponent).join('/')
    removed.add(image.bufferView)
    delete image.bufferView
  }
  if (removed.size) {
    if (j.buffers.length !== 1 || j.buffers[0].uri || j.extensionsUsed?.includes('EXT_meshopt_compression')) throw Error(f)
    const views = j.bufferViews
    const indices = new Map()
    const parts = []
    let length = 0
    j.bufferViews = []
    for (const [i,v] of views.entries()) {
      if (removed.has(i)) continue
      const offset = start+(v.byteOffset || 0)
      const data = b.subarray(offset,offset+v.byteLength)
      if (data.length !== v.byteLength || v.buffer !== 0) throw Error(f)
      indices.set(i,j.bufferViews.length)
      j.bufferViews.push({...v,byteOffset:length})
      const pad = (4-data.length%4)%4
      parts.push(data,Buffer.alloc(pad))
      length += data.length+pad
    }
    j.buffers[0].byteLength = length
    const json = Buffer.from(JSON.stringify(j,(k,v)=>{
      if (k !== 'bufferView') return v
      if (!indices.has(v)) throw Error('Shared buffer view in '+f)
      return indices.get(v)
    }))
    const padded = Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
    const header = Buffer.from(b.subarray(0,20))
    header.writeUInt32LE(28+padded.length+length,8)
    header.writeUInt32LE(padded.length,12)
    const bin = Buffer.from(b.subarray(start-8,start))
    bin.writeUInt32LE(length,0)
    const out = Buffer.concat([header,padded,bin,...parts])
    console.log(f, removed.size, b.length-out.length)
    if (apply) fs.writeFileSync(f,out)
  }
  if (apply && fs.existsSync(f+'.import')) {
    const settings = read(f+'.import').toString()
    const updated = settings.replace('import_script/path=""','import_script/path="res://tools/shared_materials.gd"')
    if (settings !== updated) fs.writeFileSync(f+'.import',updated)
  }
}
