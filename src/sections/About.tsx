import { useInView } from '../hooks/useInView'
import { Reveal, SplitText } from '../components/Reveal'
import { CONTACT, PRICING } from '../data/site'

const TEXT =
  'W Stronivo wierzymy, że profesjonalna obecność w internecie nie musi być zarezerwowana dla największych firm. Tworzymy nowoczesne, przemyślane strony internetowe, które łączą estetykę z funkcjonalnością. Stawiamy na indywidualne podejście, kreatywność i rozwiązania dopasowane do potrzeb każdego biznesu.'

const HIGHLIGHT = new Set(['estetykę', 'funkcjonalnością.', 'indywidualne', 'kreatywność'])

const PRINCIPLES = [
  { k: 'Indywidualne podejście', v: 'Zaczynamy od Twojej firmy, nie od szablonu.' },
  { k: 'Estetyka + funkcja', v: 'Strona ma wyglądać świetnie i po prostu działać.' },
  { k: 'Dopasowanie', v: 'Rozwiązania skrojone pod potrzeby konkretnego biznesu.' },
]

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

export function About() {
  return (
    <section id="o-nas" aria-labelledby="about-title" className="relative overflow-hidden border-t border-line/60 py-20 md:py-28">
      <div className="container-x grid gap-14 lg:grid-cols-12">
        <div className="lg:col-span-4">
          <Reveal as="p" className="eyebrow mb-6">
            O Stronivo
          </Reveal>
          <SplitText
            id="about-title"
            text={['Małe studio.', 'Wielkie pomysły.']}
            className="text-[1.9rem] leading-[1.1] font-semibold tracking-[-0.035em] md:text-[clamp(2.2rem,3.6vw,3.2rem)] md:leading-[1.05]"
          lineClassName="last:text-lime" />
        </div>

        <div className="lg:col-span-8">
          <div>
          <Reveal as="p" className="font-display text-[1.15rem] font-medium leading-[1.55] tracking-[-0.01em] md:text-[clamp(1.3rem,2.3vw,2rem)] md:leading-[1.3] md:tracking-[-0.02em]">
            {TEXT.split(' ').map((w, i) => (
              <span key={i} className={HIGHLIGHT.has(w) ? 'text-lime' : undefined}>
                {w}{' '}
              </span>
            ))}
          </Reveal>
          </div>

          <ul className="mt-12 grid gap-px overflow-hidden rounded-[22px] border border-line bg-line sm:grid-cols-3 md:mt-16">
            {PRINCIPLES.map((p, i) => (
              <Reveal as="li" key={p.k} delay={i * 100} className="bg-ink p-7 md:p-8">
                <p className="font-display text-sm text-lime">0{i + 1}</p>
                <p className="mt-6 font-display text-xl font-semibold tracking-tight">{p.k}</p>
                <p className="mt-2 text-mist">{p.v}</p>
              </Reveal>
            ))}
          </ul>

          <Reveal className="mt-12 md:mt-16">
            <h3 className="eyebrow">Stronivo w skrócie</h3>
            <dl className="mt-5 divide-y divide-line border-y border-line">
              {FACTS.map((f) => (
                <div key={f.k} className="grid gap-1 py-4 sm:grid-cols-[13rem_1fr] sm:gap-6">
                  <dt className="text-sm text-mist">{f.k}</dt>
                  <dd className="font-medium text-paper">{f.v}</dd>
                </div>
              ))}
            </dl>
          </Reveal>
        </div>
      </div>

      {/* Local block: photo of Żory next to the local-services text */}
      <div className="container-x mt-20 grid items-center gap-10 md:mt-28 lg:grid-cols-12 lg:gap-14">
        <ZoryPhoto />
        <Reveal className="lg:col-span-7" delay={120}>
          <h3 className="font-display text-[1.5rem] font-semibold leading-[1.15] md:text-[clamp(1.6rem,3vw,2.4rem)] md:leading-[1.1] tracking-[-0.03em]">
            Strony internetowe i strony WWW — <span className="text-lime">Żory i Śląsk</span>
          </h3>
          <p className="mt-5 max-w-2xl text-lg leading-relaxed text-mist">
            Świadczymy usługi na terenie Żor i całego Śląska — projektujemy strony internetowe i strony WWW dla firm z
            Żor, Rybnika, Jastrzębia-Zdroju, Katowic i okolic. Pracujemy dla małych firm usługowych, restauracji, kawiarni i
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
        <div className="img-reveal-inner overflow-hidden rounded-[18px] border border-line bg-surface shadow-[0_40px_90px_-40px_rgb(36_17_15/0.35)]">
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
