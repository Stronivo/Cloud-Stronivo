import { useEffect, useRef, type CSSProperties } from 'react'
import { MagneticLink } from '../components/Magnetic'
import { CONTACT } from '../data/site'

const delay = (ms: number) => ({ '--d': ms }) as CSSProperties

const IMG_SRCSET = '/img/hero-720.webp 720w, /img/hero-1100.webp 1100w, /img/hero-1672.webp 1672w'

/**
 * Light, simple hero: the laptop illustration fills the right side, the brand and the
 * motto sit on the empty cream space on the left. On phones the text comes first,
 * then the picture.
 */
export function Hero() {
  // Scroll: the text drifts up and fades, the picture zooms in slowly (parallax).
  const content = useRef<HTMLDivElement>(null)
  const img = useRef<HTMLImageElement>(null)
  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let raf = 0
    const update = () => {
      raf = 0
      const y = window.scrollY
      const vh = window.innerHeight
      if (y > vh * 1.3) return
      const p = Math.min(1, y / vh)
      const c = content.current
      if (c && window.innerWidth >= 1024) {
        c.style.translate = `0 ${(y * 0.3).toFixed(1)}px`
        c.style.opacity = String(1 - p * 1.1)
      }
      const i = img.current
      if (i && window.innerWidth >= 1024) {
        i.style.translate = `0 ${(y * 0.12).toFixed(1)}px`
        i.style.scale = String(1 + p * 0.08)
      } else if (i) {
        i.style.scale = String(1 + p * 0.12)
      }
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
      className="relative isolate flex flex-col overflow-hidden lg:min-h-[100svh] lg:justify-center"
    >
      {/* picture: background on desktop, its own block under the text on phones */}
      <div className="hero-img relative order-1 -z-10 mt-[4.5rem] md:mt-20 lg:order-none lg:mt-0 overflow-hidden lg:absolute lg:inset-0">
        <img
          ref={img}
          src="/img/hero-1100.webp"
          srcSet={IMG_SRCSET}
          sizes="100vw"
          width={1672}
          height={941}
          alt="Laptop z unoszącymi się projektami stron internetowych"
          fetchPriority="high"
          decoding="async"
          className="h-auto w-full will-change-transform lg:h-full lg:object-cover lg:object-[85%_50%]"
        />
        {/* cream fade so the text on the left stays easy to read */}
        <div
          aria-hidden
          className="absolute inset-0 hidden bg-[linear-gradient(90deg,var(--color-ink)_0%,rgb(251_246_236/0.92)_30%,rgb(251_246_236/0.4)_48%,transparent_62%)] lg:block"
        />
        <div aria-hidden className="absolute inset-x-0 bottom-0 h-10 bg-gradient-to-t from-ink to-transparent lg:h-24" />
      </div>

      <div className="container-x relative order-2 w-full pb-10 pt-1 md:pt-4 lg:order-none lg:pb-24 lg:pt-28">
        <div ref={content} className="max-w-[34rem] will-change-transform xl:max-w-[38rem]">
          <p className="eyebrow intro-fade flex items-center gap-3" style={delay(0)}>
            <span className="relative inline-flex size-2">
              <span className="absolute inset-0 rounded-full bg-lime blink" />
            </span>
            Strony internetowe · Żory i Śląsk
          </p>

          <h1 id="hero-title" className="mt-3 font-display text-paper md:mt-6">
            <span className="block text-[clamp(3.2rem,15vw,5.4rem)] font-bold leading-[0.9] tracking-[-0.055em] lg:text-[clamp(5.5rem,8.4vw,8.5rem)]">
              {'Stronivo'.split('').map((ch, i) => (
                <span key={i} className="hero-letter" style={{ '--i': i } as CSSProperties}>
                  <span>{ch}</span>
                </span>
              ))}
              <span className="hero-letter text-lime" style={{ '--i': 8 } as CSSProperties}>
                <span>.</span>
              </span>
            </span>{' '}
            <span
              className="intro-fade mt-3 block text-[clamp(1.4rem,6vw,2rem)] md:mt-5 font-medium leading-[1.12] tracking-[-0.03em] lg:text-[clamp(2rem,2.8vw,2.7rem)]"
              style={delay(350)}
            >
              Podłączamy Twoją firmę <span className="text-lime">do internetu.</span>
            </span>
          </h1>

          <p className="intro-fade mt-4 max-w-[30rem] text-[0.95rem] leading-[1.6] md:mt-6 md:text-base text-mist md:text-lg md:leading-relaxed" style={delay(480)}>
            Nowoczesne, szybkie strony internetowe dla firm z Żor i Śląska — dobrze wyglądają na telefonie i pomagają
            zdobywać klientów.
          </p>

          <div className="intro-fade mt-6 flex flex-col gap-3 md:mt-8 sm:flex-row sm:flex-wrap md:gap-4" style={delay(600)}>
            <MagneticLink href="#kontakt" className="w-full sm:w-auto">Napisz do nas</MagneticLink>
            <MagneticLink href="#realizacje" variant="ghost" className="w-full sm:w-auto">
              Zobacz realizacje
            </MagneticLink>
          </div>

          <a
            href={`mailto:${CONTACT.email}`}
            className="intro-fade mt-3 inline-flex min-h-11 md:mt-6 items-center gap-2.5 text-paper transition-colors hover:text-lime"
            style={delay(700)}
          >
            <svg aria-hidden viewBox="0 0 24 24" className="size-5 text-lime">
              <rect x="3" y="5" width="18" height="14" rx="3" fill="none" stroke="currentColor" strokeWidth="1.8" />
              <path d="M4 7l8 6 8-6" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
            </svg>
            <span className="font-display text-lg font-medium tracking-tight underline decoration-line underline-offset-4">
              {CONTACT.email}
            </span>
          </a>
        </div>
      </div>
    </section>
  )
}
