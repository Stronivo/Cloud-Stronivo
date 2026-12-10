const ITEMS = [
  {
    t: 'Dopasowane do telefonów',
    d: 'Strona wygodna na każdym ekranie.',
    icon: <path d="M8 3.5h8A1.5 1.5 0 0 1 17.5 5v14a1.5 1.5 0 0 1-1.5 1.5H8A1.5 1.5 0 0 1 6.5 19V5A1.5 1.5 0 0 1 8 3.5zM11 17.5h2" />,
  },
  {
    t: 'Szybkie ładowanie',
    d: 'Lekki kod i zoptymalizowane zdjęcia.',
    icon: <path d="M13 3 5 13.5h6L10 21l8-10.5h-6L13 3z" />,
  },
  {
    t: 'Gotowe pod Google',
    d: 'Podstawy SEO w każdej stronie.',
    icon: <path d="M10.5 17a6.5 6.5 0 1 0 0-13 6.5 6.5 0 0 0 0 13zM15.2 15.2 20 20" />,
  },
  {
    t: 'Stałe ceny',
    d: 'Jasny cennik — od 300 zł.',
    icon: <path d="M3.5 12.5 11 5h7.5a1 1 0 0 1 1 1v7.5L12 21l-8.5-8.5zM15.5 8.5h.01" />,
  },
]

/** Four short selling points under the hero. */
export function Highlights() {
  return (
    <section aria-label="Dlaczego Stronivo" className="border-y border-line/70 bg-ink-2">
      <ul className="container-x grid grid-cols-1 gap-6 py-8 sm:grid-cols-2 md:py-10 lg:grid-cols-4">
        {ITEMS.map((it) => (
          <li key={it.t} className="flex items-start gap-4">
            <span className="grid size-11 shrink-0 place-items-center rounded-xl bg-ink text-lime">
              <svg aria-hidden viewBox="0 0 24 24" className="size-5" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
                {it.icon}
              </svg>
            </span>
            <div>
              <p className="font-display font-medium tracking-[-0.01em] text-paper">{it.t}</p>
              <p className="mt-0.5 text-sm text-mist">{it.d}</p>
            </div>
          </li>
        ))}
      </ul>
    </section>
  )
}
