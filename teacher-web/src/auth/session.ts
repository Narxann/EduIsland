import type { Account, Session } from '../api/client'

const KEY = 'eduisland.teacher.session'
const ACC = 'eduisland.teacher.account'

// Token-iig zuvhun sessionStorage-d hadgalna (tab haahad ustana).
function read<T>(k: string): T | null {
  try {
    const raw = sessionStorage.getItem(k)
    return raw ? (JSON.parse(raw) as T) : null
  } catch {
    return null
  }
}

function write(k: string, v: unknown): void {
  try {
    if (v == null) sessionStorage.removeItem(k)
    else sessionStorage.setItem(k, JSON.stringify(v))
  } catch {
    // private horim: zuvhun sanah oid
  }
}

export function loadSession(): Session | null {
  const v = read<Partial<Session>>(KEY)
  return v && typeof v.classCode === 'string' && typeof v.token === 'string'
    ? { classCode: v.classCode, token: v.token, mode: v.mode === 'account' ? 'account' : 'legacy' }
    : null
}

export function saveSession(s: Session | null): void {
  write(KEY, s)
}

export function loadAccount(): Account | null {
  const a = read<Account>(ACC)
  return a && typeof a.token === 'string' && a.user && Array.isArray(a.classes) ? a : null
}

export function saveAccount(a: Account | null): void {
  write(ACC, a)
}

export function clearSession(): void {
  write(KEY, null)
  write(ACC, null)
}
