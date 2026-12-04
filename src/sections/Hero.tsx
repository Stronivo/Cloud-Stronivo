import { useEffect, useRef, type CSSProperties } from 'react'
import { HeroCable } from '../components/cable/HeroCable'
import { MagneticLink } from '../components/Magnetic'
import { startHeroIntro } from '../intro/heroIntro'
import { CONTACT } from '../data/site'

const delay = (ms: number) => ({ '--d': ms }) as CSSProperties

/** What people around here type into Google — floats around the hero on wide screens. */
const SEARCHES = [
  { q: 'strony internetowe Żory', pos: 'left-[5%] top-[40%]', d: 200, dur: '6.5s' },
  { q: 'strona dla restauracji', pos: 'right-[4%] top-[36%]', d: 420, dur: '7.5s' },
  { q: 'landing page Rybnik', pos: 'left-[7%] bottom-[20%]', d: 640, dur: '7s' },
  { q: 'strona www Katowice', pos: 'right-[6%] bottom-[26%]', d: 860, dur: '6s' },
]

/**
 * Centered, compact hero: the plug-in animation runs in a band at the top,
 * then the brand, what we do, and how to reach us — all within the first screen.
 */
export function Hero() {
  // In production the engine is already running (inlined in the HTML); this is a no-op
  // then, and the start path for the dev server or if the inline copy failed.
  useEffect(() => startHeroIntro(), [])

  // Scroll-out: the text drifts up, shrinks and fades; search bubbles fly off at their own speeds.
  const content = useRef<HTMLDivElement>(null)
  const pills = useRef<HTMLDivElement>(null)
  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let raf = 0
    const update = () => {
      raf = 0
      const y = window.scrollY
      const vh = window.innerHeight
      if (y > vh * 1.2) return
      const p = Math.min(1, y / (vh * 0.9))
      const c = content.current
      if (c) {
        c.style.translate = `0 ${(y * 0.35).toFixed(1)}px`
        c.style.scale = String(1 - p * 0.08)
        c.style.opacity = String(1 - p * 0.9)
        c.style.filter = p > 0.02 ? `blur(${(p * 6).toFixed(2)}px)` : ''
      }
      pills.current?.querySelectorAll<HTMLElement>('.search-pill').forEach((el, i) => {
        const speed = [-0.55, -0.9, -0.35, -0.7][i % 4]
        el.style.translate = `0 ${(y * speed).toFixed(1)}px`
      })
    }
    const onScroll = () => {
      if (!raf) raf = requestAnimationFrame(update)
    }
    window.addEventListener('scroll', onScroll, { passive: true })
    return () => {
      window.removeEventListener('scroll', onScroll)
      cancelAnimationFrame(raf)
    }
  }, [])

  return (
    <section
      id="start"
      aria-labelledby="hero-title"
      className="group relative isolate flex min-h-[88svh] flex-col overflow-hidden md:min-h-[92svh]"
    >
      {/* technical grid — fades towards the edges */}
      <div
        aria-hidden
        className="absolute inset-0 -z-10 opacity-[0.35] [background-image:linear-gradient(to_right,#e6dac5_1px,transparent_1px),linear-gradient(to_bottom,#e6dac5_1px,transparent_1px)] [background-size:96px_96px] [mask-image:radial-gradient(ellipse_70%_60%_at_50%_45%,#000_20%,transparent_75%)]"
      />

      <HeroCable />

      {/* floating search bubbles (decorative, wide screens only) */}
      <div ref={pills} aria-hidden className="pointer-events-none absolute inset-0 z-[5] hidden xl:block">
        {SEARCHES.map((p) => (
          <span key={p.q} className={`search-pill absolute ${p.pos}`} style={{ '--d': p.d, '--dur': p.dur } as CSSProperties}>
            <span className="flex items-center gap-2.5 rounded-full border border-line bg-ink/85 py-2 pl-3 pr-4 text-sm text-paper shadow-[0_18px_40px_-22px_rgb(36_17_15/0.45)] backdrop-blur">
              <span className="ping relative size-2 rounded-full bg-lime text-lime" />
              {p.q}
              <span className="flex items-center gap-1 text-mist">
                <svg viewBox="0 0 24 24" className="size-3.5 text-lime" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round">
                  <circle cx="11" cy="11" r="6.5" />
                  <path d="m16 16 4 4" />
                </svg>
                szukane w Google
              </span>
            </span>
          </span>
        ))}
      </div>

      <div className="container-x relative z-10 flex flex-1 flex-col items-center justify-center pb-14 pt-24 text-center md:pb-20 md:pt-28">
        {/* the plug connects inside this band (positioned by the intro engine) */}
        <div data-hero-anchor="" aria-hidden className="h-[7.5rem] w-full md:h-[10rem]" />

        <div ref={content} className="flex flex-col items-center will-change-transform">
        <p className="eyebrow intro-fade mt-4 flex items-center justify-center gap-3 md:mt-6" style={delay(0)}>
          <span className="relative inline-flex size-2">
            <span className="absolute inset-0 rounded-full bg-lime blink" />
          </span>
          Strony internetowe · Żory i Śląsk
        </p>

        <h1 id="hero-title" className="intro-fade mt-5 font-display text-paper md:mt-6" style={delay(80)}>
          <span className="block text-[clamp(3.4rem,16vw,5.2rem)] font-bold leading-[0.9] tracking-[-0.055em] md:text-[clamp(5.5rem,10vw,9.5rem)]">
            {'Stronivo'.split('').map((ch, i) => (
              <span key={i} className="hero-letter" style={{ '--i': i } as CSSProperties}>
                <span>{ch}</span>
              </span>
            ))}
            <span className="hero-letter text-lime" style={{ '--i': 8 } as CSSProperties}>
              <span>.</span>
            </span>
          </span>{' '}
          <span className="mt-4 block text-[clamp(1.25rem,5.4vw,1.7rem)] font-medium leading-[1.15] tracking-[-0.025em] md:mt-5 md:text-[clamp(1.7rem,2.6vw,2.4rem)]">
            Strony internetowe dla firm z Żor i Śląska
          </span>
        </h1>

        <a
          href={`mailto:${CONTACT.email}`}
          className="intro-fade group/m mt-5 inline-flex min-h-11 items-center gap-2.5 rounded-full border border-line bg-ink-2/70 px-5 text-paper transition-colors hover:border-lime/50 hover:text-lime md:mt-6"
          style={delay(140)}
        >
          <svg aria-hidden viewBox="0 0 24 24" className="size-5 text-lime">
            <rect x="3" y="5" width="18" height="14" rx="3" fill="none" stroke="currentColor" strokeWidth="1.8" />
            <path d="M4 7l8 6 8-6" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
          </svg>
          <span className="font-display text-lg font-medium tracking-tight">
            {CONTACT.email}
          </span>
        </a>

        <p className="intro-fade mt-6 max-w-[36rem] text-base leading-[1.7] text-mist md:text-lg md:leading-relaxed" style={delay(200)}>
          Podłączamy Twoją firmę do internetu. Projektujemy nowoczesne, szybkie strony, które dobrze wyglądają na telefonie
          i pomagają zdobywać klientów.
        </p>

        <div className="intro-fade mt-9 flex w-full max-w-[20rem] flex-col gap-3 sm:w-auto sm:max-w-none sm:flex-row sm:flex-wrap sm:justify-center md:gap-4" style={delay(320)}>
          <MagneticLink href="#kontakt" className="w-full sm:w-auto">Napisz do nas</MagneticLink>
          <MagneticLink href="#realizacje" variant="ghost" className="w-full sm:w-auto">
            Zobacz realizacje
          </MagneticLink>
        </div>
        </div>

      </div>
    </section>
  )
}
