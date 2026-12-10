import { SERVICES } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { MagneticLink } from '../components/Magnetic'


/** Simple grid of service cards. */
export function Services({ teaser = false }: { teaser?: boolean }) {
  return (
    <section id="uslugi" aria-labelledby="services-title" className="relative py-20 md:py-28">
      <div className="container-x">
        <div className="grid gap-6 md:grid-cols-12 md:items-end">
          <div className="md:col-span-7">
            <Reveal as="p" className="eyebrow mb-5">
              Usługi
            </Reveal>
            <SplitText
              id="services-title"
              text={['Wszystko, czego potrzebuje', 'Twoja firma w sieci.']}
              className="text-[1.9rem] leading-[1.1] font-semibold tracking-[-0.035em] md:text-[clamp(2.2rem,3.6vw,3.2rem)] md:leading-[1.05]"
            />
          </div>
          <Reveal className="md:col-span-5" delay={100}>
            <p className="text-base leading-[1.7] text-mist md:text-lg md:leading-relaxed">
              Tworzymy strony dla małych firm usługowych,{' '}
              <a href="/realizacje" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">
                restauracji i kawiarni
              </a>{' '}
              oraz landing page nastawione na zapytania od klientów. Każdą przygotowujemy z myślą o telefonach i
              wyszukiwarkach.
            </p>
          </Reveal>
        </div>

        <ul className="mt-10 grid gap-4 sm:grid-cols-2 md:mt-14 md:gap-5">
          {SERVICES.map((s, i) => (
            <Reveal as="li" key={s.no} delay={(i % 2) * 80}>
              <article className="flex h-full flex-col rounded-[22px] border border-line bg-ink-2 p-6 transition-colors hover:border-lime/40 md:p-8">
                <div className="flex items-center justify-between gap-4">
                  <span aria-hidden className="font-display text-sm font-medium text-lime">{s.no}</span>
                </div>
                <h3 className="mt-4 text-[1.6rem] font-semibold leading-[1.1] tracking-[-0.035em] md:text-[1.9rem]">{s.title}</h3>
                <p className="mt-3 leading-relaxed text-mist">{s.body}</p>
                <ul className="mt-5 flex flex-wrap gap-2 pt-1" aria-label="Zakres">
                  {s.tags.map((tag) => (
                    <li key={tag} className="rounded-full border border-line px-3 py-1 text-xs text-mist">
                      {tag}
                    </li>
                  ))}
                </ul>
              </article>
            </Reveal>
          ))}
        </ul>
        {teaser && (
          <Reveal className="mt-10 flex flex-col gap-3 sm:flex-row md:mt-12">
            <MagneticLink href="/uslugi" variant="ghost" className="w-full sm:w-auto">
              Wszystkie usługi
            </MagneticLink>
            <MagneticLink href="/realizacje" variant="ghost" className="w-full sm:w-auto">
              Zobacz realizacje
            </MagneticLink>
          </Reveal>
        )}
      </div>
    </section>
  )
}
