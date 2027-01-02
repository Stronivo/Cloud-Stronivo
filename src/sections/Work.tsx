import { PROJECTS, type Project } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { Arrow } from '../components/Magnetic'
import { useRef } from 'react'
import { useInView } from '../hooks/useInView'
import { usePointerVars, useScrollVar } from '../hooks/useMotionVars'
import { Wave } from '../components/Wave'

const DESKTOP_SIZES = '(min-width: 1440px) 1100px, (min-width: 1024px) 76vw, 92vw'
const PHONE_SIZES = '(min-width: 1440px) 240px, (min-width: 768px) 17vw, 26vw'
const srcset = (base: string, kind: 'desktop' | 'mobile', widths: number[], ext: 'avif' | 'webp') =>
  widths.map((w) => `${base}-${kind}-${w}.${ext} ${w}w`).join(', ')

/** Portfolio on dark brown: each project as a large preview with its facts underneath. */
export function Work() {
  return (
    <section id="realizacje" aria-labelledby="work-title" className="on-dark relative bg-paper py-20 text-ink md:py-32">
      <Wave edge="top" className="text-paper" />
      <Wave edge="bottom" className="text-paper" flip />
      <div className="container-x">
        <div className="grid gap-6 lg:grid-cols-12 lg:items-end">
          <SplitText id="work-title" text={['Projekty, które mówią', 'same za siebie.']} className="h-section lg:col-span-8" />
          <Reveal className="lg:col-span-4" delay={100}>
            <p className="max-w-md text-lg leading-relaxed text-ink/75">
              Strony koncepcyjne przygotowane przez Stronivo, żeby pokazać, jak pracujemy. To nie są zlecenia klientów — możesz je otworzyć i sprawdzić na żywo.
            </p>
          </Reveal>
        </div>

        <ol className="mt-16 flex flex-col gap-24 md:mt-24 md:gap-36">
          {PROJECTS.map((p, i) => (
            <ProjectItem key={p.slug} project={p} index={i} />
          ))}
        </ol>

        <Reveal className="mt-24 flex flex-col gap-6 border-t border-ink/20 pt-10 md:mt-32 md:flex-row md:items-end md:justify-between">
          <p className="max-w-xl text-[clamp(1.6rem,3vw,2.4rem)] font-bold leading-[1.1] tracking-[-0.035em]">Tu może pojawić się strona Twojej firmy.</p>
          <a
            href="/kontakt"
            className="group/btn inline-flex min-h-14 w-full items-center justify-center gap-3 rounded-full bg-ink px-8 font-semibold text-paper transition-colors hover:bg-gold sm:w-auto"
          >
            Porozmawiajmy o projekcie
            <Arrow />
          </a>
        </Reveal>
      </div>
    </section>
  )
}

