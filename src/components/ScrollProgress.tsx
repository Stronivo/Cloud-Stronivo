import { useEffect, useRef } from 'react'

/** Thin burgundy line at the very top that fills as the page is scrolled. */
export function ScrollProgress() {
  const bar = useRef<HTMLDivElement>(null)
  useEffect(() => {
    let raf = 0
    const write = () => {
      raf = 0
      const max = document.documentElement.scrollHeight - window.innerHeight
      const p = max > 0 ? Math.min(1, window.scrollY / max) : 0
      bar.current?.style.setProperty('transform', `scaleX(${p.toFixed(4)})`)
    }
    const on = () => {
      if (!raf) raf = requestAnimationFrame(write)
    }
    on()
    window.addEventListener('scroll', on, { passive: true })
    window.addEventListener('resize', on)
    return () => {
      cancelAnimationFrame(raf)
      window.removeEventListener('scroll', on)
      window.removeEventListener('resize', on)
    }
  }, [])
  return <div ref={bar} aria-hidden className="pointer-events-none fixed inset-x-0 top-0 z-[70] h-[3px] origin-left bg-lime" style={{ transform: 'scaleX(0)' }} />
}
