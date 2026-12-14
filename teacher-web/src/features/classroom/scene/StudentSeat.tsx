// Neg suragchiin bair: shiree + sandal + Mage dur + medeelliin kart + songolt.
import { Html } from '@react-three/drei'
import type { ThreeEvent } from '@react-three/fiber'
import { memo, Suspense, useState } from 'react'
import type { ClassroomStudent } from '../../../api/types'
import type { DeskSlot } from '../layout'
import { DeskCard } from '../panel/DeskCard'
import type { Lod } from './CameraRig'
import { CHAIR, DESK } from './Furniture'
import { MageAvatar } from './MageAvatar'
import { shared } from './materials'

interface Props {
  slot: DeskSlot
  student: ClassroomStudent
  selected: boolean
  focused: boolean
  lod: Lod
  animate: boolean
  castShadow: boolean
  dragging: React.MutableRefObject<boolean>
  onToggle: (code: string) => void
}

export const CHAIR_Z = DESK.d / 2 + 0.3
/** Sit_Chair animation-ii hip-iin undur sandaltai taaruulah zai (screenshot-oor shalgaj taaruulsan) */
export const SIT_OFFSET = { y: 0.0, z: 0.06 }

function StudentSeatImpl({ slot, student, selected, focused, lod, animate, castShadow, dragging, onToggle }: Props) {
  const [hover, setHover] = useState(false)
  const { geo, mat } = shared()
  const click = (e: ThreeEvent<MouseEvent>) => {
    e.stopPropagation()
    if (dragging.current) return
    onToggle(student.student_code)
  }
  return (
    <group position={[slot.x, 0, slot.z]}>
      <group
        onClick={click}
        onPointerOver={(e) => {
          e.stopPropagation()
          setHover(true)
          document.body.style.cursor = 'pointer'
        }}
        onPointerOut={() => {
          setHover(false)
          document.body.style.cursor = ''
        }}
      >
        {/* songolt / hover: shal deerh ulbar talbai (desk + sandal) */}
        {(selected || hover) && (
          <mesh
            geometry={geo.plane}
            material={selected ? mat.select : mat.hover}
            rotation={[-Math.PI / 2, 0, 0]}
            position={[0, 0.012, 0.32]}
            scale={[DESK.w + 0.5, DESK.d + CHAIR.d + 0.75, 1]}
            renderOrder={1}
          />
        )}
        <group position={[0, SIT_OFFSET.y, CHAIR_Z + SIT_OFFSET.z]} rotation={[0, Math.PI, 0]}>
          <Suspense fallback={null}>
            <MageAvatar pose="sit" animate={animate} phase={slot.index * 0.137} castShadow={castShadow} />
          </Suspense>
        </group>
        {/* click talbai (uzegdehgui): shiree, sandal, dur bugdiig hamarna */}
        <mesh geometry={geo.box} position={[0, 0.8, 0.3]} scale={[DESK.w + 0.2, 1.6, DESK.d + CHAIR.d + 0.5]} visible={false} />
      </group>
      <Html position={[0, 1.72, CHAIR_Z]} zIndexRange={[focused ? 40 : selected || hover ? 30 : 10, 0]} style={{ pointerEvents: 'none' }}>
        <DeskCard
          student={student}
          selected={selected}
          focused={focused}
          lod={selected || hover ? 'full' : lod}
          onClick={() => onToggle(student.student_code)}
          onHover={setHover}
        />
      </Html>
    </group>
  )
}

export const StudentSeat = memo(StudentSeatImpl)
