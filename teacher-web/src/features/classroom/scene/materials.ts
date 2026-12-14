// Huvaaltsdag material, texture (neg udaa uusgene). Gadnii asset tataagui: canvas deer procedural-aar zurna.
// Tuhain PBR material-uud: MeshStandardMaterial (roughness/metalness), sRGB ungu.
import * as THREE from 'three'

function canvas(w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const c = document.createElement('canvas')
  c.width = w
  c.height = h
  const g = c.getContext('2d')
  if (!g) throw new Error('2D canvas unavailable')
  return [c, g]
}

function rand(seed: number) {
  let s = seed >>> 0
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0
    return s / 2 ** 32
  }
}

function tex(c: HTMLCanvasElement, repeat: [number, number] = [1, 1], color = true): THREE.CanvasTexture {
  const t = new THREE.CanvasTexture(c)
  t.wrapS = t.wrapT = THREE.RepeatWrapping
  t.repeat.set(repeat[0], repeat[1])
  t.anisotropy = 8
  if (color) t.colorSpace = THREE.SRGBColorSpace
  return t
}

/** Mod (hush) shal: urt havtan, ungunii jijig yalgaa, mod shirhegiin zuraas. */
function oakPlanks(): { map: THREE.CanvasTexture; rough: THREE.CanvasTexture } {
  const W = 1024, H = 1024
  const [c, g] = canvas(W, H)
  const [rc, rg] = canvas(W, H)
  const r = rand(7)
  const rows = 8
  const ph = H / rows
  for (let y = 0; y < rows; y++) {
    let x = -r() * 400
    while (x < W) {
      const len = 300 + r() * 320
      const l = 55 + r() * 5
      const hue = 30 + r() * 6
      g.fillStyle = `hsl(${hue} 30% ${l}%)`
      g.fillRect(x, y * ph, len, ph)
      // mod shirheg
      for (let k = 0; k < 26; k++) {
        g.strokeStyle = `hsla(${hue - 4} 40% ${l - 10 - r() * 8}% / ${0.08 + r() * 0.12})`
        g.lineWidth = 1 + r() * 1.6
        g.beginPath()
        const yy = y * ph + r() * ph
        g.moveTo(x, yy)
        g.bezierCurveTo(x + len * 0.3, yy + (r() - 0.5) * 8, x + len * 0.7, yy + (r() - 0.5) * 8, x + len, yy + (r() - 0.5) * 4)
        g.stroke()
      }
      rg.fillStyle = `rgb(${150 + r() * 40},${150 + r() * 40},${150 + r() * 40})`
      rg.fillRect(x, y * ph, len, ph)
      // havtangiin zaag
      g.fillStyle = 'rgba(40,24,12,0.55)'
      g.fillRect(x, y * ph, 2, ph)
      rg.fillStyle = 'rgb(235,235,235)'
      rg.fillRect(x, y * ph, 2, ph)
      x += len
    }
    g.fillStyle = 'rgba(40,24,12,0.6)'
    g.fillRect(0, y * ph, W, 2)
    rg.fillStyle = 'rgb(235,235,235)'
    rg.fillRect(0, y * ph, W, 2)
  }
  return { map: tex(c), rough: tex(rc, [1, 1], false) }
}

/** Shohoi (plaster) hana: busag noise. */
function plaster(base: string, seed: number): THREE.CanvasTexture {
  const W = 512
  const [c, g] = canvas(W, W)
  g.fillStyle = base
  g.fillRect(0, 0, W, W)
  const r = rand(seed)
  for (let i = 0; i < 2600; i++) {
    const a = 0.025 + r() * 0.035
    g.fillStyle = r() < 0.5 ? `rgba(255,255,255,${a})` : `rgba(60,45,30,${a})`
    const s = 2 + r() * 14
    g.beginPath()
    g.arc(r() * W, r() * W, s, 0, Math.PI * 2)
    g.fill()
  }
  return tex(c)
}

/** Har nogoon sambar (chalkboard): baga zereg archsan shohoin mur. */
function chalkboard(): THREE.CanvasTexture {
  const [c, g] = canvas(1024, 512)
  const grd = g.createLinearGradient(0, 0, 1024, 512)
  grd.addColorStop(0, '#213a33')
  grd.addColorStop(1, '#1b302b')
  g.fillStyle = grd
  g.fillRect(0, 0, 1024, 512)
  const r = rand(3)
  for (let i = 0; i < 90; i++) {
    g.strokeStyle = `rgba(230,235,225,${0.015 + r() * 0.03})`
    g.lineWidth = 8 + r() * 30
    g.beginPath()
    const x = r() * 1024, y = r() * 512
    g.moveTo(x, y)
    g.quadraticCurveTo(x + 80, y + (r() - 0.5) * 60, x + 160 + r() * 120, y + (r() - 0.5) * 40)
    g.stroke()
  }
  return tex(c)
}

