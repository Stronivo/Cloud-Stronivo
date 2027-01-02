import { PRICING } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { MagneticLink } from '../components/Magnetic'
import type { LandingPath } from '../pages/landingPaths'

/** Price list rows that have their own page. */
const MORE: Record<string, LandingPath> = {
  'Strona wizytówka': '/strona-wizytowka',
  'Strona restauracji / kawiarni': '/strona-dla-restauracji',
  'Strona remontowo-budowlana': '/strona-dla-firmy-budowlanej',
  'Sklep internetowy': '/tani-sklep-internetowy',
}

const fmt = (n: number) => `${n} zł`

/** Plain price list: kind of website → price. */
export function Pricing({ limit }: { limit?: number }) {
  const rows = limit ? PRICING.slice(0, limit) : PRICING
  return (
    <section id="cennik" aria-labelledby="pricing-title" className="relative py-20 md:py-32">
      <div className="container-x grid gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-5">
          <div className="lg:sticky lg:top-32">
            <SplitText id="pricing-title" text={['Jasne ceny,', 'bez niespodzianek.']} className="h-section" />
            <Reveal delay={100}>
              <p className="mt-6 max-w-sm text-base leading-[1.7] text-mist md:text-lg">
                Stałe ceny za wykonanie strony. Nie wiesz, który rodzaj wybrać? Napisz — doradzimy, co będzie najlepsze dla Twojej firmy.
              </p>
              <div className="mt-8 hidden lg:block">
                <MagneticLink href="/kontakt">Zamów stronę</MagneticLink>
              </div>
            </Reveal>
          </div>
        </div>

        <Reveal className="lg:col-span-7" delay={80}>
          <table className="w-full border-collapse text-left">
            <caption className="sr-only">Cennik Stronivo — rodzaj strony i cena</caption>
            <thead>
              <tr className="border-b-2 border-paper text-sm text-mist">
                <th scope="col" className="pb-3 font-semibold">Rodzaj strony</th>
                <th scope="col" className="pb-3 text-right font-semibold">Cena</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((p) => (
                <tr key={p.name} className="price-row border-b border-line/70 align-top">
                  <th scope="row" className="py-4 pr-6 text-left font-normal md:py-5">
                    <span className="block text-[1.05rem] font-bold tracking-[-0.015em] text-paper md:text-lg">
                      {MORE[p.name] ? (
                        <a href={MORE[p.name]} className="underline decoration-lime/40 decoration-2 underline-offset-4 transition-colors hover:text-lime">
                          {p.name}
                        </a>
                      ) : (
                        p.name
                      )}
                    </span>
                    <span className="mt-1 block text-sm leading-relaxed text-mist">{p.desc}</span>
                  </th>
                  <td className="whitespace-nowrap py-4 text-right text-[1.05rem] font-bold tabular-nums text-paper md:py-5 md:text-xl">
                    {fmt(p.price)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <div className="mt-8 flex flex-col gap-3 sm:flex-row">
            {limit && (
              <MagneticLink href="/cennik" variant="ghost" className="w-full sm:w-auto">
                Zobacz cały cennik
              </MagneticLink>
            )}
            <MagneticLink href="/kontakt" className="w-full sm:w-auto lg:!hidden">
              Zamów stronę
            </MagneticLink>
          </div>
        </Reveal>
      </div>
    </section>
  )
}
