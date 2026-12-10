import { PRICING } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { Arrow } from '../components/Magnetic'

const FROM = Math.min(...PRICING.map((p) => p.price))

const POINTS = [
  { t: 'Rozmawiasz z twórcą strony', d: 'Bez pośredników i działu obsługi. Piszesz bezpośrednio do osoby, która projektuje i buduje Twoją stronę.' },
  { t: 'Cenę znasz od początku', d: `Mamy stały cennik — strony od ${FROM} zł. Cenę i zakres ustalamy, zanim zaczniemy pracę.` },
  { t: 'Termin ustalamy na starcie', d: 'Przed rozpoczęciem wiesz, kiedy strona będzie gotowa.' },
  { t: 'Pomagamy po uruchomieniu', d: 'Podłączamy domenę, uruchamiamy stronę i pomagamy w pierwszych krokach.' },
]

/**
 * How working together looks. Stronivo has no client testimonials yet,
 * so instead of inventing reviews this section describes the collaboration itself.
 */
export function Collaboration() {
  return (
    <section aria-labelledby="collab-title" className="relative py-20 md:py-32">
      <div className="container-x grid gap-12 lg:grid-cols-12 lg:gap-8">
        <div className="lg:col-span-5">
          <SplitText id="collab-title" text={['Współpraca', 'bez niespodzianek.']} className="h-section" />
          <Reveal delay={120}>
            <a
              href="/cennik"
              className="group/btn mt-8 inline-flex min-h-11 items-center gap-2 font-semibold text-lime underline decoration-lime/30 decoration-2 underline-offset-[6px] transition-colors hover:decoration-lime"
            >
              Zobacz cennik
              <Arrow />
            </a>
          </Reveal>
        </div>
        <dl className="grid gap-x-10 sm:grid-cols-2 lg:col-span-7">
          {POINTS.map((p, i) => (
            <Reveal key={p.t} delay={i * 80} className="border-t-2 border-paper py-7">
              <dt className="text-xl font-bold tracking-[-0.025em]">{p.t}</dt>
              <dd className="mt-2 leading-relaxed text-mist">{p.d}</dd>
            </Reveal>
          ))}
        </dl>
      </div>
    </section>
  )
}
