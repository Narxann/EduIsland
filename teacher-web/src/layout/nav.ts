import { loadHome } from '../lib/settings'

export type Route = 'classroom' | 'dashboard' | 'assignments' | 'lessons' | 'progress' | 'ai' | 'settings'

export const NAV: { id: Route; label: string; phase?: number; icon: string }[] = [
  { id: 'classroom', label: 'Виртуал анги', icon: 'M3 17V8l7-5 7 5v9M7 17v-5h6v5' },
  { id: 'dashboard', label: 'Хянах самбар', icon: 'M3 3h6v6H3zM11 3h6v4h-6zM11 9h6v8h-6zM3 11h6v6H3z' },
  { id: 'assignments', label: 'Даалгавар', icon: 'M6 3h8l2 2v12H4V3zM7 8h6M7 11h6M7 14h4' },
  { id: 'lessons', label: 'Ээлжит хичээл', icon: 'M4 3h9l3 3v11H4zM7 8h6M7 11h6M7 14h3M13 3v3h3' },
  { id: 'progress', label: 'Сурагчийн ахиц', icon: 'M3 16l4-5 3 3 6-8M13 6h3v3' },
  { id: 'ai', label: 'AI туслах', icon: 'M10 2l1.6 4.4L16 8l-4.4 1.6L10 14l-1.6-4.4L4 8l4.4-1.6zM15 13l.8 2.2 2.2.8-2.2.8L15 19l-.8-2.2-2.2-.8 2.2-.8z' },
  { id: 'settings', label: 'Тохиргоо', icon: 'M10 7a3 3 0 110 6 3 3 0 010-6zM10 1.5v2.5M10 16v2.5M1.5 10H4M16 10h2.5M4 4l1.8 1.8M14.2 14.2L16 16M4 16l1.8-1.8M14.2 5.8L16 4' },
]

export function routeFromHash(): Route {
  const h = window.location.hash.replace(/^#\/?/, '') as Route
  return NAV.some((n) => n.id === h) ? h : loadHome()
}
