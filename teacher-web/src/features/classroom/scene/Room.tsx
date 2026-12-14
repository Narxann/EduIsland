// Angiin barilga: shal, 2 hana (-X tsonh, -Z sambar), hush haldvar, tsonh, sambar, taviur, tsag,
// urgamal, EduIsland emblem, gerel. Hemjee layout-aas hamaarch ugsurne (uruu tomorno).
import { useFrame } from '@react-three/fiber'
import { useLayoutEffect, useMemo, useRef } from 'react'
import * as THREE from 'three'
import type { RoomLayout } from '../layout'
import { Block } from './Furniture'
import { BOOK_COLORS, shared } from './materials'

export const WALL_H = 3.6
const WALL_T = 0.22
const WAINSCOT = 1.05

export function Room({ layout, classLabel }: { layout: RoomLayout; classLabel: string }) {
  const { minX, maxX, minZ, maxZ, width, depth } = layout
  const { geo, mat } = shared()
  const floorMat = useMemo(() => {
    const m = mat.floor.clone()
    m.map = mat.floor.map!.clone()
    m.roughnessMap = mat.floor.roughnessMap!.clone()
    m.map.repeat.set(width / 2.2, depth / 2.2)
    m.roughnessMap.repeat.copy(m.map.repeat)
    m.map.needsUpdate = m.roughnessMap.needsUpdate = true
    return m
  }, [mat.floor, width, depth])
  const wallBack = useMemo(() => {
    const m = mat.wall.clone()
    m.map = mat.wall.map!.clone()
    m.map.repeat.set(width / 4, 1)
    m.map.needsUpdate = true
    return m
  }, [mat.wall, width])
  const wallLeft = useMemo(() => {
    const m = mat.wall.clone()
    m.map = mat.wall.map!.clone()
    m.map.repeat.set(depth / 4, 1)
    m.map.needsUpdate = true
    return m
  }, [mat.wall, depth])

  // tsonhnuud zuun hanan deer, 3.2 m tutamd
  const windows = useMemo(() => {
    const n = Math.max(2, Math.floor((depth - 2.5) / 3.3))
    const span = depth - 2.6
    return Array.from({ length: n }, (_, i) => minZ + 1.6 + (span / n) * (i + 0.5))
  }, [depth, minZ])

  return (
    <group>
      {/* shal ba chuluun irmeg (dollhouse ogtlol) */}
      <mesh geometry={geo.plane} material={floorMat} rotation={[-Math.PI / 2, 0, 0]} position={[0, 0, 0]} scale={[width, depth, 1]} receiveShadow />
      <Block size={[width + WALL_T, 0.32, 0.22]} position={[WALL_T / -2, -0.16, maxZ + 0.11]} material="stone" cast={false} />
      <Block size={[0.22, 0.32, depth + 0.22]} position={[maxX + 0.11, -0.16, (0.22) / 2]} material="stone" cast={false} />
      <Block size={[width + 0.4, 0.02, depth + 0.4]} position={[0.1, -0.33, 0.1]} material="walnutDark" cast={false} />

      {/* hoit hana (-Z) */}
      <mesh geometry={geo.box} material={wallBack} position={[(minX + maxX) / 2 - WALL_T / 2, WALL_H / 2, minZ - WALL_T / 2]} scale={[width + WALL_T, WALL_H, WALL_T]} receiveShadow />
      {/* zuun hana (-X) tsonhtoi: tsonhnii hoorond hana hesguud */}
      <LeftWall layout={layout} windows={windows} material={wallLeft} />

      {/* hush haldvar (wainscot), deed huree */}
      <Block size={[width, WAINSCOT, 0.05]} position={[0, WAINSCOT / 2, minZ + 0.025]} material="walnut" cast={false} />
      <Block size={[width, 0.06, 0.09]} position={[0, WAINSCOT, minZ + 0.045]} material="walnutDark" cast={false} />
      <Block size={[0.05, WAINSCOT, depth]} position={[minX + 0.025, WAINSCOT / 2, 0]} material="walnut" cast={false} />
      <Block size={[0.09, 0.06, depth]} position={[minX + 0.045, WAINSCOT, 0]} material="walnutDark" cast={false} />
      <Block size={[width, 0.14, 0.12]} position={[0, WALL_H - 0.07, minZ + 0.06]} material="walnutDark" cast={false} />
      <Block size={[0.12, 0.14, depth]} position={[minX + 0.06, WALL_H - 0.07, 0]} material="walnutDark" cast={false} />
      {/* haldvariin bosoo hush huree */}
      {Array.from({ length: Math.floor(width / 1.1) }, (_, i) => (
        <Block key={`p${i}`} size={[0.04, WAINSCOT - 0.16, 0.02]} position={[minX + 0.55 + i * 1.1, (WAINSCOT - 0.06) / 2, minZ + 0.055]} material="walnutDark" cast={false} />
      ))}

      <Chalkboard x={layout.board.x} z={minZ} width={layout.board.width} classLabel={classLabel} />
      <Emblem position={[layout.board.x, WALL_H - 0.62, minZ + 0.04]} />
      <Bookshelf position={[Math.min(maxX - 1.1, layout.board.x + layout.board.width / 2 + 1.25), 0, minZ + 0.28]} />
      <Bookshelf position={[Math.max(minX + 1.1, layout.board.x - layout.board.width / 2 - 1.25), 0, minZ + 0.28]} short />
      <WallClock position={[Math.min(maxX - 1.1, layout.board.x + layout.board.width / 2 + 1.25), 2.95, minZ + 0.04]} />
      <Plant position={[minX + 0.6, 0, minZ + 0.6]} scale={1.25} />
      <Plant position={[maxX - 0.55, 0, minZ + 0.55]} scale={0.95} />
      <Plant position={[minX + 0.6, 0, maxZ - 0.7]} scale={1.05} />
      {windows.map((z, i) => i % 2 === 0 && <Plant key={z} position={[minX + 0.28, 1.02, z + 0.5]} scale={0.38} />)}
      {/* bagshiin bus dahi hivs */}
      <mesh geometry={geo.plane} material={mat.rug} rotation={[-Math.PI / 2, 0, 0]} position={[layout.board.x, 0.006, minZ + 2.0]} scale={[Math.min(7, width - 4), 2.4, 1]} receiveShadow />
      <mesh geometry={geo.plane} material={mat.brass} rotation={[-Math.PI / 2, 0, 0]} position={[layout.board.x, 0.004, minZ + 2.0]} scale={[Math.min(7, width - 4) + 0.12, 2.52, 1]} />

      <Lights layout={layout} windows={windows} />
      <Dust layout={layout} />
    </group>
  )
}

