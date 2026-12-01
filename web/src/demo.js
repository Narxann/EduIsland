// Backend ajillaagui uyed (CP2 demo, dizain shalgah) haruulah zohiomol angi.
// Buh ner zohiomol. Bodit suragchiin medeelel ashiglahgui.
const NAMES = ['Од', 'Тэмүүлэн', 'Сарнай', 'Билгүүн', 'Ану', 'Мишээл', 'Хулан', 'Эрдэнэ', 'Нараа', 'Бат',
  'Солонго', 'Төгс', 'Гэрэл', 'Сүх', 'Ундрах', 'Тэнгис', 'Номин', 'Отгон', 'Дөлгөөн', 'Цэлмэг',
  'Ариун', 'Мөнх', 'Анар', 'Жавхлан']

function rnd(seed) {
  let s = seed
  return () => (s = (s * 16807) % 2147483647) / 2147483647
}

export function demoSummary() {
  const r = rnd(7)
  const students = NAMES.map((n, i) => {
    const attempts = i % 9 === 8 ? 0 : 8 + Math.floor(r() * 60)
    const acc = attempts ? Math.round((0.35 + r() * 0.55) * 1000) / 1000 : 0
    const p = attempts ? Math.round((acc * 0.8 + r() * 0.2) * 1000) / 1000 : 0
    const help = attempts && r() < 0.15
    const ml = attempts < 10 ? 'unknown' : acc < 0.5 ? 'red' : acc < 0.75 ? 'yellow' : 'green'
    const today = attempts ? Math.round(300 + r() * 2400) : 0
    return {
      total_sec: attempts * 45,
      today_sec: today,
      last_active: attempts ? Date.now() / 1000 - Math.round(r() * 7200) : null,
      where: attempts ? { subject: ['physics', 'math', 'chemistry', 'informatics'][i % 4], chapter: 1 + (i % 3), room: 1 + (i % 4) } : null,
      rooms_played: attempts ? 1 + (i % 9) : 0,
      avatar: { skin: i % 4, hair: i % 4, hair_col: i % 5, shirt: ['#2f6fde', '#c2378a', '#2c8a4f', '#e07a1f', '#7b52c7', '#0f8b8d'][i % 6], wear: i % 5 === 0 ? { body: 'lab_coat', face: 'glasses' } : i % 7 === 0 ? { hat: 'mongol_hat' } : i % 3 === 0 ? { hat: 'cap' } : {} },
      student_code: `S-DEMO${String(i).padStart(2, '0')}`,
      nickname: n,
      attempts,
      first_try_acc: acc,
      p_last20: p,
      at_risk: attempts >= 10 && p < 0.5,
      ml_group: ml,
      activity: !attempts || help ? 'red' : r() < 0.3 ? 'yellow' : 'green',
      help_requests: help ? [{ subject: 'physics', chapter: 1, room: 2, qid: 'phy-1-002', ts: Date.now() / 1000 - 600 }] : [],
    }
  })
  return {
    class: { class_code: '8А-DEMO', school: 'Туршилтын сургууль', grade: 8, name: '8А', student_count: 24 },
    students,
    weak_topics: [
      { skill_id: '6.4 Тойрог ба шулууны харилцан байршил', first_try_acc: 0.44, attempts: 68 },
      { skill_id: '5.2 Арифметик прогресс', first_try_acc: 0.45, attempts: 42 },
      { skill_id: '6.2 Гурвалжны дундаж шугам, медиан', first_try_acc: 0.49, attempts: 84 },
    ],
    strong_topics: [
      { skill_id: '1.2 Тоог тоймлох', first_try_acc: 0.86, attempts: 120 },
      { skill_id: '4.2 Квадратуудын ялгавар', first_try_acc: 0.81, attempts: 77 },
      { skill_id: '1.6 10-ын бүхэл илтгэгчтэй зэрэг', first_try_acc: 0.78, attempts: 65 },
    ],
    at_risk_count: students.filter((s) => s.at_risk).length,
    model: 'demo',
    demo: true,
  }
}
