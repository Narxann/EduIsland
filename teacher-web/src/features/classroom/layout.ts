// Angiin zohion baiguulalt: suragchiin toonoos hamaarch shiree, uruunii hemjee, kamer.
// Suragchid burtgeliin daraallaar suuna (order 1, 2, 3 ...). Shine suragch togsgold nemegdene.
// Sambar -Z tald (urd hana), suragchid sambar ruu (-Z) hardag.

export interface DeskSlot {
  index: number
  row: number
  col: number
  x: number
  z: number
}

export interface RoomLayout {
  cols: number
  rows: number
  width: number   // X
  depth: number   // Z
  minX: number
  maxX: number
  minZ: number
  maxZ: number
  desks: DeskSlot[]
  teacher: { x: number; z: number }
  board: { x: number; z: number; width: number }
}

export const PITCH_X = 2.3       // shiree hoorondyn zai (hajuu tiish)
export const PITCH_Z = 2.75       // egneenii zai (urd hoishoo)
const SIDE_MARGIN = 2.0
const FRONT_ZONE = 4.6            // sambar + bagshiin shiree
const BACK_ZONE = 2.2             // hoino taviur, urgamal
const MIN_WIDTH = 11
const MIN_DEPTH = 10

/** Neg egneend hed shiree: angiin hemjeegeer tegsh dugui helberiin zohion baiguulalt. */
export function columnsFor(n: number): number {
  if (n <= 0) return 1
  if (n <= 4) return n
  if (n <= 12) return 4
  if (n <= 20) return 5
  if (n <= 30) return 6
  if (n <= 42) return 7
  return 8
}

export function computeLayout(studentCount: number): RoomLayout {
  const n = Math.max(0, Math.floor(studentCount))
  const cols = columnsFor(n)
  const rows = Math.max(1, Math.ceil(n / cols))
  const gridW = (cols - 1) * PITCH_X
  const gridD = (rows - 1) * PITCH_Z
  const width = Math.max(MIN_WIDTH, gridW + 2 * SIDE_MARGIN + 1.4)
  const depth = Math.max(MIN_DEPTH, gridD + FRONT_ZONE + BACK_ZONE + 0.9)
  const minX = -width / 2
  const maxX = width / 2
  const minZ = -depth / 2
  const maxZ = depth / 2
  const firstRowZ = minZ + FRONT_ZONE
  const desks: DeskSlot[] = []
  for (let i = 0; i < n; i++) {
    const row = Math.floor(i / cols)
    const col = i % cols
    // suuliin egnee duuren bish bol tuvd baiguulna
    const inRow = row === rows - 1 ? n - row * cols : cols
    const rowW = (inRow - 1) * PITCH_X
    desks.push({ index: i, row, col, x: -rowW / 2 + col * PITCH_X, z: firstRowZ + row * PITCH_Z })
  }
  return {
    cols,
    rows,
    width,
    depth,
    minX,
    maxX,
    minZ,
    maxZ,
    desks,
    teacher: { x: Math.min(width / 2 - 2.6, 3.2), z: minZ + 2.2 },
    board: { x: 0, z: minZ + 0.06, width: Math.min(7.5, width - 3.5) },
  }
}

/** Izometr kamer: togtmol chigleel, zoom-iig uruund taaruulna. */
export const CAMERA_DIR = (() => {
  const az = (38 * Math.PI) / 180    // Y tenhleg toiruu
  const el = (36 * Math.PI) / 180    // hevtee-ees deesh
  return [Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el)] as const
})()

/**
 * Uruunii 8 bulangiin tsegiig kameriin havtgaid proekts hiij, haragdah hemjeeg olno.
 * Orthographic kameriin zoom = min(viewW / spanX, viewH / spanY) * (1 - padding).
 */
export function fitView(
  layout: RoomLayout,
  viewW: number,
  viewH: number,
  wallH: number,
  padding = 0.08,
): { zoom: number; target: [number, number, number] } {
  const [dx, dy, dz] = CAMERA_DIR
  // kameriin baruun vektor = up x forward,  forward = -dir
  const fx = -dx, fy = -dy, fz = -dz
  let rx = -fz, rz = fx                         // (0,1,0) x f
  const rl = Math.hypot(rx, rz)
  rx /= rl
  rz /= rl
  // deesh vektor = f x r
  const ux = fy * rz - fz * 0
  const uy = fz * rx - fx * rz
  const uz = fx * 0 - fy * rx
  let minU = Infinity, maxU = -Infinity, minV = Infinity, maxV = -Infinity
  for (const x of [layout.minX, layout.maxX])
    for (const y of [0, wallH])
      for (const z of [layout.minZ, layout.maxZ]) {
        const u = x * rx + z * rz
        const v = x * ux + y * uy + z * uz
        minU = Math.min(minU, u)
        maxU = Math.max(maxU, u)
        minV = Math.min(minV, v)
        maxV = Math.max(maxV, v)
      }
  const spanU = maxU - minU
  const spanV = maxV - minV
  const mu = (minU + maxU) / 2
  const mv = (minV + maxV) / 2
  // haragdah tuviig delgetsiin tuvd: target = mu * r + mv * u
  const target: [number, number, number] = [mu * rx + mv * ux, mv * uy, mu * rz + mv * uz]
  return { zoom: Math.min(viewW / spanU, viewH / spanV) * (1 - padding), target }
}
