import { useEffect, useRef, type CSSProperties } from 'react'

/**
 * Hero picture, assembled from layers of the hero photo (1672 × 941) so it can animate:
 * a plug slides into the laptop's port, the screen flashes, and the three website cards
 * (cut out of the photo) glide out of the screen to their exact places — the last frame is the photo.
 *
 * `--u` is one photo pixel (container width / 1672), shared by the HTML and SVG layers.
 */

const W = 1672
const H = 941
const ORIGIN = { x: 1330, y: 500 } // middle of the laptop screen

// bounding boxes of the cut-out cards (see public/img/hero/c*.webp); back to front
const CARDS = [
  { id: 'c3', x: 1204, y: 246, w: 229, h: 389, d: 1000, k: 0.06 },
  { id: 'c2', x: 864, y: 222, w: 432, h: 401, d: 1180, k: 0.12 },
  { id: 'c1', x: 704, y: 204, w: 465, h: 403, d: 1360, k: 0.2 },
]

const u = (n: number) => `calc(var(--u) * ${n})`
const pct = (n: number, of: number) => `${(n / of) * 100}%`

export function HeroScene({ className = '' }: { className?: string }) {
  const root = useRef<HTMLDivElement>(null)

  // Scroll: the cards keep drifting up out of the laptop, each at its own speed.
  useEffect(() => {
    const el = root.current
    if (!el || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let raf = 0
    const update = () => {
      raf = 0
      el.style.setProperty('--sy', Math.min(window.scrollY, window.innerHeight * 1.2).toFixed(0))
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
    <div ref={root} className={`hero-scene relative aspect-[1672/941] ${className}`}>
      <div className="hs-grid absolute inset-0">
        <img
          src="/img/hero/base-1672.webp"
          srcSet="/img/hero/base-900.webp 900w, /img/hero/base-1672.webp 1672w"
          sizes="(min-width: 1024px) 100vw, 112vw"
          width={W}
          height={H}
          alt="Laptop z unoszącymi się projektami stron internetowych"
          fetchPriority="high"
          className="absolute inset-0 size-full"
        />

        {/* screen is off until the plug connects */}
        <div
          aria-hidden
          className="hs-off absolute"
          style={{
            left: pct(1062, W),
            top: pct(285, H),
            width: pct(520, W),
            height: pct(420, H),
            clipPath: 'polygon(16% 11.5%, 97.5% 1.5%, 79.5% 96%, 0.5% 89%)',
          }}
        />

        {/* screen flash when the plug connects */}
        <div
          aria-hidden
          className="hs-flash absolute"
          style={{
            left: pct(1062, W),
            top: pct(285, H),
            width: pct(520, W),
            height: pct(420, H),
            clipPath: 'polygon(18.5% 26.4%, 93.5% 15.5%, 78.8% 89.8%, 2.5% 86.9%)',
          }}
        />

        {/* cable + plug going into the port on the right side of the laptop */}
        <svg aria-hidden viewBox={`0 0 ${W} ${H}`} className="absolute inset-0 size-full overflow-visible">
          <path className="hs-cable" pathLength={1} d="M1760 860 C 1640 860, 1600 712, 1500 708" fill="none" stroke="#231c1c" strokeWidth="9" strokeLinecap="round" />
          <g transform="rotate(-13 1466 712)">
            <g className="hs-plug">
              <rect x="1446" y="705" width="12" height="9" rx="1.5" fill="#bdb6b1" />
              <rect x="1456" y="701" width="44" height="18" rx="5" fill="#9e1b32" />
              <rect x="1460" y="703.5" width="34" height="3" rx="1.5" fill="#fff" fillOpacity="0.3" />
            </g>
          </g>
        </svg>

        {/* website cards */}
        {CARDS.map((c) => (
          <div
            key={c.id}
            aria-hidden
            className="hs-card absolute"
            style={
              {
                left: pct(c.x, W),
                top: pct(c.y, H),
                width: pct(c.w, W),
                height: pct(c.h, H),
                // start a short way back toward the screen, then glide straight to the final spot
                '--dx': u(Math.round((ORIGIN.x - (c.x + c.w / 2)) * 0.3)),
                '--dy': u(Math.round((ORIGIN.y - (c.y + c.h / 2)) * 0.3)),
                '--d': c.d,
                '--k': c.k,
              } as CSSProperties
            }
          >
            <img src={`/img/hero/${c.id}.webp`} alt="" width={c.w} height={c.h} decoding="async" className="size-full" />
          </div>
        ))}
      </div>
    </div>
  )
}