/** Nomiin nuruunii ungu (taviur deer). */
export const BOOK_COLORS = ['#6b2d2b', '#2f4a3c', '#26384f', '#7a5a2e', '#4b3a5c', '#8c7a5a', '#3b2a22', '#5a6a6a']

let cache: ReturnType<typeof build> | null = null

function build() {
  const oak = oakPlanks()
  oak.map.repeat.set(3, 3)
  oak.rough.repeat.set(3, 3)
  const wall = plaster('#e9e2d3', 11)
  wall.repeat.set(3, 1)
  const mat = {
    floor: new THREE.MeshStandardMaterial({ map: oak.map, roughnessMap: oak.rough, roughness: 0.75, metalness: 0 }),
    wall: new THREE.MeshStandardMaterial({ map: wall, roughness: 0.95 }),
    walnut: new THREE.MeshStandardMaterial({ color: '#5a3a25', roughness: 0.55 }),
    walnutDark: new THREE.MeshStandardMaterial({ color: '#3d271a', roughness: 0.6 }),
    oakLight: new THREE.MeshStandardMaterial({ color: '#b58a5a', roughness: 0.6 }),
    deskTop: new THREE.MeshStandardMaterial({ color: '#9b6f45', roughness: 0.45 }),
    stone: new THREE.MeshStandardMaterial({ color: '#8d8679', roughness: 0.9 }),
    brass: new THREE.MeshStandardMaterial({ color: '#b8924f', roughness: 0.32, metalness: 0.85 }),
    iron: new THREE.MeshStandardMaterial({ color: '#2b2d30', roughness: 0.45, metalness: 0.7 }),
    glass: new THREE.MeshPhysicalMaterial({ color: '#cfe3ea', roughness: 0.05, transmission: 0, transparent: true, opacity: 0.28, metalness: 0 }),
    chalkboard: new THREE.MeshStandardMaterial({ map: chalkboard(), roughness: 0.9 }),
    fabric: new THREE.MeshStandardMaterial({ color: '#6e2f2f', roughness: 0.95 }),
    rug: new THREE.MeshStandardMaterial({ color: '#4a3b55', roughness: 1 }),
    leaf: new THREE.MeshStandardMaterial({ color: '#4f6b3a', roughness: 0.8 }),
    leafDark: new THREE.MeshStandardMaterial({ color: '#34502c', roughness: 0.85 }),
    ceramic: new THREE.MeshStandardMaterial({ color: '#c9b9a0', roughness: 0.5 }),
    soil: new THREE.MeshStandardMaterial({ color: '#3a2a1e', roughness: 1 }),
    paper: new THREE.MeshStandardMaterial({ color: '#efe6d2', roughness: 0.9 }),
    clockFace: new THREE.MeshStandardMaterial({ color: '#f3ecdc', roughness: 0.6 }),
    // songogdson shiree: ulbar altan gerel (heterhii gerelgui)
    select: new THREE.MeshBasicMaterial({ color: '#d9b25f', transparent: true, opacity: 0.55, depthWrite: false }),
    hover: new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.22, depthWrite: false }),
    magic: new THREE.MeshStandardMaterial({ color: '#9fd3e6', emissive: '#6fb6d6', emissiveIntensity: 0.6, roughness: 0.2 }),
  }
  const geo = {
    box: new THREE.BoxGeometry(1, 1, 1),
    cyl: new THREE.CylinderGeometry(0.5, 0.5, 1, 16),
    cyl8: new THREE.CylinderGeometry(0.5, 0.5, 1, 8),
    sphere: new THREE.SphereGeometry(0.5, 16, 12),
    plane: new THREE.PlaneGeometry(1, 1),
    ring: new THREE.RingGeometry(0.62, 0.7, 48),
    disc: new THREE.CircleGeometry(0.5, 40),
  }
  return { mat, geo }
}

/** Buh component neg material, geometry-g huvaaltsana (draw call ba sanah oi hemnene). */
export function shared() {
  if (!cache) cache = build()
  return cache
}
