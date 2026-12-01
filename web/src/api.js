// Backend-tei harilcah heseg. Token-iig zuvhun sessionStorage-d hadgalna (tab haahad ustana).
const API = import.meta.env.VITE_API_URL || 'http://127.0.0.1:8000'

async function call(path, { method = 'GET', body, token } = {}) {
  const res = await fetch(API + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  })
  const data = await res.json().catch(() => ({}))
  if (!res.ok) throw new Error(data.detail || `Алдаа (${res.status})`)
  return data
}

export const createClass = (form) => call('/teacher/classes', { method: 'POST', body: form })
export const getSummary = (code, token) => call(`/teacher/classes/${encodeURIComponent(code)}/summary`, { token })
export const getAiReport = (code, token) => call(`/teacher/classes/${encodeURIComponent(code)}/ai-report`, { method: 'POST', token })
