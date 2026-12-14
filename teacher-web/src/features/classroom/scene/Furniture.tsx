// Shiree, sandal, bagshiin shiree. Buh heseg shared() geometry/material-iig ashiglana.
import type { ReactNode } from 'react'
import { shared } from './materials'

type V3 = [number, number, number]

/** Hairtsag: shared box geometry, scale-aar hemjee ugnu. */
export function Block({ size, position, material, cast = true, receive = true, rotation }: {
  size: V3
  position: V3
  material: keyof ReturnType<typeof shared>['mat']
  cast?: boolean
  receive?: boolean
  rotation?: V3
}) {
  const { geo, mat } = shared()
  return (
    <mesh geometry={geo.box} material={mat[material]} position={position} scale={size} rotation={rotation} castShadow={cast} receiveShadow={receive} />
  )
}

export const DESK = { w: 1.25, d: 0.66, h: 0.76, top: 0.045 }
export const CHAIR = { seat: 0.47, w: 0.48, d: 0.46 }

type MatKey = keyof ReturnType<typeof shared>['mat']
export interface Part {
  size: V3
  pos: V3
  rot?: V3
  mat: MatKey
  shadow?: boolean
}

/** Suragchiin shiree: hush oroi, tumur huree, doorh taviur, deer ni devter, nom. (InstancedMesh-d ashiglana) */
export function deskParts(variant: number): Part[] {
  const { w, d, h, top } = DESK
  const legX = w / 2 - 0.06
  const legZ = d / 2 - 0.06
  const out: Part[] = [
    { size: [w, top, d], pos: [0, h - top / 2, 0], mat: 'deskTop' },
    { size: [w - 0.04, 0.012, d - 0.04], pos: [0, h - top - 0.006, 0], mat: 'walnutDark', shadow: false },
    { size: [w - 0.16, 0.02, d - 0.2], pos: [0, h - 0.2, -0.04], mat: 'walnut' },
    { size: [0.34, 0.012, 0.24], pos: [-0.12 + (variant % 3) * 0.06, h + 0.006, 0.06], rot: [0, 0.12 - (variant % 4) * 0.06, 0], mat: 'paper', shadow: false },
    { size: [0.14, 0.012, 0.01], pos: [0.02, h + 0.014, 0.12], rot: [0, 0.5, 0], mat: 'brass', shadow: false },
  ]
  for (const sx of [-1, 1]) {
    out.push({ size: [0.04, h - top, 0.04], pos: [sx * legX, (h - top) / 2, -legZ], mat: 'iron' })
    out.push({ size: [0.04, h - top, 0.04], pos: [sx * legX, (h - top) / 2, legZ], mat: 'iron' })
    out.push({ size: [0.03, 0.03, d - 0.12], pos: [sx * legX, 0.16, 0], mat: 'iron' })
  }
  if (variant % 2 === 0) out.push({ size: [0.2, 0.05, 0.28], pos: [0.4, h + 0.025, -0.12], rot: [0, 0.3, 0], mat: 'fabric' })
  return out
}

/** Suragchiin sandal: hush suudal, nuruund 2 hush mur. Chiglel: suragch -Z ruu hardag, nuruu +Z tald. */
export function chairParts(): Part[] {
  const { seat, w, d } = CHAIR
  const lx = w / 2 - 0.04
  const lz = d / 2 - 0.04
  const out: Part[] = [{ size: [w, 0.04, d], pos: [0, seat, 0], mat: 'walnut' }]
  for (const [x, z] of [[-lx, -lz], [lx, -lz], [-lx, lz], [lx, lz]] as const) out.push({ size: [0.035, seat, 0.035], pos: [x, seat / 2, z], mat: 'walnutDark' })
  out.push({ size: [0.035, 0.46, 0.035], pos: [-lx, seat + 0.23, lz], mat: 'walnutDark' })
  out.push({ size: [0.035, 0.46, 0.035], pos: [lx, seat + 0.23, lz], mat: 'walnutDark' })
  out.push({ size: [w - 0.04, 0.12, 0.025], pos: [0, seat + 0.4, lz], mat: 'walnut' })
  out.push({ size: [w - 0.04, 0.05, 0.022], pos: [0, seat + 0.22, lz], mat: 'walnut' })
  return out
}

/** Bagshiin shiree: tom hush shiree, shurgatai tal, nom, deer ni bombogor shidiin bombog (zuvhun ulbar). */
export function TeacherDesk({ children }: { children?: ReactNode }) {
  const W = 2.1, D = 0.9, H = 0.8
  const { geo, mat } = shared()
  return (
    <group>
      <Block size={[W, 0.06, D]} position={[0, H - 0.03, 0]} material="walnut" />
      <Block size={[0.62, H - 0.06, D - 0.06]} position={[-W / 2 + 0.34, (H - 0.06) / 2, 0]} material="walnutDark" />
      <Block size={[0.62, H - 0.06, D - 0.06]} position={[W / 2 - 0.34, (H - 0.06) / 2, 0]} material="walnutDark" />
      <Block size={[W - 1.3, 0.5, 0.04]} position={[0, H - 0.31, -D / 2 + 0.06]} material="walnutDark" />
      {/* shurganii bariul */}
      {[0.2, 0.45].map((y) => (
        <group key={y}>
          <Block size={[0.14, 0.02, 0.02]} position={[-W / 2 + 0.34, y, D / 2 - 0.02]} material="brass" />
          <Block size={[0.14, 0.02, 0.02]} position={[W / 2 - 0.34, y, D / 2 - 0.02]} material="brass" />
        </group>
      ))}
      {/* nomnuud */}
      <Block size={[0.32, 0.07, 0.24]} position={[-0.6, H + 0.035, -0.12]} rotation={[0, 0.2, 0]} material="fabric" />
      <Block size={[0.3, 0.05, 0.22]} position={[-0.58, H + 0.095, -0.1]} rotation={[0, -0.1, 0]} material="oakLight" />
      <Block size={[0.5, 0.012, 0.34]} position={[0.1, H + 0.006, 0.08]} rotation={[0, -0.08, 0]} material="paper" cast={false} />
      {/* shidiin bombog: navch deerh bolor (hereggui gerel ugui, zuvhun bagahan emissive) */}
      <group position={[0.75, H, -0.1]}>
        <mesh geometry={geo.cyl8} material={mat.brass} scale={[0.14, 0.05, 0.14]} position={[0, 0.025, 0]} castShadow />
        <mesh geometry={geo.sphere} material={mat.magic} scale={0.16} position={[0, 0.13, 0]} castShadow />
      </group>
      {children}
    </group>
  )
}