function LeftWall({ layout, windows, material }: { layout: RoomLayout; windows: number[]; material: THREE.Material }) {
  const { minX, minZ, maxZ } = layout
  const { geo, mat } = shared()
  const WW = 1.5        // tsonhnii urgun
  const SILL = 1.05
  const TOP = 3.0
  const x = minX - WALL_T / 2
  const pieces: { z0: number; z1: number }[] = []
  let z = minZ - WALL_T
  for (const c of windows) {
    pieces.push({ z0: z, z1: c - WW / 2 })
    z = c + WW / 2
  }
  pieces.push({ z0: z, z1: maxZ })
  return (
    <group>
      {pieces.map((p, i) => (
        <mesh key={i} geometry={geo.box} material={material} position={[x, WALL_H / 2, (p.z0 + p.z1) / 2]} scale={[WALL_T, WALL_H, p.z1 - p.z0]} receiveShadow castShadow />
      ))}
      {windows.map((c) => (
        <group key={c}>
          <mesh geometry={geo.box} material={material} position={[x, SILL / 2, c]} scale={[WALL_T, SILL, WW]} receiveShadow castShadow />
          <mesh geometry={geo.box} material={material} position={[x, (TOP + WALL_H) / 2, c]} scale={[WALL_T, WALL_H - TOP, WW]} castShadow />
          {/* huree, tsonhnii tavtsan, zagsuur */}
          <Block size={[0.3, 0.06, WW + 0.16]} position={[minX + 0.05, SILL, c]} material="stone" />
          <Block size={[0.1, 0.08, WW + 0.1]} position={[x, TOP, c]} material="walnutDark" />
          <Block size={[0.1, TOP - SILL, 0.07]} position={[x, (TOP + SILL) / 2, c - WW / 2]} material="walnutDark" />
          <Block size={[0.1, TOP - SILL, 0.07]} position={[x, (TOP + SILL) / 2, c + WW / 2]} material="walnutDark" />
          <Block size={[0.06, TOP - SILL, 0.035]} position={[x, (TOP + SILL) / 2, c]} material="walnutDark" cast={false} />
          {[0.33, 0.66].map((t) => (
            <Block key={t} size={[0.06, 0.035, WW]} position={[x, SILL + (TOP - SILL) * t, c]} material="walnutDark" cast={false} />
          ))}
          <mesh geometry={geo.plane} material={mat.glass} rotation={[0, Math.PI / 2, 0]} position={[x, (TOP + SILL) / 2, c]} scale={[WW, TOP - SILL, 1]} />
        </group>
      ))}
    </group>
  )
}