function ProjectItem({ project: p, index }: { project: Project; index: number }) {
  const [ref, inView] = useInView<HTMLDivElement>({ threshold: 0.15 })
  const flip = index % 2 === 1
  const [category, detail] = p.industry.split(' · ')
  const titleId = `project-${p.slug}`
  const card = useRef<HTMLAnchorElement>(null)
  const item = useRef<HTMLLIElement>(null)
  // 3D tilt + light following the cursor on the preview, and a slower-scrolling phone
  usePointerVars(card)
  useScrollVar(item)

  return (
    <li ref={item} aria-labelledby={titleId}>
      <a
        ref={card}
        href={p.url}
        target="_blank"
        rel="noopener noreferrer"
        className={`tilt-card group/shot relative block lg:w-[86%] ${flip ? 'lg:ml-auto' : ''}`}
      >
        <span className="sr-only">Otwórz projekt {p.name} (w nowej karcie)</span>
        <div className="tilt-inner">
        {/* observe an unclipped wrapper: the clip-path on .img-reveal hides it from IntersectionObserver */}
        <div ref={ref}>
        <div className={`img-reveal ${inView ? 'is-in' : ''}`}>
          <div className="overflow-hidden rounded-t-xl bg-[#3a2b28] md:rounded-t-2xl">
            <div className="flex items-center gap-3 px-4 py-3 md:px-5" aria-hidden>
              <span className="flex gap-1.5">
                <i className="size-2.5 rounded-full bg-ink/25" />
                <i className="size-2.5 rounded-full bg-ink/25" />
                <i className="size-2.5 rounded-full bg-ink/25" />
              </span>
              <span className="truncate text-xs text-ink/60">{p.domain}</span>
            </div>
            <div className="relative aspect-[16/10] overflow-hidden bg-ink">
              <picture>
                <source type="image/avif" srcSet={srcset(p.image, 'desktop', [900, 1600], 'avif')} sizes={DESKTOP_SIZES} />
                <source type="image/webp" srcSet={srcset(p.image, 'desktop', [900, 1600], 'webp')} sizes={DESKTOP_SIZES} />
                <img
                  src={`${p.image}-desktop-900.webp`}
                  width={1600}
                  height={1000}
                  loading="lazy"
                  decoding="async"
                  alt={`Projekt koncepcyjny strony ${p.subject} — widok na komputerze`}
                  className="shot size-full object-cover object-top"
                />
              </picture>
              {/* light that follows the cursor */}
              <span aria-hidden className="tilt-glare pointer-events-none absolute inset-0" />
              {/* on hover: what the project is and where the link goes */}
              <span aria-hidden className={`shot-overlay pointer-events-none absolute inset-x-0 bottom-0 hidden flex-col items-start gap-5 bg-gradient-to-t from-[#120908]/90 via-[#120908]/55 to-transparent p-6 pt-24 md:flex md:p-8 md:pt-32 ${flip ? 'md:pl-[24%]' : 'md:pr-[24%]'}`}>
                <span className="max-w-md text-left text-ink">
                  <span className="block text-sm font-semibold text-gold">{p.industry}</span>
                  <span className="mt-2 block text-lg leading-snug">{p.summary}</span>
                </span>
                <span className="inline-flex min-h-12 shrink-0 items-center gap-2 rounded-full bg-ink px-6 font-semibold text-paper">
                  Otwórz projekt
                  <svg viewBox="0 0 20 20" className="size-5"><path d="M6 14 14 6M7 6h7v7" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" /></svg>
                </span>
              </span>
            </div>
          </div>
        </div>
        </div>

        {/* phone, overlapping the preview's lower corner; sits in front (depth) and scrolls a little slower */}
        <div className={`tilt-phone absolute -bottom-[10%] w-[22%] max-w-[240px] md:w-[18%] ${flip ? '-left-[2%] md:-left-[5%]' : '-right-[2%] md:-right-[5%]'}`}>
          <Reveal delay={350}>
            <div className="rounded-[1.4rem] bg-[#120908] p-[5%] shadow-[0_30px_60px_-20px_rgb(0_0_0/0.6)] ring-1 ring-ink/15 md:rounded-[2rem]">
              <div className="relative aspect-[9/19.5] overflow-hidden rounded-[1.05rem] bg-ink md:rounded-[1.55rem]">
                <picture>
                  <source type="image/avif" srcSet={srcset(p.image, 'mobile', [200, 400, 600], 'avif')} sizes={PHONE_SIZES} />
                  <source type="image/webp" srcSet={srcset(p.image, 'mobile', [200, 400, 600], 'webp')} sizes={PHONE_SIZES} />
                  <img
                    src={`${p.image}-mobile-400.webp`}
                    width={600}
                    height={1298}
                    loading="lazy"
                    decoding="async"
                    alt={`Projekt koncepcyjny strony ${p.subject} — widok na telefonie`}
                    className="size-full object-cover object-top"
                  />
                </picture>
              </div>
            </div>
          </Reveal>
        </div>
        </div>
      </a>

      <Reveal className={`mt-16 grid gap-6 md:mt-20 md:grid-cols-12 md:gap-8 lg:w-[86%] ${flip ? 'lg:ml-auto' : ''}`}>
        <div className="md:col-span-5">
          <p className="flex flex-wrap items-center gap-x-3 gap-y-2 text-sm text-ink/70">
            <span className="rounded-full border border-gold px-3 py-1 font-semibold text-gold">Koncepcja</span>
            <span>{category}</span>
          </p>
          <h3 id={titleId} className="mt-4 text-[clamp(2.4rem,5vw,4.2rem)] font-extrabold leading-[0.95] tracking-[-0.05em]">
            {p.name}
          </h3>
        </div>
        <div className="md:col-span-7 md:pt-10">
          <p className="text-sm font-semibold text-ink/70">Branża: {detail ?? category}</p>
          <p className="mt-3 max-w-xl text-lg leading-relaxed text-ink/85">{p.summary}</p>
          <p className="mt-4 max-w-xl leading-relaxed text-ink/70">
            <span className="font-semibold text-ink">Zakres:</span> {p.scope}
          </p>
          <a
            href={p.url}
            target="_blank"
            rel="noopener noreferrer"
            className="group/btn mt-6 inline-flex min-h-11 items-center gap-2 font-semibold text-ink underline decoration-gold decoration-2 underline-offset-[6px] transition-colors hover:text-gold"
          >
            Zobacz projekt na żywo
            <span className="sr-only">: {p.name} (otwiera się w nowej karcie)</span>
            <Arrow />
          </a>
        </div>
      </Reveal>
    </li>
  )
}
