import { useEffect, useRef } from 'react'
import { Reveal } from '../components/Reveal'

const STATS = [
  { n: 100, suffix: '%', label: 'stron dopasowanych do telefonu' },
  { n: 4, suffix: '', label: 'etapy — od rozmowy do publikacji' },
  { n: 4, suffix: '', label: 'miasta: Żory, Rybnik, Jastrzębie, Katowice' },
  { n: 1, suffix: '', label: 'osoba do kontaktu przez cały projekt' },
]

/**
 * Big numbers that count up when scrolled into view.
 * The server HTML holds the final values; the count only starts in the browser.
 */
export function Stats() {
  const listRef = useRef<HTMLUListElement>(null)

  useEffect(() => {
    const list = listRef.current
    if (!list || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    if (list.getBoundingClientRect().top < window.innerHeight) return // already visible — keep final values
    const nums = Array.from(list.querySelectorAll<HTMLElement>('[data-count]'))
    nums.forEach((el) => (el.textContent = '0'))
    let raf = 0
    const io = new IntersectionObserver(
      (entries) => {
        if (!entries.some((e) => e.isIntersecting)) return
        io.disconnect()
        const start = performance.now()
        const tick = (now: number) => {
          let running = false
          nums.forEach((el, i) => {
            const t = Math.min(1, Math.max(0, (now - start - i * 120) / 1400))
            if (t < 1) running = true
            const eased = 1 - Math.pow(1 - t, 4)
            el.textContent = String(Math.round(Number(el.dataset.count) * eased))
          })
          if (running) raf = requestAnimationFrame(tick)
        }
        raf = requestAnimationFrame(tick)
      },
      { threshold: 0.4 },
    )
    io.observe(list)
    return () => {
      io.disconnect()
      cancelAnimationFrame(raf)
    }
  }, [])

  return (
    <section aria-label="Stronivo w liczbach" className="border-t border-line/60 py-16 md:py-24">
      <ul ref={listRef} className="container-x grid grid-cols-2 gap-x-6 gap-y-12 lg:grid-cols-4">
        {STATS.map((s, i) => (
          <Reveal as="li" key={s.label} delay={i * 90} className="border-t border-line pt-6">
            <p className="font-display text-[clamp(3.2rem,9vw,6.5rem)] font-bold leading-[0.9] tracking-[-0.06em] text-lime tabular-nums">
              <span data-count={s.n}>{s.n}</span>
              {s.suffix}
            </p>
            <p className="mt-4 max-w-[15rem] text-sm leading-relaxed text-mist md:text-base">{s.label}</p>
          </Reveal>
        ))}
      </ul>
    </section>
  )
}