/** Sambar: hush hureetei har nogoon sambar, deer ni angiin ner, unuudriin ognoo shohoigoor. */
function Chalkboard({ x, z, width, classLabel }: { x: number; z: number; width: number; classLabel: string }) {
  const { geo, mat } = shared()
  const H = 1.45
  const y = 1.75
  const label = useMemo(() => {
    const c = document.createElement('canvas')
    c.width = 1024
    c.height = 256
    const g = c.getContext('2d')!
    g.fillStyle = 'rgba(236,232,220,0.88)'
    g.font = '600 64px "Inter Variable", Inter, system-ui, sans-serif'
    g.textBaseline = 'middle'
    g.fillText(classLabel, 40, 80)
    const d = new Date()
    g.font = '400 44px "Inter Variable", Inter, system-ui, sans-serif'
    g.fillStyle = 'rgba(236,232,220,0.62)'
    g.fillText(`${d.getFullYear()}.${String(d.getMonth() + 1).padStart(2, '0')}.${String(d.getDate()).padStart(2, '0')}`, 40, 170)
    g.strokeStyle = 'rgba(236,232,220,0.35)'
    g.lineWidth = 4
    g.beginPath()
    g.moveTo(40, 120)
    g.lineTo(700, 120)
    g.stroke()
    const t = new THREE.CanvasTexture(c)
    t.colorSpace = THREE.SRGBColorSpace
    return t
  }, [classLabel])
  const lw = Math.min(width * 0.55, 3.6)
  return (
    <group position={[x, 0, z]}>
      <Block size={[width + 0.2, H + 0.2, 0.06]} position={[0, y, 0.04]} material="walnutDark" />
      <mesh geometry={geo.plane} material={mat.chalkboard} position={[0, y, 0.075]} scale={[width, H, 1]} receiveShadow />
      <mesh position={[-width / 2 + lw / 2 + 0.2, y + H / 2 - lw / 8 - 0.12, 0.08]} scale={[lw, lw / 4, 1]} geometry={geo.plane}>
        <meshBasicMaterial map={label} transparent toneMapped={false} />
      </mesh>
      <Block size={[width + 0.1, 0.05, 0.12]} position={[0, y - H / 2 - 0.08, 0.12]} material="walnut" />
      <Block size={[0.12, 0.03, 0.05]} position={[width * 0.3, y - H / 2 - 0.04, 0.13]} material="paper" cast={false} />
    </group>
  )
}

