import { AdaptiveDpr, PerformanceMonitor } from '@react-three/drei'
import { Canvas, useThree } from '@react-three/fiber'
import { Suspense, useEffect, useMemo, useRef, useState } from 'react'
import * as THREE from 'three'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import type { ClassroomStudent } from '../../../api/types'
import { computeLayout } from '../layout'
import { CameraRig, type Lod, type RigApi } from './CameraRig'
import { TeacherDesk } from './Furniture'
import { MageAvatar } from './MageAvatar'
import { PerfProbe } from './PerfProbe'
import { Room } from './Room'
import { FurnitureInstances } from './FurnitureInstances'
import { CHAIR_Z, StudentSeat } from './StudentSeat'

interface Props {
  students: ClassroomStudent[]
  classLabel: string
  selected: ReadonlySet<string>
  focused: string | null
  showTeacher: boolean
  animate: boolean
  rightInset: number
  bottomInset: number
  onToggle: (code: string) => void
  onEmpty: () => void
  rigApi: React.MutableRefObject<RigApi | null>
}

/** Bodit tusgal: three-iin RoomEnvironment (gadnaas HDR tatahgui). */
function Env() {
  const { gl, scene } = useThree()
  useEffect(() => {
    const pm = new THREE.PMREMGenerator(gl)
    const env = pm.fromScene(new RoomEnvironment(), 0.04).texture
    scene.environment = env
    scene.environmentIntensity = 0.35
    return () => {
      scene.environment = null
      env.dispose()
      pm.dispose()
    }
  }, [gl, scene])
  return null
}

export function ClassroomScene(p: Props) {
  const layout = useMemo(() => computeLayout(p.students.length), [p.students.length])
  const [lod, setLod] = useState<Lod>('full')
  const dragging = useRef(false)
  const [dpr, setDpr] = useState(1.5)

  return (
    <Canvas
      className="classroom-canvas"
      orthographic
      shadows="soft"
      dpr={dpr}
      camera={{ zoom: 40, position: [30, 30, 30], near: 0.1, far: 200 }}
      gl={{ antialias: true, toneMapping: THREE.ACESFilmicToneMapping, toneMappingExposure: 1.05, powerPreference: 'high-performance' }}
      onPointerMissed={(e) => {
        if (dragging.current || e.button !== 0) return
        p.onEmpty()
      }}
      data-testid="classroom-canvas"
    >
      <color attach="background" args={['#e7e1d6']} />
      <PerformanceMonitor onDecline={() => setDpr(1)} onIncline={() => setDpr(1.5)} />
      <AdaptiveDpr pixelated={false} />
      <Env />
      {import.meta.env.DEV && <PerfProbe />}
      <CameraRig layout={layout} rightInset={p.rightInset} bottomInset={p.bottomInset} onLod={setLod} apiRef={p.rigApi} dragging={dragging} />
      <Room layout={layout} classLabel={p.classLabel} />
      <group position={[layout.teacher.x, 0, layout.teacher.z]}>
        <TeacherDesk />
      </group>
      {p.showTeacher && (
        <group position={[layout.teacher.x - 0.3, 0, layout.teacher.z - 0.85]} rotation={[0, 0.35, 0]}>
          <Suspense fallback={null}>
            <MageAvatar pose="stand" teacher animate={p.animate} />
          </Suspense>
        </group>
      )}
      <FurnitureInstances slots={layout.desks} chairZ={CHAIR_Z} />
      {layout.desks.map((slot) => {
        const s = p.students[slot.index]!
        return (
          <StudentSeat
            key={s.student_code}
            slot={slot}
            student={s}
            selected={p.selected.has(s.student_code)}
            focused={p.focused === s.student_code}
            lod={lod}
            animate={p.animate}
            castShadow={p.students.length <= 30}
            dragging={dragging}
            onToggle={p.onToggle}
          />
        )
      })}
    </Canvas>
  )
}
