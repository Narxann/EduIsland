// Zuvhun hugjuulelt (DEV): draw call, gurvaljin, frame hugatsaag window.__classroomStats-d gargana.
// Browser test, guitsetgeliin hemjilted ashiglana. Production build-d render hiigdehgui.
import { useFrame, useThree } from '@react-three/fiber'
import { useRef } from 'react'

declare global {
  interface Window {
    __classroomStats?: { calls: number; triangles: number; geometries: number; textures: number; fps: number; frameMs: number }
  }
}

export function PerfProbe() {
  const gl = useThree((s) => s.gl)
  const acc = useRef({ n: 0, t: 0, last: performance.now() })
  useFrame(() => {
    const now = performance.now()
    const a = acc.current
    a.n += 1
    a.t += now - a.last
    a.last = now
    if (a.t >= 1000) {
      const i = gl.info
      window.__classroomStats = {
        calls: i.render.calls,
        triangles: i.render.triangles,
        geometries: i.memory.geometries,
        textures: i.memory.textures,
        fps: Math.round((a.n * 1000) / a.t),
        frameMs: Math.round((a.t / a.n) * 10) / 10,
      }
      a.n = 0
      a.t = 0
    }
  })
  return null
}
