interface Props {
  count: number
  total: number
  onClear: () => void
  onSelectAll: () => void
  onFit: () => void
  /** null bol daalgavriin sistem ashiglah bolomjgui (jishee ni test fixture) */
  onAssign: (() => void) | null
}

/** Dood togtmol toolbar: songoson suragchiin too, songoson suragchid daalgavar ugeh. */
export function SelectionToolbar({ count, total, onClear, onSelectAll, onFit, onAssign }: Props) {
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
      <span className="toolbar__assign">
        <button
          type="button"
          className="btn btn--primary"
          onClick={() => onAssign?.()}
          disabled={!onAssign || count === 0}
          title={!onAssign ? 'Тест fixture горимд даалгавар өгөх боломжгүй' : count === 0 ? 'Эхлээд сурагч сонгоно уу' : undefined}
        >
          Даалгавар өгөх
        </button>
        {!onAssign && <span className="toolbar__note">Fixture горимд ажиллахгүй</span>}
      </span>
      <span className="toolbar__sep" />
      <button type="button" className="btn btn--ghost" onClick={onFit} title="Ангийг бүтнээр харуулах">
        Бүтнээр харах
      </button>
    </div>
  )
}