/** EduIsland emblem: bamboi (shield), deer ni nom ba od. Ungu: hush, guulin, nogoon. */
function Emblem({ position }: { position: [number, number, number] }) {
  const { mat } = shared()
  const geom = useMemo(() => {
    const s = new THREE.Shape()
    s.moveTo(0, 0.42)
    s.lineTo(0.34, 0.3)
    s.lineTo(0.34, 0.0)
    s.quadraticCurveTo(0.32, -0.3, 0, -0.46)
    s.quadraticCurveTo(-0.32, -0.3, -0.34, 0.0)
    s.lineTo(-0.34, 0.3)
    s.closePath()
    const outer = new THREE.ExtrudeGeometry(s, { depth: 0.04, bevelEnabled: true, bevelSize: 0.02, bevelThickness: 0.015, bevelSegments: 2 })
    const inner = new THREE.ExtrudeGeometry(s, { depth: 0.02, bevelEnabled: false })
    inner.scale(0.84, 0.84, 1)
    return { outer, inner }
  }, [])
  const teal = useMemo(() => new THREE.MeshStandardMaterial({ color: '#1f3b3a', roughness: 0.6 }), [])
  return (
    <group position={position}>
      <mesh geometry={geom.outer} material={mat.brass} castShadow />
      <mesh geometry={geom.inner} material={teal} position={[0, 0, 0.05]} />
      {/* neeltei nom */}
      <Block size={[0.17, 0.02, 0.12]} position={[-0.085, -0.12, 0.09]} rotation={[Math.PI / 2, 0.25, 0]} material="brass" />
      <Block size={[0.17, 0.02, 0.12]} position={[0.085, -0.12, 0.09]} rotation={[Math.PI / 2, -0.25, 0]} material="brass" />
      <mesh position={[0, 0.12, 0.09]} scale={0.07} material={mat.brass}>
        <octahedronGeometry args={[1, 0]} />
      </mesh>
    </group>
  )
}

function Bookshelf({ position, short = false }: { position: [number, number, number]; short?: boolean }) {
  const W = 1.4, D = 0.4
  const H = short ? 1.25 : 2.3
  const shelves = short ? 2 : 4
  const { geo } = shared()
  // nomnuud InstancedMesh-eer: neg draw call
  const books = useMemo(() => {
    let s = position[0] * 97 + (short ? 3 : 1)
    const r = () => ((s = (s * 9301 + 49297) % 233280), s / 233280)
    const out: { x: number; y: number; h: number; w: number; c: string; tilt: number }[] = []
    for (let k = 0; k < shelves; k++) {
      let x = -W / 2 + 0.08
      const y = 0.08 + k * ((H - 0.1) / shelves) + 0.02
      while (x < W / 2 - 0.12) {
        const w = 0.035 + r() * 0.04
        const h = 0.22 + r() * 0.12
        if (r() > 0.12) out.push({ x: x + w / 2, y, h, w, c: BOOK_COLORS[Math.floor(r() * BOOK_COLORS.length)]!, tilt: r() > 0.93 ? 0.25 : 0 })
        x += w + 0.004
      }
    }
    return out
  }, [position, short, shelves, H])
  const inst = useRef<THREE.InstancedMesh>(null)
  const bookMat = useMemo(() => new THREE.MeshStandardMaterial({ roughness: 0.8 }), [])
  useLayoutEffect(() => {
    {
      const m = inst.current
      if (!m) return
      const o = new THREE.Object3D()
      const c = new THREE.Color()
      books.forEach((b, i) => {
        o.position.set(b.x, b.y + b.h / 2, 0)
        o.rotation.set(0, 0, b.tilt)
        o.scale.set(b.w, b.h, D - 0.12)
        o.updateMatrix()
        m.setMatrixAt(i, o.matrix)
        m.setColorAt(i, c.set(b.c))
      })
      m.instanceMatrix.needsUpdate = true
      if (m.instanceColor) m.instanceColor.needsUpdate = true
    }
  }, [books])
  return (
    <group position={position}>
      <Block size={[W, H, 0.03]} position={[0, H / 2, -D / 2 + 0.015]} material="walnutDark" />
      <Block size={[0.05, H, D]} position={[-W / 2, H / 2, 0]} material="walnut" />
      <Block size={[0.05, H, D]} position={[W / 2, H / 2, 0]} material="walnut" />
      <Block size={[W + 0.08, 0.05, D + 0.04]} position={[0, H, 0]} material="walnut" />
      {Array.from({ length: shelves }, (_, k) => (
        <Block key={k} size={[W, 0.035, D]} position={[0, 0.06 + k * ((H - 0.1) / shelves), 0]} material="walnut" />
      ))}
      <instancedMesh ref={inst} args={[geo.box, bookMat, books.length]} castShadow receiveShadow />
      {!short && <mesh geometry={geo.sphere} position={[0.4, H + 0.17, 0]} scale={0.26} material={shared().mat.brass} castShadow />}
    </group>
  )
}

