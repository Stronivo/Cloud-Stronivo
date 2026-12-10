import { Reveal } from '../components/Reveal'

const ITEMS = [
  {
    t: 'Dopasowane do telefonów',
    d: 'Strona wygodna na każdym ekranie.',
  },
  {
    t: 'Szybkie ładowanie',
    d: 'Lekki kod i zoptymalizowane zdjęcia.',
  },
  {
    t: 'Gotowe pod Google',
    d: 'Podstawy SEO w każdej stronie.',
  },
  {
    t: 'Stałe ceny',
    d: 'Jasny cennik — od 300 zł.',
  },
]

/** Four short selling points under the hero. */
export function Highlights() {
  return (
    <section aria-label="Dlaczego Stronivo" className="border-y border-line/70 bg-ink-2">
      <ul className="container-x grid grid-cols-1 gap-6 py-8 sm:grid-cols-2 md:py-10 lg:grid-cols-4">
        {ITEMS.map((it, i) => (
          <Reveal as="li" key={it.t} delay={i * 90} className="hl-item relative pl-4">
            <div>
              <p className="font-display font-medium tracking-[-0.01em] text-paper">{it.t}</p>
              <p className="mt-0.5 text-sm text-mist">{it.d}</p>
            </div>
          </Reveal>
        ))}
      </ul>
    </section>
  )
}
