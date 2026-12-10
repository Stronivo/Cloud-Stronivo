import { useEffect, useRef, type CSSProperties, type ReactNode } from 'react'

/**
 * Hero illustration, drawn in code so it can animate:
 * the cable draws in, the plug seats in the laptop, the screen lights up and three
 * website cards fly out of it and settle in a fan (the end state matches the hero photo).
 *
 * Everything sits on a 1600 × 1100 grid; `--u` is one grid unit (container query width / 1600),
 * so the SVG layer and the HTML layer line up at any size.
 */

const SCREEN = { x: 585, y: 325, w: 810, h: 470 }
const SCREEN_C = { x: SCREEN.x + SCREEN.w / 2, y: SCREEN.y + SCREEN.h / 2 }

type Card = { x: number; y: number; w: number; h: number; ry: number; z: number; d: number; k: number; float: string; body: ReactNode }

const CARDS: Card[] = [
  {
    x: 210, y: 190, w: 640, h: 410, ry: 20, z: 3, d: 1500, k: 0.35, float: '7s',
    body: <img src="/work/easybusy-desktop-900.webp" alt="" width={900} height={563} decoding="async" className="size-full object-cover object-top" />,
  },
  {
    x: 770, y: 140, w: 470, h: 345, ry: 16, z: 2, d: 1680, k: 0.2, float: '8s',
    body: <img src="/work/bellaitalia-desktop-900.webp" alt="" width={900} height={563} decoding="async" className="size-full object-cover object-top" />,
  },
  {
    x: 1100, y: 185, w: 400, h: 310, ry: 12, z: 1, d: 1860, k: 0.1, float: '6.5s',
    body: <MiniSite />,
  },
]

const u = (n: number) => `calc(var(--u) * ${n})`

/** A tiny abstract website: nav, headline, button, image block. */
function MiniSite() {
  return (
    <div className="flex size-full flex-col gap-[7%] bg-[#fbf6ec] p-[8%]">
      <div className="flex items-center justify-between">
        <span className="h-[6%] min-h-1 w-[28%] rounded-full bg-[#24110f]" />
        <span className="flex w-[30%] justify-between">
          <i className="h-1 w-[22%] rounded-full bg-[#5e5049]/40" />
          <i className="h-1 w-[22%] rounded-full bg-[#5e5049]/40" />
          <i className="h-1 w-[22%] rounded-full bg-[#5e5049]/40" />
        </span>
      </div>
      <div className="flex flex-1 gap-[8%]">
        <div className="flex w-1/2 flex-col justify-center gap-[10%]">
          <i className="h-[12%] w-full rounded bg-[#24110f]" />
          <i className="h-[12%] w-[75%] rounded bg-[#24110f]" />
          <i className="h-[6%] w-[90%] rounded bg-[#5e5049]/35" />
          <i className="h-[14%] w-[55%] rounded-full bg-[#9e1b32]" />
        </div>
        <div className="w-1/2 rounded-lg bg-[linear-gradient(160deg,#d4a24c,#9e1b32)] opacity-90" />
      </div>
    </div>
  )
}

