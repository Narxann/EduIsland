// Togloomiin Mage dur (KayKit Adventurers, CC0) - togloomtoi ijil model, texture, material.
// Model public/models/mage.glb: game/assets/.../Mage.glb-ees animation-iig n tsuuluulj hiisen (tools/prepare-avatar.mjs).
import { useAnimations, useGLTF } from '@react-three/drei'
import { useEffect, useMemo, useRef } from 'react'
import * as THREE from 'three'
import { clone as skeletonClone } from 'three/examples/jsm/utils/SkeletonUtils.js'

export const MAGE_URL = '/models/mage.glb'
export const AVATAR_SCALE = 0.56

// Togloom deer (char_preview.gd) ch zevseg, nom zereg prop-iig nuudag. Angid buh prop nuugdana.
const PROPS = ['Spellbook', 'Spellbook_open', '1H_Wand', '2H_Staff']

export type MagePose = 'sit' | 'stand'

interface Props {
  pose: MagePose
  /** bagshiin dur: malgai, nomrogiig togloomiin apply_tints shig budna, neeltei nom barina */
  teacher?: boolean
  animate?: boolean
  phase?: number
  castShadow?: boolean
}

const TEACHER_TINT = { hat: '#6f8fb3', cape: '#6f8fb3' }

export function MageAvatar({ pose, teacher = false, animate = true, phase = 0, castShadow = true }: Props) {
  const gltf = useGLTF(MAGE_URL)
  const group = useRef<THREE.Group>(null)
  const scene = useMemo(() => {
    const s = skeletonClone(gltf.scene)
    s.traverse((o) => {
      if ((o as THREE.Mesh).isMesh) {
        const m = o as THREE.Mesh
        m.castShadow = castShadow
        m.receiveShadow = false
        m.frustumCulled = false   // skinned mesh-iin bounding box animation-tai taarahgui
        if (PROPS.includes(m.name) || PROPS.includes(m.parent?.name ?? '')) {
          m.visible = teacher && (m.name === 'Spellbook_open' || m.parent?.name === 'Spellbook_open')
        }
        if (teacher && (m.name.endsWith('_Hat') || m.name.endsWith('_Cape'))) {
          const base = m.material as THREE.MeshStandardMaterial
          const tinted = base.clone()
          tinted.color = new THREE.Color(m.name.endsWith('_Hat') ? TEACHER_TINT.hat : TEACHER_TINT.cape).multiply(new THREE.Color('#ffffff'))
          m.material = tinted
        }
      }
    })
    return s
  }, [gltf.scene, teacher, castShadow])
  const { actions } = useAnimations(gltf.animations, group)

  useEffect(() => {
    const name = pose === 'sit' ? (animate ? 'Sit_Chair_Idle' : 'Sit_Chair_Pose') : animate ? 'Idle' : 'Idle'
    const a = actions[name]
    if (!a) return
    a.reset().play()
    a.time = (phase % 1) * a.getClip().duration
    if (!animate) {
      a.paused = true
    }
    return () => {
      a.stop()
    }
  }, [actions, pose, animate, phase])

  return (
    <group ref={group} scale={AVATAR_SCALE} dispose={null}>
      <primitive object={scene} />
    </group>
  )
}

useGLTF.preload(MAGE_URL)
