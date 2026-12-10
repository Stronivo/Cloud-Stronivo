import { SERVICES } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { Arrow } from '../components/Magnetic'

/** Editorial list of the four services: big number, what it is, who it is for, what you get. */
export function Services() {
  return (
    <section id="uslugi" aria-labelledby="services-title" className="relative py-20 md:py-32">
      <div className="container-x">
        <div className="grid gap-6 lg:grid-cols-12 lg:items-end">
          <SplitText id="services-title" text={['Tworzymy strony,', 'które mają swój cel.']} className="h-section lg:col-span-8" />
          <Reveal className="lg:col-span-4" delay={100}>
            <p className="max-w-md text-lg leading-relaxed text-mist">
              Każda strona powstaje z myślą o tym, co ma zrobić dla Twojej firmy: przyprowadzić klienta, pokazać ofertę albo zebrać zapytania.
            </p>
          </Reveal>
        </div>

        <ol className="mt-14 border-t-2 border-paper md:mt-20">
          {SERVICES.map((s) => (
            <Reveal as="li" key={s.no} className="group/btn grid gap-6 border-b border-line py-10 md:grid-cols-12 md:gap-8 md:py-14">
              <p aria-hidden className="font-display text-[clamp(3.4rem,7vw,6.5rem)] font-extralight leading-[0.8] tracking-[-0.06em] text-lime md:col-span-2">
                {s.no}
              </p>
              <div className="max-md:contents md:col-span-5">
                <h3 className="text-[clamp(1.6rem,2.6vw,2.3rem)] font-bold leading-[1.05] tracking-[-0.035em]">{s.title}</h3>
                <p className="-mt-3 max-w-md text-lg leading-relaxed text-mist md:mt-4">{s.body}</p>
                <a
                  href={s.cta.href}
                  className="inline-flex min-h-11 w-fit items-center gap-2 font-semibold text-lime max-md:order-last md:mt-6 underline decoration-lime/30 decoration-2 underline-offset-[6px] transition-colors hover:decoration-lime"
                >
                  {s.cta.label}
                  <Arrow />
                </a>
              </div>
              <div className="grid gap-6 sm:grid-cols-2 md:col-span-5 md:gap-8">
                <div>
                  <p className="text-sm font-semibold">Dla kogo</p>
                  <p className="mt-2 leading-relaxed text-mist">{s.audience}</p>
                </div>
                <div>
                  <p className="text-sm font-semibold">Co zyskujesz</p>
                  <ul className="mt-2 space-y-1.5 text-mist">
                    {s.benefits.map((b) => (
                      <li key={b} className="flex gap-2.5 leading-snug">
                        <span aria-hidden className="mt-[0.55em] h-px w-3 shrink-0 bg-lime" />
                        {b}
                      </li>
                    ))}
                  </ul>
                </div>
              </div>
            </Reveal>
          ))}
        </ol>
      </div>
    </section>
  )
}
