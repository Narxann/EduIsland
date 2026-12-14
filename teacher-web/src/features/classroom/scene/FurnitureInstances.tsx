// Buh suragchiin shiree, sandliig material bureer InstancedMesh-eer zurna.
// 50 suragchid ~26 x 50 = 1300 mesh-iin orond ~12 draw call (shadow pass-iig oroltsuulaad ~24).
import { useLayoutEffect, useMemo, useRef } from 'react'
import * as THREE from 'three'
import type { DeskSlot } from '../layout'
import { chairParts, deskParts, type Part } from './Furniture'
import { shared } from './materials'

interface Batch {
  key: string
  mat: Part['mat']
  shadow: boolean
  matrices: THREE.Matrix4[]
}

const o = new THREE.Object3D()

function collect(slots: DeskSlot[], chairZ: number): Batch[] {
  const map = new Map<string, Batch>()
  const add = (p: Part, ox: number, oz: number) => {
    const shadow = p.shadow !== false
    const key = `${p.mat}:${shadow}`
    let b = map.get(key)
    if (!b) map.set(key, (b = { key, mat: p.mat, shadow, matrices: [] }))
    o.position.set(ox + p.pos[0], p.pos[1], oz + p.pos[2])
    o.rotation.set(...(p.rot ?? [0, 0, 0]))
    o.scale.set(...p.size)
    o.updateMatrix()
    b.matrices.push(o.matrix.clone())
  }
  const chair = chairParts()
  for (const s of slots) {
    for (const p of deskParts(s.index)) add(p, s.x, s.z)
    for (const p of chair) add(p, s.x, s.z + chairZ)
  }
  return [...map.values()]
}

function BatchMesh({ batch }: { batch: Batch }) {
  const ref = useRef<THREE.InstancedMesh>(null)
  const { geo, mat } = shared()
  useLayoutEffect(() => {
    const m = ref.current
    if (!m) return
    batch.matrices.forEach((mx, i) => m.setMatrixAt(i, mx))
    m.instanceMatrix.needsUpdate = true
    m.computeBoundingSphere()
  }, [batch])
  return (
    <instancedMesh
      key={batch.matrices.length}
      ref={ref}
      args={[geo.box, mat[batch.mat], batch.matrices.length]}
      castShadow={batch.shadow}
      receiveShadow
      raycast={() => null}
    />
  )
}

export function FurnitureInstances({ slots, chairZ }: { slots: DeskSlot[]; chairZ: number }) {
  const batches = useMemo(() => collect(slots, chairZ), [slots, chairZ])
  return (
    <group>
      {batches.map((b) => (
        <BatchMesh key={`${b.key}:${b.matrices.length}`} batch={b} />
      ))}
    </group>
  )
}
