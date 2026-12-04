import { useEffect, useRef, type CSSProperties } from 'react'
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

/** Colour scheme per card — light, dark, accent, light — so each one clearly covers the previous. */
const THEMES = [
  { card: 'bg-ink-2 text-paper border-line', muted: 'text-mist', pill: 'border-lime/60 text-lime', panel: 'bg-ink text-lime', tag: 'border-line text-mist' },
  { card: 'bg-paper text-ink border-paper', muted: 'text-ink/70', pill: 'border-gold/70 text-gold', panel: 'bg-ink/[0.06] text-gold', tag: 'border-ink/20 text-ink/70' },
  { card: 'bg-lime text-ink border-lime', muted: 'text-ink/80', pill: 'border-ink/60 text-ink', panel: 'bg-ink/10 text-ink', tag: 'border-ink/30 text-ink/80' },
  { card: 'bg-surface text-paper border-line', muted: 'text-mist', pill: 'border-lime/60 text-lime', panel: 'bg-ink-2 text-lime', tag: 'border-line text-mist' },
]

const TOTAL = String(SERVICES.length).padStart(2, '0')

/**
 * Service cards that stick under the navbar and stack on top of each other while scrolling.
 * Each covered card shrinks and dims a little (progress is written to --p on scroll).
 */
export function Services() {
  const listRef = useRef<HTMLUListElement>(null)

  useEffect(() => {
    const list = listRef.current
    if (!list || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    const cards = Array.from(list.children) as HTMLElement[]
    let raf = 0
    const update = () => {
      raf = 0
      for (let i = 0; i < cards.length - 1; i++) {
        const cur = cards[i].getBoundingClientRect()
        const next = cards[i + 1].getBoundingClientRect()
        // 0 while the next card is still below this one, 1 once it has slid fully over it
        const p = Math.min(1, Math.max(0, (cur.bottom - next.top) / cur.height))
        cards[i].style.setProperty('--p', p.toFixed(3))
      }
    }
    const onScroll = () => {
      if (!raf) raf = requestAnimationFrame(update)
    }
    update()
    window.addEventListener('scroll', onScroll, { passive: true })
    window.addEventListener('resize', onScroll)
    return () => {
      window.removeEventListener('scroll', onScroll)
      window.removeEventListener('resize', onScroll)
      cancelAnimationFrame(raf)
    }
  }, [])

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

        <ul ref={listRef} className="mt-10 md:mt-16">
          {SERVICES.map((s, i) => {
            const t = THEMES[i % THEMES.length]
            return (
              <li
                key={s.no}
                className="stack-card sticky mb-6 last:mb-0 md:mb-10"
                style={{ top: `calc(5.5rem + ${i} * 0.9rem)`, zIndex: i + 1 } as CSSProperties}
              >
                <article
                  className={`stack-inner grid gap-8 overflow-hidden rounded-[26px] border p-6 shadow-[0_-18px_40px_-24px_rgba(36,17,15,0.35)] sm:p-8 md:min-h-[26rem] md:grid-cols-2 md:gap-10 md:p-10 ${t.card}`}
                >
                  <div className="flex flex-col">
                    <div className="flex items-start justify-between gap-4 border-b border-current/15 pb-5 md:pb-7">
                      <p className="flex items-start font-display font-bold leading-none tracking-[-0.04em]" aria-hidden>
                        <span className="num-outline text-[3.4rem] md:text-[5rem]">{s.no}</span>
                        <span className="ml-1 mt-1 text-base opacity-70 md:text-xl">/{TOTAL}</span>
                      </p>
                      <span className={`mt-1 rounded-full border px-3.5 py-1.5 text-[0.7rem] font-semibold uppercase tracking-[0.18em] ${t.pill}`}>
                        {s.short}
                      </span>
                    </div>
                    <h3 className="mt-6 text-[clamp(1.9rem,4vw,3.2rem)] font-bold leading-[1] tracking-[-0.045em] md:mt-auto md:pt-10">
                      {s.title}
                    </h3>
                    <p className={`mt-4 max-w-[30rem] leading-relaxed md:text-lg ${t.muted}`}>{s.body}</p>
                    <ul className="mt-6 hidden flex-wrap gap-2 md:flex" aria-label="Zakres">
                      {s.tags.map((tag) => (
                        <li key={tag} className={`rounded-full border px-3 py-1 text-xs ${t.tag}`}>
                          {tag}
                        </li>
                      ))}
                    </ul>
                  </div>

                  {/* decorative panel with the service icon (desktop) */}
                  <div aria-hidden className={`relative hidden items-center justify-center overflow-hidden rounded-[20px] md:flex ${t.panel}`}>
                    <div className="absolute inset-0 opacity-[0.18] [background-image:linear-gradient(to_right,currentColor_1px,transparent_1px),linear-gradient(to_bottom,currentColor_1px,transparent_1px)] [background-size:48px_48px] [mask-image:radial-gradient(circle_at_50%_50%,#000_10%,transparent_70%)]" />
                    <svg viewBox="0 0 24 24" className="relative size-40 lg:size-48" fill="none" stroke="currentColor" strokeWidth="1.1" strokeLinecap="round" strokeLinejoin="round">
                      {ICONS[i]}
                    </svg>
                  </div>
                </article>
              </li>
            )
          })}
        </ul>
      </div>
    </section>
  )
}
