import type { Session } from '../api/client'

const KEY = 'eduisland.teacher.session'

export function loadSession(): Session | null {
  try {
    const raw = sessionStorage.getItem(KEY)
    if (!raw) return null
    const v = JSON.parse(raw) as Partial<Session>
    return typeof v.classCode === 'string' && typeof v.token === 'string' ? { classCode: v.classCode, token: v.token } : null
  } catch {
    return null
  }
}

export function saveSession(s: Session): void {
  try {
    sessionStorage.setItem(KEY, JSON.stringify(s))
  } catch {
    // private horim zereg: session zuvhun sanah oid uldene
  }
}

export function clearSession(): void {
  try {
    sessionStorage.removeItem(KEY)
  } catch {
    /* ignore */
  }
}
