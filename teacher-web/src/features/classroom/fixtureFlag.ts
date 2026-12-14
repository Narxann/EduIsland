// ?fixture=N zuvhun DEV horimd. Production build-d fixture kod ogt orohgui (dynamic import, dead branch).
export const FIXTURE_SIZES = [1, 10, 20, 30, 50] as const

export function fixtureSize(): number | null {
  if (!import.meta.env.DEV) return null
  const v = new URLSearchParams(window.location.search).get('fixture')
  if (!v) return null
  const n = Number(v)
  return Number.isInteger(n) && n >= 0 && n <= 80 ? n : null
}

