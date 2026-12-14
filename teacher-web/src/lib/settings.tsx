import { createContext, useContext, useEffect, useState, type ReactNode } from 'react'

export interface Settings {
  showTeacher: boolean
  animateAvatars: boolean
}

const KEY = 'eduisland.teacher.settings'
const DEFAULTS: Settings = { showTeacher: true, animateAvatars: true }

function load(): Settings {
  try {
    const v = JSON.parse(localStorage.getItem(KEY) ?? '{}') as Partial<Settings>
    return {
      showTeacher: typeof v.showTeacher === 'boolean' ? v.showTeacher : DEFAULTS.showTeacher,
      animateAvatars: typeof v.animateAvatars === 'boolean' ? v.animateAvatars : DEFAULTS.animateAvatars,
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

export function useSettings() {
  const v = useContext(Ctx)
  if (!v) throw new Error('SettingsProvider missing')
  return v
}
