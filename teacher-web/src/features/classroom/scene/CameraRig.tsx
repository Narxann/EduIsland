// Izometr orthographic kamer: chiglel togtmol (ergehgui). Suragchiin too, delgetsiin hemjeenees
// hamaarch zoom avtomataar taarna. Bagsh wheel-eer oiruulj/holduulj, chirj hudulguulj bolno; "Fit" tovch butsaana.
import { useFrame, useThree } from '@react-three/fiber'
import { useEffect, useMemo, useRef } from 'react'
import * as THREE from 'three'
import { CAMERA_DIR, fitView, type RoomLayout } from '../layout'
import { WALL_H } from './Room'

export type Lod = 'full' | 'compact' | 'mini' | 'dot'

export function lodFor(zoom: number): Lod {
  if (zoom >= 66) return 'full'
  if (zoom >= 42) return 'compact'
  if (zoom >= 27) return 'mini'
  return 'dot'
}

export interface RigApi {
  fit: () => void
}

interface Props {
  layout: RoomLayout
  /** baruun panel neeltei bol haragdah talbai jijigerne */
  rightInset: number
  bottomInset: number
  onLod: (l: Lod) => void
  apiRef: React.MutableRefObject<RigApi | null>
  dragging: React.MutableRefObject<boolean>
}

const DIST = 60

export function CameraRig({ layout, rightInset, bottomInset, onLod, apiRef, dragging }: Props) {
  const { camera, size, gl, invalidate } = useThree()
  const cam = camera as THREE.OrthographicCamera
  const user = useRef({ zoom: 1, panX: 0, panY: 0 })
  const lodRef = useRef<Lod | null>(null)
  const dir = useMemo(() => new THREE.Vector3(...CAMERA_DIR).normalize(), [])
  const basis = useMemo(() => {
    const f = dir.clone().negate()
    const r = new THREE.Vector3().crossVectors(f, new THREE.Vector3(0, 1, 0)).normalize()
    const u = new THREE.Vector3().crossVectors(r, f).normalize()
    return { r, u }
  }, [dir])

  const fit = useMemo(() => {
    const vw = Math.max(200, size.width - rightInset)
    const vh = Math.max(200, size.height - bottomInset - 64)
    const v = fitView(layout, vw, vh, WALL_H, 0.06)
    // panel neeltei uyed haragdah tuviig zuun tiish shiljuulne
    const shiftPx = rightInset / 2
    const shiftUp = (bottomInset - 64) / 2
    const t = new THREE.Vector3(...v.target)
      .addScaledVector(basis.r, shiftPx / v.zoom)
      .addScaledVector(basis.u, -shiftUp / v.zoom)
    return { zoom: v.zoom, target: t }
  }, [layout, size.width, size.height, rightInset, bottomInset, basis])

  useEffect(() => {
    apiRef.current = {
      fit: () => {
        user.current = { zoom: 1, panX: 0, panY: 0 }
        invalidate()
      },
    }
  }, [apiRef, invalidate])

  // suragchiin too uurchlugduhud ehnii baidald
  useEffect(() => {
    user.current = { zoom: 1, panX: 0, panY: 0 }
  }, [layout.cols, layout.rows])

  useEffect(() => {
    const el = gl.domElement
    const onWheel = (e: WheelEvent) => {
      e.preventDefault()
      const k = Math.exp(-e.deltaY * 0.0015)
      user.current.zoom = THREE.MathUtils.clamp(user.current.zoom * k, 0.7, 3.5)
    }
    let down: { x: number; y: number; px: number; py: number } | null = null
    const onDown = (e: PointerEvent) => {
      if (e.button !== 0 && e.button !== 1 && e.button !== 2) return
      down = { x: e.clientX, y: e.clientY, px: user.current.panX, py: user.current.panY }
      dragging.current = false
    }
    const onMove = (e: PointerEvent) => {
      if (!down) return
      const dx = e.clientX - down.x
      const dy = e.clientY - down.y
      if (!dragging.current && Math.hypot(dx, dy) > 6) {
        dragging.current = true
        el.style.cursor = 'grabbing'
      }
      if (dragging.current) {
        const z = cam.zoom
        user.current.panX = down.px - dx / z
        user.current.panY = down.py + dy / z
      }
    }
    const onUp = () => {
      down = null
      el.style.cursor = ''
      // click event-ees hoino tseverne
      window.setTimeout(() => (dragging.current = false), 0)
    }
    const onCtx = (e: Event) => e.preventDefault()
    el.addEventListener('wheel', onWheel, { passive: false })
    el.addEventListener('pointerdown', onDown)
    window.addEventListener('pointermove', onMove)
    window.addEventListener('pointerup', onUp)
    el.addEventListener('contextmenu', onCtx)
    return () => {
      el.removeEventListener('wheel', onWheel)
      el.removeEventListener('pointerdown', onDown)
      window.removeEventListener('pointermove', onMove)
      window.removeEventListener('pointerup', onUp)
      el.removeEventListener('contextmenu', onCtx)
    }
  }, [gl, cam, dragging])

  const cur = useRef<{ zoom: number; target: THREE.Vector3 } | null>(null)
  useFrame((_, dt) => {
    const goalZoom = fit.zoom * user.current.zoom
    const goalTarget = fit.target.clone().addScaledVector(basis.r, user.current.panX).addScaledVector(basis.u, user.current.panY)
    if (!cur.current) cur.current = { zoom: goalZoom, target: goalTarget.clone() }
    const k = 1 - Math.exp(-dt * 8)
    cur.current.zoom += (goalZoom - cur.current.zoom) * k
    cur.current.target.lerp(goalTarget, k)
    cam.zoom = cur.current.zoom
    cam.position.copy(cur.current.target).addScaledVector(dir, DIST)
    cam.up.set(0, 1, 0)
    cam.lookAt(cur.current.target)
    cam.near = 0.1
    cam.far = 200
    cam.updateProjectionMatrix()
    const l = lodFor(cam.zoom)
    if (l !== lodRef.current) {
      lodRef.current = l
      onLod(l)
    }
  })
  return null
}
