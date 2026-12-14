import { describe, expect, it } from 'vitest'
import { computeLayout, fitView } from './layout'

describe('computeLayout', () => {
  it.each([1, 10, 20, 30, 50])('%i suragchid neg neg shiree, davhtsahgui', (n) => {
    const l = computeLayout(n)
    expect(l.desks).toHaveLength(n)
    const keys = new Set(l.desks.map((d) => `${d.x.toFixed(2)}:${d.z.toFixed(2)}`))
    expect(keys.size).toBe(n)
    for (const d of l.desks) {
      expect(d.x).toBeGreaterThan(l.minX + 1)
      expect(d.x).toBeLessThan(l.maxX - 1)
      expect(d.z).toBeLessThan(l.maxZ - 1)
      expect(d.z).toBeGreaterThan(l.board.z + 3)
    }
  })

  it('burtgeliin daraallaar: urd egneenees ehlene, shine suragch togsgold', () => {
    const a = computeLayout(9)
    const b = computeLayout(10)
    expect(a.desks[0]!.row).toBe(0)
    expect(b.desks[9]!.row).toBeGreaterThanOrEqual(a.desks[8]!.row)
    // umnuh suragchiin egnee/bagana uurchlugduhgui (neg bagana toond)
    for (let i = 0; i < 8; i++) expect([b.desks[i]!.row, b.desks[i]!.col]).toEqual([a.desks[i]!.row, a.desks[i]!.col])
  })

  it('uruu suragch nemegdehed tomorno', () => {
    const sizes = [1, 10, 20, 30, 50].map((n) => computeLayout(n))
    for (let i = 1; i < sizes.length; i++) {
      expect(sizes[i]!.width * sizes[i]!.depth).toBeGreaterThanOrEqual(sizes[i - 1]!.width * sizes[i - 1]!.depth)
    }
  })

  it('kamer tom angid holdono (zoom bagasna)', () => {
    const z = [1, 10, 20, 30, 50].map((n) => fitView(computeLayout(n), 1200, 800, 3.6).zoom)
    for (let i = 1; i < z.length; i++) expect(z[i]!).toBeLessThanOrEqual(z[i - 1]!)
    expect(z[4]!).toBeGreaterThan(5)
  })
})
