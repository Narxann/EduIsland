const TEXT: Record<string, { title: string; phase: number; items: string[] }> = {
  dashboard: { title: 'Хянах самбар', phase: 4, items: ['Ангийн тойм, сурагчийн тоо', 'Хичээлээр гүйцэтгэл, сул сэдэв', 'Өдөр / долоо хоног / сар / бүх хугацааны шүүлтүүр'] },
  assignments: { title: 'Даалгавар', phase: 3, items: ['Тоглоомын түвшин оноох, өөрийн даалгавар үүсгэх', 'Бүх анги, сонгосон сурагч, бүлэгт өгөх', 'AI-аар үүсгэсэн даалгаврыг багш батлах'] },
  progress: { title: 'Сурагчийн ахиц', phase: 2, items: ['Мэдлэгийн онооны түүх (шүүлтүүртэй)', 'Сул сэдэв, оролдлогын түүх', 'Хичээл, бүлэг, түвшин бүрээр'] },
  ai: { title: 'AI туслах', phase: 5, items: ['Ангийн гүйцэтгэлийг тайлбарлах', 'Долоо хоногийн тайлан', 'Сурагчийн хувийн мэдээлэл AI руу илгээхгүй'] },
}

/** Daraagiin shatand hiigdeh heseg: yu hiigdehiig ilen haruulna (huurmag tovch ugui). */
export function PlannedPage({ id }: { id: string }) {
  const t = TEXT[id]
  if (!t) return null
  return (
    <div className="page">
      <header className="page__head">
        <h1>{t.title}</h1>
        <span className="tag">{t.phase}-р шатанд хэрэгжинэ</span>
      </header>
      <div className="card planned">
        <p>Энэ хэсэг одоогоор хийгдээгүй. Дараах боломжууд орно:</p>
        <ul>
          {t.items.map((i) => <li key={i}>{i}</li>)}
        </ul>
        <p className="muted small">Одоо ажиллаж буй хэсэг: Виртуал анги (сурагч бүрийн дэлгэрэнгүй, ахиц, сул тал).</p>
      </div>
    </div>
  )
}
