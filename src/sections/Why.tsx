import { Reveal, SplitText } from '../components/Reveal'
import { Wave } from '../components/Wave'

const POINTS = [
  { t: 'Indywidualne podejście', d: 'Zaczynamy od Twojej firmy i Twoich klientów, a nie od gotowego szablonu.' },
  { t: 'Responsywność', d: 'Większość ludzi wchodzi na strony z telefonu. Projektujemy tak, żeby na każdym ekranie było wygodnie.' },
  { t: 'Przemyślana struktura', d: 'Oferta, ceny i kontakt są tam, gdzie klient ich szuka. Mniej klikania, więcej zapytań.' },
  { t: 'Wsparcie na każdym etapie', d: 'Od pierwszej rozmowy, przez projekt, po domenę i uruchomienie strony.' },
]

/** Burgundy section: why Stronivo — four points under one big statement. */
export function Why() {
  return (
    <section aria-labelledby="why-title" className="on-dark relative bg-lime py-20 text-ink md:py-32">
      <Wave edge="top" className="text-lime" flip />
      <Wave edge="bottom" className="text-lime" />
      <div className="container-x grid gap-14 lg:grid-cols-12 lg:gap-8">
        <div className="lg:col-span-5">
          <SplitText id="why-title" text={['Dobry design', 'to dopiero', 'początek.']} className="h-section lg:text-[clamp(3rem,5.6vw,5.4rem)]" />
          <Reveal delay={150}>
            <p className="mt-8 max-w-sm text-lg leading-relaxed text-ink/80">
              Ładna strona to za mało. Musi też dobrze działać, być czytelna i prowadzić klienta prosto do kontaktu z Tobą.
            </p>
          </Reveal>
        </div>

        <ul className="grid gap-x-10 sm:grid-cols-2 lg:col-span-7 lg:col-start-6">
          {POINTS.map((p, i) => (
            <Reveal as="li" key={p.t} delay={i * 90} className="border-t border-ink/30 py-8">
              <span aria-hidden className="block h-1 w-8 bg-gold" />
              <h3 className="mt-6 text-[1.5rem] font-bold leading-[1.1] tracking-[-0.03em]">{p.t}</h3>
              <p className="mt-3 leading-relaxed text-ink/80">{p.d}</p>
            </Reveal>
          ))}
        </ul>
      </div>
    </section>
  )
}
