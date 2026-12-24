import { createContext, useContext, useEffect, useState, type ReactNode } from 'react'

export type Home = 'classroom' | 'dashboard'

export interface Settings {
  showTeacher: boolean
  animateAvatars: boolean
  /** nevtersnii daraa neegdeh huudas (huuchin komp'yuter deer 3D angi udaan) */
  home: Home
}

const KEY = 'eduisland.teacher.settings'
const DEFAULTS: Settings = { showTeacher: true, animateAvatars: true, home: 'classroom' }

function load(): Settings {
  try {
    const v = JSON.parse(localStorage.getItem(KEY) ?? '{}') as Partial<Settings>
    return {
      showTeacher: typeof v.showTeacher === 'boolean' ? v.showTeacher : DEFAULTS.showTeacher,
      animateAvatars: typeof v.animateAvatars === 'boolean' ? v.animateAvatars : DEFAULTS.animateAvatars,
      home: v.home === 'dashboard' ? 'dashboard' : DEFAULTS.home,
    }
  } catch {
    return DEFAULTS
  }
}

const Ctx = createContext<{ settings: Settings; update: (p: Partial<Settings>) => void } | null>(null)

export function SettingsProvider({ children }: { children: ReactNode }) {
  const [settings, setSettings] = useState<Settings>(load)
  useEffect(() => {
    try {
      localStorage.setItem(KEY, JSON.stringify(settings))
    } catch {
      /* hadgalah bolomjgui bol zuvhun ene tab-d */
    }
  }, [settings])
  return <Ctx.Provider value={{ settings, update: (p) => setSettings((s) => ({ ...s, ...p })) }}>{children}</Ctx.Provider>
}

/** Provider-ees gadna (nav.ts) nvvr huudsyg unshina */
export function loadHome(): Home {
  return load().home
}

export function useSettings() {
  const v = useContext(Ctx)
  if (!v) throw new Error('SettingsProvider missing')
  return v
}
