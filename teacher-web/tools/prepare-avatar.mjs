// Togloomiin Mage.glb-ees zuvhun bagshiin vebd heregtei animation-uudiig uldeej jijigruulne.
// Ajilluulah: npm run prepare-avatar  (game/ hawtas zuvhun unshigdana, uurchlugduhgui)
import { NodeIO } from '@gltf-transform/core'
import { prune, dedup } from '@gltf-transform/functions'
import { fileURLToPath } from 'node:url'
import path from 'node:path'

const here = path.dirname(fileURLToPath(import.meta.url))
const SRC = process.argv[2] ?? path.resolve(here, '../../game/assets/characters/kaykit_adventurers/Mage.glb')
const OUT = path.resolve(here, '../public/models/mage.glb')
const KEEP = new Set(['Sit_Chair_Idle', 'Sit_Chair_Pose', 'Idle', 'Interact'])

const io = new NodeIO()
const doc = await io.read(SRC)
for (const a of doc.getRoot().listAnimations()) {
  if (!KEEP.has(a.getName())) a.dispose()
}
await doc.transform(prune(), dedup())
await io.write(OUT, doc)
console.log('kept', doc.getRoot().listAnimations().map((a) => a.getName()), '->', OUT)
