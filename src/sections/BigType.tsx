import { useEffect, useRef } from 'react'

const ROW_A = 'Strony internetowe · Landing page · Odświeżanie stron · SEO · '
const ROW_B = 'Żory · Rybnik · Jastrzębie-Zdrój · Katowice · Śląsk · '

/** Two rows of huge type that slide in opposite directions as you scroll past (decorative). */
export function BigType() {
  const box = useRef<HTMLDivElement>(null)
  const a = useRef<HTMLDivElement>(null)
  const b = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let raf = 0
    const update = () => {
      raf = 0
      const el = box.current
      if (!el) return
      const r = el.getBoundingClientRect()
      const vh = window.innerHeight
      if (r.bottom < -200 || r.top > vh + 200) return
      const p = (vh - r.top) / (vh + r.height) // 0 entering .. 1 leaving
      const w = window.innerWidth
      if (a.current) a.current.style.transform = `translate3d(${(-p * w * 0.9).toFixed(1)}px,0,0)`
      if (b.current) b.current.style.transform = `translate3d(${(-w * 0.9 + p * w * 0.9).toFixed(1)}px,0,0)`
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

  const cls =
    'whitespace-nowrap font-display text-[clamp(3.6rem,11vw,10rem)] font-bold leading-[1.05] tracking-[-0.05em] will-change-transform'
  return (
    <div ref={box} aria-hidden className="overflow-hidden border-t border-line/60 py-14 md:py-24">
      <div ref={a} className={`${cls} text-paper`}>
        {ROW_A.repeat(3)}
      </div>
      <div ref={b} className={`${cls} outline-text text-lime`}>
        {ROW_B.repeat(4)}
      </div>
    </div>
  )
}
