import { useEffect, useRef } from 'react'

const ITEMS = [
  'Strony internetowe',
  'Strony WWW',
  'Landing page',
  'Odświeżanie stron',
  'SEO i szybkość',
  'Strony pod telefon',
  'Żory',
  'Rybnik',
  'Jastrzębie-Zdrój',
  'Katowice',
  'Śląsk',
]

/**
 * Scrolling band of what we do and where — decorative, the same words are real content below.
 * Drifts slowly on its own; scrolling the page speeds it up and flips its direction.
 */
export function Marquee() {
  const track = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const el = track.current
    if (!el || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    el.style.animation = 'none' // JS takes over from the CSS fallback
    let x = 0
    let dir = 1
    let boost = 0
    let lastY = window.scrollY
    let last = performance.now()
    let raf = 0
    const frame = (now: number) => {
      const dt = Math.min(64, now - last)
      last = now
      const y = window.scrollY
      const dy = y - lastY
      lastY = y
      if (dy !== 0) {
        dir = dy > 0 ? 1 : -1
        boost = Math.min(18, boost + Math.abs(dy) * 0.08)
      }
      boost *= 0.92
      const half = el.scrollWidth / 2
      x -= dir * (0.045 * dt + boost)
      if (half > 0) x = ((x % half) - half) % half // keep within [-half, 0)
      el.style.transform = `translate3d(${x.toFixed(1)}px,0,0) skewX(${(-dir * boost * 0.9).toFixed(2)}deg)`
      raf = requestAnimationFrame(frame)
    }
    raf = requestAnimationFrame(frame)
    return () => cancelAnimationFrame(raf)
  }, [])

  const row = (
    <div className="flex shrink-0 items-center">
      {ITEMS.map((t) => (
        <span key={t} className="flex items-center">
          <span className="whitespace-nowrap px-5 font-display text-[clamp(1.15rem,2.4vw,1.6rem)] font-medium tracking-[-0.02em] text-paper md:px-7">
            {t}
          </span>
          <svg viewBox="0 0 40 24" className="h-4 w-7 shrink-0 md:h-5 md:w-8">
            <path d="M0 12 H22" stroke="#9e1b32" strokeWidth="3" strokeLinecap="round" />
            <rect x="20" y="5" width="12" height="14" rx="3" fill="#9e1b32" />
            <path d="M32 9 h6 M32 15 h6" stroke="#9e1b32" strokeWidth="2" strokeLinecap="round" />
          </svg>
        </span>
      ))}
    </div>
  )
  return (
    <div aria-hidden className="overflow-hidden border-y border-line/70 bg-ink-2 py-4 md:py-5">
      <div ref={track} className="marquee flex w-max will-change-transform">
        {row}
        {row}
      </div>
    </div>
  )
}