export function HeroScene() {
  const root = useRef<HTMLDivElement>(null)

  // Scroll: the cards drift apart (each at its own speed) as the hero scrolls away.
  useEffect(() => {
    const el = root.current
    if (!el || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let raf = 0
    const update = () => {
      raf = 0
      const y = Math.min(window.scrollY, window.innerHeight * 1.2)
      el.style.setProperty('--sy', y.toFixed(0))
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
    <div ref={root} className="hero-scene relative aspect-[16/11] w-full" role="img" aria-label="Kabel z wtyczką podłącza laptopa, z którego ekranu wychodzą projekty stron internetowych">
      <div className="hs-grid absolute inset-0">
        {/* SVG layer: ribbon, shadow, laptop body, cable + plug */}
        <svg viewBox="0 0 1600 1100" className="absolute inset-0 size-full overflow-visible" aria-hidden>
          <defs>
            <linearGradient id="hs-ribbon" x1="0" y1="0" x2="1" y2="0">
              <stop offset="0" stopColor="#9e1b32" stopOpacity="0" />
              <stop offset="0.25" stopColor="#9e1b32" stopOpacity="0.85" />
              <stop offset="1" stopColor="#7d1426" />
            </linearGradient>
            <linearGradient id="hs-alu" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#e7e0da" />
              <stop offset="1" stopColor="#b3a8a0" />
            </linearGradient>
            <linearGradient id="hs-lid" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stopColor="#3a3434" />
              <stop offset="1" stopColor="#151213" />
            </linearGradient>
            <radialGradient id="hs-shadow">
              <stop offset="0" stopColor="#24110f" stopOpacity="0.28" />
              <stop offset="1" stopColor="#24110f" stopOpacity="0" />
            </radialGradient>
          </defs>

          {/* ribbons behind everything */}
          <path className="hs-ribbon" pathLength={1} d="M-120 800 C 260 640, 560 980, 980 760 S 1460 300, 1760 240" fill="none" stroke="url(#hs-ribbon)" strokeWidth="64" strokeLinecap="round" />

          {/* floor shadow */}
          <ellipse cx="990" cy="905" rx="640" ry="46" fill="url(#hs-shadow)" />

          {/* lid */}
          <rect x="560" y="300" width="860" height="520" rx="28" fill="url(#hs-lid)" />
          <rect x={SCREEN.x - 4} y={SCREEN.y - 4} width={SCREEN.w + 8} height={SCREEN.h + 8} rx="10" fill="#0b090a" />
          <circle cx="990" cy="313" r="4" fill="#2c2829" />
          {/* base */}
          <path d="M470 818 H1510 L1566 862 Q1570 878 1548 878 H432 Q410 878 414 862 Z" fill="url(#hs-alu)" />
          <path d="M470 818 H1510 L1520 826 H460 Z" fill="#ffffff" fillOpacity="0.55" />
          <rect x="925" y="818" width="130" height="12" rx="6" fill="#9c918a" />
          {/* port + status light */}
          <rect x="426" y="846" width="26" height="14" rx="3" fill="#2a2526" />
          <circle className="hs-led" cx="486" cy="838" r="5" />

          {/* cable (drawn) + data pulse */}
          <path className="hs-cable" pathLength={1} d="M110 1700 C 120 1150, 220 853, 340 853 H 372" fill="none" stroke="#7d1426" strokeWidth="16" strokeLinecap="round" />
          <path className="hs-pulse" pathLength={1} d="M110 1700 C 120 1150, 220 853, 340 853 H 372" fill="none" stroke="#fbf6ec" strokeWidth="4" strokeLinecap="round" />
          {/* plug */}
          <g className="hs-plug">
            <rect x="360" y="832" width="62" height="42" rx="10" fill="#9e1b32" />
            <rect x="366" y="838" width="50" height="6" rx="3" fill="#ffffff" fillOpacity="0.25" />
            <rect x="422" y="845" width="14" height="16" rx="2" fill="#c9c2bb" />
          </g>
        </svg>

        {/* screen */}
        <div
          className="hs-screen absolute overflow-hidden rounded-[0.4cqw]"
          style={{ left: u(SCREEN.x), top: u(SCREEN.y), width: u(SCREEN.w), height: u(SCREEN.h) }}
        >
          <div className="absolute inset-0 bg-[radial-gradient(120%_90%_at_30%_20%,#fff_0%,#f3ead8_55%,#e6d6c4_100%)]" />
          <div className="absolute inset-x-[6%] top-[8%] flex items-center justify-between">
            <span className="h-[1.1cqw] w-[14%] rounded-full bg-[#24110f]/80" />
            <span className="h-[1.1cqw] w-[10%] rounded-full bg-[#9e1b32]" />
          </div>
          <div className="absolute bottom-[10%] left-[6%] w-[40%] space-y-[0.9cqw]">
            <span className="block h-[1.6cqw] w-full rounded bg-[#24110f]/80" />
            <span className="block h-[1.6cqw] w-3/4 rounded bg-[#24110f]/80" />
            <span className="block h-[0.8cqw] w-5/6 rounded bg-[#5e5049]/30" />
          </div>
          <div className="hs-screen-off absolute inset-0 bg-[#0d0b0c]" />
        </div>

        {/* website cards that fly out of the screen */}
        {CARDS.map((c, i) => {
          const dx = SCREEN_C.x - (c.x + c.w / 2)
          const dy = SCREEN_C.y - (c.y + c.h / 2)
          return (
            <div
              key={i}
              className="hs-card absolute"
              style={
                {
                  left: u(c.x),
                  top: u(c.y),
                  width: u(c.w),
                  height: u(c.h),
                  zIndex: c.z,
                  '--dx': u(dx),
                  '--dy': u(dy),
                  '--ry': `${c.ry}deg`,
                  '--d': c.d,
                  '--k': c.k,
                } as CSSProperties
              }
            >
              <div className="hs-float size-full" style={{ '--dur': c.float } as CSSProperties}>
                <div className="flex size-full flex-col overflow-hidden rounded-[1cqw] border border-white/70 bg-white/90 shadow-[0_3cqw_6cqw_-2cqw_rgb(36_17_15/0.35)] backdrop-blur">
                  <div className="flex h-[9%] shrink-0 items-center gap-[1.5%] px-[3%]">
                    <i className="aspect-square h-[32%] rounded-full bg-[#e0796b]" />
                    <i className="aspect-square h-[32%] rounded-full bg-[#e8b84f]" />
                    <i className="aspect-square h-[32%] rounded-full bg-[#7cbf6b]" />
                    <span className="ml-auto flex h-[34%] w-[5%] flex-col justify-between">
                      <i className="h-px w-full bg-[#5e5049]/60" />
                      <i className="h-px w-full bg-[#5e5049]/60" />
                      <i className="h-px w-full bg-[#5e5049]/60" />
                    </span>
                  </div>
                  <div className="min-h-0 flex-1 overflow-hidden">{c.body}</div>
                </div>
              </div>
            </div>
          )
        })}
      </div>
    </div>
  )
}
