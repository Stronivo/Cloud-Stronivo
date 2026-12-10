import { PRICING } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { MagneticLink } from '../components/Magnetic'

const fmt = (n: number) => `${n} zł`

/** Plain price list: kind of website → price. */
export function Pricing() {
  return (
    <section id="cennik" aria-labelledby="pricing-title" className="relative border-t border-line/60 py-20 md:py-28">
      <div className="container-x grid gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-5">
          <div className="lg:sticky lg:top-32">
            <Reveal as="p" className="eyebrow mb-5">
              <span className="text-lime">02</span> — Cennik
            </Reveal>
            <SplitText
              id="pricing-title"
              text={['Jasne ceny,', 'bez niespodzianek.']}
              className="text-[2.2rem] font-semibold leading-[1.04] tracking-[-0.045em] md:text-[clamp(2.4rem,3.8vw,3.6rem)] md:leading-[0.98]"
              lineClassName="last:text-lime"
            />
            <Reveal delay={100}>
              <p className="mt-6 max-w-sm text-base leading-[1.7] text-mist md:text-lg">
                Wybierz rodzaj strony, który pasuje do Twojej firmy. Nie wiesz, co wybrać? Napisz — doradzimy.
              </p>
              <div className="mt-8 hidden lg:block">
                <MagneticLink href="#kontakt">Zamów stronę</MagneticLink>
              </div>
            </Reveal>
          </div>
        </div>

        <Reveal className="lg:col-span-7" delay={80}>
          <table className="w-full border-collapse text-left">
            <caption className="sr-only">Cennik Stronivo — rodzaj strony i cena</caption>
            <thead>
              <tr className="border-b border-line text-xs uppercase tracking-[0.16em] text-mist">
                <th scope="col" className="pb-3 font-medium">Rodzaj strony</th>
                <th scope="col" className="pb-3 text-right font-medium">Cena</th>
              </tr>
            </thead>
            <tbody>
              {PRICING.map((p) => (
                <tr key={p.name} className="border-b border-line/70 transition-colors hover:bg-ink-2">
                  <th scope="row" className="py-4 pr-4 font-display text-[1.05rem] font-medium tracking-[-0.01em] md:py-5 md:text-xl">
                    {p.name}
                  </th>
                  <td className="whitespace-nowrap py-4 text-right font-display text-[1.05rem] font-semibold text-lime md:py-5 md:text-xl">
                    {fmt(p.price)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <div className="mt-8 lg:hidden">
            <MagneticLink href="#kontakt" className="w-full sm:w-auto">Zamów stronę</MagneticLink>
          </div>
        </Reveal>
      </div>
    </section>
  )
}
