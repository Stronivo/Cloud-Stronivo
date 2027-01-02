import { useInView } from '../hooks/useInView'
import { Reveal, SplitText } from '../components/Reveal'
import { CONTACT, PRICING } from '../data/site'

const LEAD = 'Nie jesteśmy wielką agencją. Jesteśmy studiem, które naprawdę angażuje się w Twój projekt.'
const TEXT =
  'Tworzymy strony internetowe z myślą o ludziach, którzy stoją za biznesem. Łączymy nowoczesne technologie, przemyślany design i indywidualne podejście.'

const prices = PRICING.map((p) => p.price)

/** Short, quotable facts (also what AI search tends to cite). */
const FACTS = [
  { k: 'Czym się zajmujemy', v: 'Projektujemy i tworzymy strony internetowe dla firm' },
  { k: 'Skąd jesteśmy', v: 'Żory, województwo śląskie' },
  { k: 'Dla kogo', v: 'Firmy z Żor, Rybnika, Jastrzębia-Zdroju, Katowic i całego Śląska' },
  { k: 'Ceny', v: `Od ${Math.min(...prices)} zł do ${Math.max(...prices)} zł, stały cennik` },
  { k: 'Rodzaje stron', v: 'Wizytówki, strony firmowe, landing page, strony restauracji, blogi, sklepy' },
  { k: 'Kontakt', v: CONTACT.email },
]

/** About Stronivo. On the homepage (`compact`) without the local block about Żory. */
export function About({ compact = false }: { compact?: boolean }) {
  return (
    <section id="o-nas" aria-labelledby="about-title" className="relative overflow-hidden py-20 md:py-32">
      <div className="container-x grid gap-12 lg:grid-cols-12 lg:gap-8">
        <div className="lg:col-span-5">
          <SplitText id="about-title" text={['Małe studio.', 'Wielkie pomysły.']} className="h-section" />
        </div>

        <div className="lg:col-span-7">
          <Reveal>
            <p className="text-[clamp(1.35rem,2.4vw,2rem)] font-semibold leading-[1.3] tracking-[-0.025em]">{LEAD}</p>
            <p className="mt-6 max-w-2xl text-lg leading-relaxed text-mist">{TEXT}</p>
          </Reveal>

          <Reveal className="mt-12 md:mt-14" delay={100}>
            <h3 className="text-lg font-bold tracking-[-0.02em]">Stronivo w skrócie</h3>
            <dl className="mt-4 divide-y divide-line border-y border-line">
              {FACTS.map((f) => (
                <div key={f.k} className="grid gap-1 py-4 sm:grid-cols-[12rem_1fr] sm:gap-6">
                  <dt className="text-sm text-mist">{f.k}</dt>
                  <dd className="font-semibold">{f.v}</dd>
                </div>
              ))}
            </dl>
          </Reveal>
        </div>
      </div>

      {/* Local block (subpage only): photo of Żory next to the local-services text */}
      {!compact && (
      <div className="container-x mt-20 grid items-center gap-10 md:mt-28 lg:grid-cols-12 lg:gap-14">
        <ZoryPhoto />
        <Reveal className="lg:col-span-7" delay={120}>
          <h3 className="font-display text-[1.6rem] font-bold leading-[1.1] tracking-[-0.035em] md:text-[clamp(1.8rem,3vw,2.6rem)]">
            Strony internetowe i strony WWW — Żory i Śląsk
          </h3>
          <p className="mt-5 max-w-2xl text-lg leading-relaxed text-mist">
            Świadczymy usługi na terenie Żor i całego Śląska — projektujemy strony internetowe i strony WWW dla firm z{' '}
            <a href="/strony-internetowe-zory" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">Żor</a>,{' '}
            <a href="/strony-internetowe-rybnik" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">Rybnika</a>,{' '}
            <a href="/strony-internetowe-jastrzebie-zdroj" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">Jastrzębia-Zdroju</a>,{' '}
            <a href="/strony-internetowe-katowice" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">Katowic</a> i okolic. Pracujemy dla małych firm usługowych, restauracji, kawiarni i
            wszystkich, którym zależy na tym, żeby klienci z okolicy łatwo znaleźli ich w internecie.
          </p>
          <p className="mt-4 max-w-2xl text-lg leading-relaxed text-mist">
            Dbamy o to, czego szukają lokalni klienci: przejrzystą ofertę, aktualne dane kontaktowe i stronę, która
            szybko działa na telefonie.{' '}
            <a href="/kontakt" className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime">
              Porozmawiajmy o Twojej stronie
            </a>
            .
          </p>
        </Reveal>
      </div>
      )}
    </section>
  )
}

/** Photo of the Old Market Square in Żory (Wikimedia Commons, CC BY-SA 4.0 — attribution required, kept in the caption). */
function ZoryPhoto() {
  const [ref, inView] = useInView<HTMLDivElement>({ threshold: 0.25 })
  return (
    <figure className="lg:col-span-5">
      {/* observe an unclipped wrapper: the clip-path on .img-reveal would hide it from IntersectionObserver */}
      <div ref={ref}>
      <div className={`img-reveal ${inView ? 'is-in' : ''}`}>
        <div className="img-reveal-inner overflow-hidden bg-surface">
          <picture>
            <source type="image/webp" srcSet="/img/zory-stary-rynek-560.webp 560w, /img/zory-stary-rynek-828.webp 828w" sizes="(min-width: 1024px) 40vw, 92vw" />
            <img
              src="/img/zory-stary-rynek-828.jpg"
              width={828}
              height={619}
              loading="lazy"
              decoding="async"
              alt="Wieczorna fontanna na Starym Rynku w Żorach, za nią kolorowe kamienice"
              className="aspect-[828/619] h-full w-full object-cover"
            />
          </picture>
        </div>
      </div>
      </div>
      <figcaption className="mt-3 text-xs leading-relaxed text-mist">
        Stary Rynek w Żorach. Fot.{' '}
        <a href="https://commons.wikimedia.org/wiki/File:%C5%BBory,_Stary_Rynek,_2023.jpg" target="_blank" rel="noopener noreferrer" className="underline decoration-line underline-offset-2 hover:text-lime">
          Subjectiveart / Wikimedia Commons
        </a>
        ,{' '}
        <a href="https://creativecommons.org/licenses/by-sa/4.0/deed.pl" target="_blank" rel="noopener noreferrer" className="underline decoration-line underline-offset-2 hover:text-lime">
          CC BY-SA 4.0
        </a>
      </figcaption>
    </figure>
  )
}
