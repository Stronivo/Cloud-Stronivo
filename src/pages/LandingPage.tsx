import { PROJECTS, PRICING } from '../data/site'
import { LANDINGS } from '../data/landings'
import { LANDING_PATHS, type LandingPath } from './landingPaths'
import { Arrow, MagneticLink } from '../components/Magnetic'
import { PageIntro } from '../components/PageIntro'
import { Reveal } from '../components/Reveal'
import { CtaBand } from '../components/CtaBand'
import { Wave } from '../components/Wave'

const H2 = 'text-[clamp(1.8rem,3.4vw,3rem)] font-bold leading-[1.05] tracking-[-0.04em]'

/** Landing page for a town or a kind of website; all texts come from data/landings.ts. */
export function LandingPage({ path }: { path: LandingPath }) {
  const l = LANDINGS[path]
  const prices = PRICING.filter((p) => l.prices.includes(p.name))
  const project = l.project && PROJECTS.find((p) => p.slug === l.project!.slug)

  return (
    <>
      <PageIntro crumb={LANDING_PATHS[path].crumb} />

      <section className="container-x pb-16 pt-8 md:pb-24 md:pt-12">
        <h1 className="intro-fade max-w-[18ch] text-[clamp(2.4rem,6.4vw,5.4rem)] font-extrabold leading-[0.98] tracking-[-0.05em]">{l.h1}</h1>
        <p className="intro-fade mt-7 max-w-2xl text-lg leading-relaxed text-mist md:text-xl">{l.lead}</p>
        <div className="intro-fade mt-8 flex flex-col gap-3 sm:flex-row">
          <MagneticLink href="/kontakt" className="w-full sm:w-auto">
            Zapytaj o stronę
          </MagneticLink>
          <MagneticLink href="#ceny" variant="ghost" className="w-full sm:w-auto">
            Zobacz ceny
          </MagneticLink>
        </div>
      </section>

      <div className="container-x">
        {l.blocks.map((b) => (
          <section key={b.h} className="grid gap-6 border-t border-line py-14 md:py-20 lg:grid-cols-12 lg:gap-8">
            <h2 className={`${H2} lg:col-span-5`}>{b.h}</h2>
            <Reveal className="lg:col-span-7">
              {b.p?.map((t) => (
                <p key={t} className="mb-5 max-w-2xl text-lg leading-relaxed text-mist last:mb-0">
                  {t}
                </p>
              ))}
              {b.items && (
                <ul className="grid gap-x-10 gap-y-8 sm:grid-cols-2">
                  {b.items.map((it) => (
                    <li key={it.t}>
                      <h3 className="text-xl font-bold tracking-[-0.025em]">{it.t}</h3>
                      <p className="mt-2 leading-relaxed text-mist">{it.d}</p>
                    </li>
                  ))}
                </ul>
              )}
            </Reveal>
          </section>
        ))}
      </div>

      {project && l.project && (
        <section className="on-dark relative my-14 bg-paper py-16 text-ink md:my-20 md:py-24">
          <Wave edge="top" className="text-paper" />
          <Wave edge="bottom" className="text-paper" flip />
          <div className="container-x grid items-center gap-10 lg:grid-cols-12 lg:gap-12">
            <picture className="lg:col-span-7">
              <source type="image/avif" srcSet={`${project.image}-desktop-900.avif 900w, ${project.image}-desktop-1600.avif 1600w`} sizes="(min-width: 1024px) 55vw, 92vw" />
              <img
                src={`${project.image}-desktop-900.webp`}
                width={1600}
                height={1000}
                loading="lazy"
                decoding="async"
                alt={`Projekt koncepcyjny strony ${project.subject}, widok na komputerze`}
                className="h-auto w-full rounded-xl"
              />
            </picture>
            <div className="lg:col-span-5">
              <p className="inline-block rounded-full border border-gold px-3 py-1 text-sm font-semibold text-gold">Koncepcja, nie zlecenie klienta</p>
              <h2 className={`${H2} mt-5`}>{project.name}</h2>
              <p className="mt-4 text-lg leading-relaxed text-ink/85">{l.project.text}</p>
              <a
                href={project.url}
                target="_blank"
                rel="noopener noreferrer"
                className="group/btn mt-6 inline-flex min-h-11 items-center gap-2 font-semibold underline decoration-gold decoration-2 underline-offset-[6px] hover:text-gold"
              >
                Otwórz projekt
                <span className="sr-only"> {project.name} (w nowej karcie)</span>
                <Arrow />
              </a>
            </div>
          </div>
        </section>
      )}

      <div className="container-x">
        <section id="ceny" className="grid scroll-mt-28 gap-6 border-t border-line py-14 md:py-20 lg:grid-cols-12 lg:gap-8">
          <div className="lg:col-span-5">
            <h2 className={H2}>Ile to kosztuje</h2>
            <p className="mt-5 max-w-md leading-relaxed text-mist">{l.priceNote}</p>
          </div>
          <div className="lg:col-span-7">
            <ul className="border-t-2 border-paper">
              {prices.map((p) => (
                <li key={p.name} className="flex items-baseline justify-between gap-6 border-b border-line py-5">
                  <span>
                    <span className="block text-lg font-bold tracking-[-0.015em]">{p.name}</span>
                    <span className="mt-1 block text-mist">{p.desc}</span>
                  </span>
                  <span className="whitespace-nowrap text-xl font-bold tabular-nums">{p.price} zł</span>
                </li>
              ))}
            </ul>
            <a href="/cennik" className="group/btn mt-6 inline-flex min-h-11 items-center gap-2 font-semibold text-lime underline decoration-lime/30 decoration-2 underline-offset-[6px] hover:decoration-lime">
              Cały cennik
              <Arrow />
            </a>
          </div>
        </section>

        <section className="grid gap-6 border-t border-line py-14 md:py-20 lg:grid-cols-12 lg:gap-8">
          <h2 className={`${H2} lg:col-span-5`}>Częste pytania</h2>
          <dl className="space-y-8 lg:col-span-7">
            {l.faq.map((f) => (
              <div key={f.q}>
                <dt className="text-xl font-bold tracking-[-0.02em]">{f.q}</dt>
                <dd className="mt-2 max-w-2xl text-lg leading-relaxed text-mist">{f.a}</dd>
              </div>
            ))}
          </dl>
        </section>

        <nav aria-label="Podobne strony" className="border-t border-line pb-24 pt-10 md:pb-32">
          <p className="font-bold">Zobacz też</p>
          <ul className="mt-4 flex flex-wrap gap-3">
            {l.related.map((r) => (
              <li key={r}>
                <a href={r} className="inline-flex min-h-11 items-center rounded-full border border-paper/30 px-5 transition-colors hover:border-lime hover:bg-lime hover:text-ink">
                  {LANDING_PATHS[r].crumb}
                </a>
              </li>
            ))}
          </ul>
        </nav>
      </div>

      <CtaBand />
    </>
  )
}
