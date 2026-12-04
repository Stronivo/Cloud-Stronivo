import { SERVICES } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'

const ICONS = [
  // website
  <path key="w" d="M4 6.5A2.5 2.5 0 0 1 6.5 4h11A2.5 2.5 0 0 1 20 6.5v11a2.5 2.5 0 0 1-2.5 2.5h-11A2.5 2.5 0 0 1 4 17.5zM4 9h16M7 6.5h.01M9.5 6.5h.01" />,
  // landing page / target
  <path key="l" d="M12 20a8 8 0 1 0 0-16 8 8 0 0 0 0 16zM12 16a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM12 12h.01" />,
  // refresh
  <path key="r" d="M19.5 12a7.5 7.5 0 0 1-13.2 4.9M4.5 12A7.5 7.5 0 0 1 17.7 7.1M18 3.5v4h-4M6 20.5v-4h4" />,
  // seo / speed
  <path key="s" d="M10.5 17a6.5 6.5 0 1 0 0-13 6.5 6.5 0 0 0 0 13zM15.2 15.2 20 20M8 10.5l2 2 3.5-3.5" />,
]

/** Four plain service cards — everything visible at once, no interaction needed. */
export function Services() {
  return (
    <section id="uslugi" aria-labelledby="services-title" className="relative py-20 md:py-28">
      <div className="container-x">
        <div className="grid gap-6 md:grid-cols-12 md:items-end">
          <div className="md:col-span-7">
            <Reveal as="p" className="eyebrow mb-5">
              <span className="text-lime">01</span> — Usługi
            </Reveal>
            <SplitText
              id="services-title"
              text={['Wszystko, czego potrzebuje', 'Twoja firma w sieci.']}
              className="text-[2rem] leading-[1.08] md:text-[clamp(2.1rem,4.6vw,4rem)] font-semibold md:leading-[1] tracking-[-0.04em]"
            />
          </div>
          <Reveal className="md:col-span-5" delay={100}>
            <p className="text-base leading-[1.7] text-mist md:text-lg md:leading-relaxed">
              Tworzymy strony dla małych firm usługowych,{' '}
              <a href="#realizacje" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">
                restauracji i kawiarni
              </a>{' '}
              oraz landing page nastawione na zapytania od klientów. Każdą przygotowujemy z myślą o telefonach i
              wyszukiwarkach.
            </p>
          </Reveal>
        </div>

        <ul className="mt-10 grid gap-5 sm:grid-cols-2 md:mt-16">
          {SERVICES.map((s, i) => (
            <Reveal
              as="li"
              key={s.no}
              delay={i * 60}
              className="rounded-[22px] border border-line bg-ink-2/60 p-7 transition-colors hover:border-lime/40 md:p-9"
            >
              <article>
                <div className="flex items-center justify-between">
                  <span className="flex size-12 items-center justify-center rounded-2xl bg-lime/10 text-lime">
                    <svg aria-hidden viewBox="0 0 24 24" className="size-6" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
                      {ICONS[i]}
                    </svg>
                  </span>
                  <span className="font-display text-sm tabular-nums text-mist">{s.no}</span>
                </div>
                <h3 className="mt-6 text-[clamp(1.5rem,2.4vw,2rem)] font-semibold leading-[1.05] tracking-[-0.03em]">{s.title}</h3>
                <p className="mt-3 leading-relaxed text-mist md:text-lg">{s.body}</p>
                <ul className="mt-5 hidden flex-wrap gap-2 md:flex" aria-label="Zakres">
                  {s.tags.map((t) => (
                    <li key={t} className="rounded-full border border-line px-3 py-1 text-xs text-mist">
                      {t}
                    </li>
                  ))}
                </ul>
              </article>
            </Reveal>
          ))}
        </ul>
      </div>
    </section>
  )
}
