import { useEffect, useRef, useState } from 'react'
import { NAV } from '../data/site'
import { Logo } from './Logo'
import { MagneticLink } from './Magnetic'

export function Navbar({ path }: { path: string }) {
  const [scrolled, setScrolled] = useState(false)
  const [open, setOpen] = useState(false)
  const toggleRef = useRef<HTMLButtonElement>(null)
  const panelRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 24)
    onScroll()
    window.addEventListener('scroll', onScroll, { passive: true })
    return () => window.removeEventListener('scroll', onScroll)
  }, [])

  // mobile menu: lock scroll, close on Escape, keep focus inside
  useEffect(() => {
    if (!open) return
    const prev = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    // wait for the panel to become visible before moving focus into it
    const t = window.setTimeout(() => panelRef.current?.querySelector<HTMLElement>('a')?.focus(), 60)
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setOpen(false)
        toggleRef.current?.focus()
      }
      if (e.key === 'Tab' && panelRef.current) {
        const items = [toggleRef.current!, ...panelRef.current.querySelectorAll<HTMLElement>('a')]
        const i = items.indexOf(document.activeElement as HTMLElement)
        if (e.shiftKey && i <= 0) {
          e.preventDefault()
          items[items.length - 1].focus()
        } else if (!e.shiftKey && i === items.length - 1) {
          e.preventDefault()
          items[0].focus()
        }
      }
    }
    window.addEventListener('keydown', onKey)
    return () => {
      document.body.style.overflow = prev
      window.clearTimeout(t)
      window.removeEventListener('keydown', onKey)
    }
  }, [open])

  useEffect(() => {
    const mq = window.matchMedia('(min-width: 1024px)')
    const close = () => mq.matches && setOpen(false)
    mq.addEventListener('change', close)
    return () => mq.removeEventListener('change', close)
  }, [])

  return (
    <header className="vt-header intro-fade fixed inset-x-0 top-0 z-50" style={{ '--d': 650 } as React.CSSProperties}>
      <div
        className={`absolute inset-0 -z-10 border-b transition-[background-color,border-color,backdrop-filter] duration-500 ${
          scrolled && !open ? 'border-line/70 bg-ink/95 backdrop-blur-md' : 'border-transparent bg-transparent'
        }`}
      />
      <nav
        aria-label="Główna nawigacja"
        className={`container-x flex items-center justify-between transition-[height] duration-500 ${scrolled ? 'h-16 md:h-[4.5rem]' : 'h-20 md:h-24'}`}
      >
        <a href="/" className={`logo-link relative z-10 text-2xl transition-colors duration-500 md:text-[1.7rem] ${open ? 'text-ink' : ''}`} aria-label="Stronivo — strona główna">
          <Logo />
        </a>

        <ul className="hidden items-center gap-1 lg:flex">
          {NAV.map((n) => (
            <li key={n.id}>
              <a
                href={n.href}
                aria-current={path === n.href ? 'page' : undefined}
                className="group relative rounded-full px-4 py-2 text-[0.92rem] text-mist transition-colors hover:text-paper aria-[current]:text-paper"
              >
                {n.label}
                <span
                  aria-hidden
                  className="absolute inset-x-4 -bottom-0.5 h-px origin-left scale-x-0 bg-lime transition-transform duration-500 ease-out-expo group-hover:scale-x-100 group-aria-[current]:scale-x-100"
                />
              </a>
            </li>
          ))}
        </ul>

        <div className="flex items-center gap-3">
          <MagneticLink href="/kontakt" className="!hidden !min-h-11 !px-6 !text-sm sm:!inline-flex">
            Rozpocznij projekt
          </MagneticLink>
          <button
            ref={toggleRef}
            type="button"
            className={`relative z-10 inline-flex size-12 items-center justify-center rounded-full border transition-colors duration-500 lg:hidden ${open ? 'border-ink/30' : 'border-line'}`}
            aria-expanded={open}
            aria-controls="mobile-menu"
            aria-label={open ? 'Zamknij menu' : 'Otwórz menu'}
            onClick={() => setOpen((o) => !o)}
          >
            <span aria-hidden className="relative block h-3 w-5">
              <span className={`absolute left-0 h-[1.5px] w-5 transition-all duration-500 ease-out-expo ${open ? 'top-1.5 rotate-45 bg-ink' : 'top-0 bg-paper'}`} />
              <span className={`absolute left-0 h-[1.5px] transition-all duration-500 ease-out-expo ${open ? 'top-1.5 w-5 -rotate-45 bg-ink' : 'top-3 w-3 bg-paper'}`} />
            </span>
          </button>
        </div>
      </nav>

      {/* Mobile menu */}
      <div
        id="mobile-menu"
        ref={panelRef}
        aria-hidden={!open}
        className={`menu-panel on-dark fixed inset-0 top-0 -z-10 flex flex-col bg-paper px-5 pb-8 pt-28 text-ink lg:hidden ${open ? 'is-open visible' : 'invisible'}`}
      >
        <ul className="relative flex flex-1 flex-col justify-center gap-1">
          {NAV.map((n, i) => (
            <li key={n.id} className="overflow-hidden">
              <a
                href={n.href}
                aria-current={path === n.href ? 'page' : undefined}
                onClick={() => setOpen(false)}
                className={`flex items-baseline gap-4 py-2 font-display text-[clamp(1.9rem,8.5vw,2.6rem)] font-semibold leading-none tracking-[-0.04em] transition-[transform,color] duration-700 ease-out-expo hover:text-gold aria-[current]:text-gold ${
                  open ? 'translate-y-0' : 'translate-y-full'
                }`}
                style={{ transitionDelay: open ? `${120 + i * 60}ms` : '0ms' }}
              >
                {n.label}
              </a>
            </li>
          ))}
        </ul>
        <div className="relative flex flex-col gap-4 border-t border-ink/15 pt-6">
          <a href="/kontakt" onClick={() => setOpen(false)} className="inline-flex min-h-14 items-center justify-center rounded-full bg-lime font-semibold text-ink">
            Rozpocznij projekt
          </a>
          <a href="mailto:kontakt@stronivo.com" className="text-center text-ink/70">
            kontakt@stronivo.com
          </a>
        </div>
      </div>
    </header>
  )
}