function WallClock({ position }: { position: [number, number, number] }) {
  const { geo, mat } = shared()
  const hour = useRef<THREE.Group>(null)
  const minute = useRef<THREE.Group>(null)
  useFrame(() => {
    const d = new Date()
    const m = d.getMinutes() + d.getSeconds() / 60
    const h = (d.getHours() % 12) + m / 60
    if (minute.current) minute.current.rotation.z = -(m / 60) * Math.PI * 2
    if (hour.current) hour.current.rotation.z = -(h / 12) * Math.PI * 2
  })
  return (
    <group position={position}>
      <mesh geometry={geo.cyl} material={mat.walnutDark} rotation={[Math.PI / 2, 0, 0]} scale={[0.62, 0.06, 0.62]} position={[0, 0, 0.03]} castShadow />
      <mesh geometry={geo.disc} material={mat.clockFace} scale={0.52} position={[0, 0, 0.065]} />
      {Array.from({ length: 12 }, (_, i) => {
        const a = (i / 12) * Math.PI * 2
        return <Block key={i} size={[0.012, i % 3 === 0 ? 0.05 : 0.025, 0.004]} position={[Math.sin(a) * 0.21, Math.cos(a) * 0.21, 0.068]} rotation={[0, 0, -a]} material="iron" cast={false} />
      })}
      <group ref={hour} position={[0, 0, 0.072]}>
        <Block size={[0.018, 0.12, 0.004]} position={[0, 0.05, 0]} material="iron" cast={false} />
      </group>
      <group ref={minute} position={[0, 0, 0.076]}>
        <Block size={[0.012, 0.18, 0.004]} position={[0, 0.08, 0]} material="iron" cast={false} />
      </group>
      <mesh geometry={geo.cyl8} material={mat.brass} rotation={[Math.PI / 2, 0, 0]} scale={[0.025, 0.02, 0.025]} position={[0, 0, 0.08]} />
    </group>
  )
}

/** Vaartai urgamal: navchnuud bosoo, bag zereg hazaisan. */
export function Plant({ position, scale = 1 }: { position: [number, number, number]; scale?: number }) {
  const { geo, mat } = shared()
  const leaves = useMemo(() => {
    const out: { r: [number, number, number]; s: [number, number, number]; p: [number, number, number]; dark: boolean }[] = []
    const n = 11
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2 + i * 0.4
      const tilt = 0.35 + (i % 3) * 0.18
      const len = 0.55 + (i % 4) * 0.12
      out.push({ r: [Math.cos(a) * tilt, a, Math.sin(a) * tilt], s: [0.11, len, 0.02], p: [Math.sin(a) * 0.08, 0.5 + len / 2 - 0.1, Math.cos(a) * 0.08], dark: i % 2 === 0 })
    }
    return out
  }, [])
  return (
    <group position={position} scale={scale}>
      <mesh geometry={geo.cyl} material={mat.ceramic} scale={[0.36, 0.46, 0.36]} position={[0, 0.23, 0]} castShadow receiveShadow />
      <mesh geometry={geo.cyl} material={mat.walnutDark} scale={[0.39, 0.05, 0.39]} position={[0, 0.44, 0]} castShadow />
      <mesh geometry={geo.cyl} material={mat.soil} scale={[0.32, 0.02, 0.32]} position={[0, 0.46, 0]} />
      {leaves.map((l, i) => (
        <mesh key={i} geometry={geo.sphere} material={l.dark ? mat.leafDark : mat.leaf} rotation={l.r} position={l.p} scale={l.s} castShadow />
      ))}
    </group>
  )
}

