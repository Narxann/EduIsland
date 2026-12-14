interface Props {
  count: number
  total: number
  onClear: () => void
  onSelectAll: () => void
  onFit: () => void
}

/** Dood togtmol toolbar: songoson suragchiin too, daalgavar (backend baihgui tul idevhgui). */
export function SelectionToolbar({ count, total, onClear, onSelectAll, onFit }: Props) {
  return (
    <div className="toolbar" role="toolbar" aria-label="Сонголт" onPointerDown={(e) => e.stopPropagation()}>
      <span className="toolbar__count">
        <strong>{count}</strong> сурагч сонгосон
      </span>
      <button type="button" className="btn btn--ghost" onClick={onSelectAll} disabled={total === 0 || count === total}>
        Бүгдийг сонгох
      </button>
      <button type="button" className="btn btn--ghost" onClick={onClear} disabled={count === 0}>
        Цуцлах
      </button>
      <span className="toolbar__sep" />
      <span className="toolbar__assign" title="Даалгаврын backend (хүснэгт, API) хараахан байхгүй. 3-р шатанд хэрэгжинэ.">
        <button type="button" className="btn btn--primary" disabled aria-describedby="assign-unavailable">
          Даалгавар өгөх
        </button>
        <span id="assign-unavailable" className="toolbar__note">Даалгаврын систем бэлэн болоогүй</span>
      </span>
      <span className="toolbar__sep" />
      <button type="button" className="btn btn--ghost" onClick={onFit} title="Ангийг бүтнээр харуулах">
        Бүтнээр харах
      </button>
    </div>
  )
}