function Lights({ layout, windows }: { layout: RoomLayout; windows: number[] }) {
  const { minX, width, depth } = layout
  const sun = useRef<THREE.DirectionalLight>(null)
  const target = useMemo(() => new THREE.Object3D(), [])
  const span = Math.max(width, depth) * 0.75
  const lamps = useMemo(() => {
    const out: [number, number][] = []
    const nx = width > 14 ? 3 : 2
    const nz = depth > 14 ? 3 : 2
    for (let i = 0; i < nx; i++) for (let k = 0; k < nz; k++) out.push([layout.minX + (width / nx) * (i + 0.5), layout.minZ + (depth / nz) * (k + 0.5)])
    return out
  }, [layout.minX, layout.minZ, width, depth])
  return (
    <group>
      <hemisphereLight args={['#f4efe4', '#5a4634', 0.55]} />
      <ambientLight intensity={0.12} />
      {/* tsonhoor orj irj bui udriin gerel (zuun, deer) - neg shadow */}
      <primitive object={target} position={[0, 0, 0]} />
      <directionalLight
        ref={sun}
        position={[minX - 8, 9, (windows[0] ?? 0) + 2]}
        target={target}
        intensity={2.1}
        color="#fff1dc"
        castShadow
        shadow-mapSize={[2048, 2048]}
        shadow-bias={-0.0004}
        shadow-normalBias={0.03}
        shadow-camera-left={-span}
        shadow-camera-right={span}
        shadow-camera-top={span}
        shadow-camera-bottom={-span}
        shadow-camera-near={1}
        shadow-camera-far={45}
      />
      {/* duulgan gerel: dulaan, shadowgui */}
      {lamps.map(([x, z]) => (
        <group key={`${x}:${z}`} position={[x, WALL_H, z]}>
          <pointLight position={[0, -0.95, 0]} intensity={2.4} distance={7.5} decay={1.6} color="#ffd9aa" />
        </group>
      ))}
    </group>
  )
}

/** Tsonhnii gereld hiisej bui ulbar shoroo (subtle fantasy detail). Neg Points draw call. */
function Dust({ layout }: { layout: RoomLayout }) {
  const ref = useRef<THREE.Points>(null)
  const { positions, base } = useMemo(() => {
    const n = 140
    const p = new Float32Array(n * 3)
    for (let i = 0; i < n; i++) {
      p[i * 3] = layout.minX + 0.4 + Math.random() * 3.2
      p[i * 3 + 1] = 0.8 + Math.random() * 2.4
      p[i * 3 + 2] = layout.minZ + Math.random() * layout.depth
    }
    return { positions: p, base: p.slice() }
  }, [layout.minX, layout.minZ, layout.depth])
  useFrame(({ clock }) => {
    const g = ref.current?.geometry
    if (!g) return
    const a = g.attributes.position as THREE.BufferAttribute
    const t = clock.elapsedTime
    for (let i = 0; i < a.count; i++) {
      a.setY(i, base[i * 3 + 1]! + Math.sin(t * 0.3 + i) * 0.08)
      a.setX(i, base[i * 3]! + Math.cos(t * 0.2 + i * 1.7) * 0.06)
    }
    a.needsUpdate = true
  })
  return (
    <points ref={ref}>
      <bufferGeometry>
        <bufferAttribute attach="attributes-position" args={[positions, 3]} />
      </bufferGeometry>
      <pointsMaterial size={0.035} color="#fff4d8" transparent opacity={0.55} depthWrite={false} sizeAttenuation />
    </points>
  )
}
