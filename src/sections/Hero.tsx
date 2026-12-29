import { useRef, type CSSProperties, type ReactNode } from 'react'
import { MagneticLink } from '../components/Magnetic'
import { CONTACT, GOOGLE_PROFILE } from '../data/site'
import { Stars } from '../components/Stars'
import { SocialIcons } from '../components/SocialIcons'
import { usePointerVars, useScrollVar } from '../hooks/useMotionVars'

const delay = (ms: number) => ({ '--d': ms }) as CSSProperties

/** One word of the headline: rises out of its own mask, a beat after the previous word. */
const Word = ({ i, children }: { i: number; children: ReactNode }) => (
  <span className="hero-word" style={delay(80 + i * 95)}>
    <span>{children}</span>
  </span>
)

/** The font's full stop has wide side bearings; pulled in so it sits against the word at display size. */
const Dot = () => <span className="-ml-[0.07em]">.</span>

// Bella Italia — a Stronivo concept project (see /realizacje), shown on the devices.
const SHOT = '/work/bellaitalia'
const LAPTOP_SIZES = '(min-width: 1440px) 680px, (min-width: 1024px) 46vw, 92vw'

/**
 * Hero: a big three-line headline on cream, and on a burgundy panel a laptop + phone showing
 * a real Stronivo concept project. On load the headline rises word by word, the laptop settles,
 * the cable plugs in and the screen turns on; afterwards the devices follow the cursor and the scroll.
 */
export function Hero() {
  const section = useRef<HTMLElement>(null)
  const devices = useRef<HTMLDivElement>(null)
  // the devices lean towards the cursor and drift a little slower than the page when scrolling
  usePointerVars(section, devices)
  useScrollVar(devices)

  return (
    <section ref={section} id="start" aria-labelledby="hero-title" className="relative isolate overflow-hidden pt-24 md:pt-28 lg:min-h-[100svh] lg:pt-0">
      {/* burgundy panel with a wavy edge behind the devices (desktop); it stays clear of the nav button at the top */}
      <svg aria-hidden viewBox="0 0 100 100" preserveAspectRatio="none" className="absolute inset-y-0 right-0 -z-10 hidden h-full w-[58%] text-lime lg:block">
        <path className="hx-wave" fill="currentColor" d="M100 0 L100 9 C100 19 52 13 42 32 C33 50 16 54 20 73 C23 87 34 92 30 100 L100 100 Z" />
      </svg>

      <div className="container-x grid items-center gap-y-12 lg:min-h-[100svh] lg:grid-cols-12 lg:gap-x-8 lg:py-28">
        <div className="lg:col-span-7">
          <h1 id="hero-title" className="font-display text-[clamp(2.6rem,11vw,4.2rem)] font-extrabold leading-[0.96] tracking-[-0.045em] [word-spacing:0.04em] lg:text-[clamp(4rem,5.7vw,6.2rem)]">
            <span className="block">
              <Word i={0}>Podłączamy</Word>
            </span>{' '}
            <span className="block">
              <Word i={1}>Twoją</Word> <Word i={2}>firmę</Word>
            </span>{' '}
            <span className="block">
              <Word i={3}>do</Word>{' '}
              <Word i={4}>
                internetu<Dot />
              </Word>
            </span>
          </h1>

          <p className="intro-fade mt-6 max-w-[34rem] text-[1.05rem] leading-[1.6] text-mist md:mt-8 md:text-lg" style={delay(420)}>
            Projektujemy nowoczesne strony internetowe, które pomagają firmom budować profesjonalny wizerunek i docierać do klientów.
          </p>

          <div className="intro-fade mt-8 flex flex-col gap-3 sm:flex-row sm:flex-wrap" style={delay(520)}>
            <MagneticLink href="/uslugi" className="w-full sm:w-auto">
              Poznaj naszą ofertę
            </MagneticLink>
            <MagneticLink href="/realizacje" variant="ghost" className="w-full sm:w-auto">
              Zobacz realizacje
            </MagneticLink>
          </div>

          {GOOGLE_PROFILE.rating && (
            <div className="intro-fade mt-5 flex flex-wrap items-center gap-x-3 gap-y-1" style={delay(580)}>
              <a href="#opinie" className="inline-flex min-h-11 items-center gap-2">
                <Stars value={GOOGLE_PROFILE.rating.value} label={`Ocena ${GOOGLE_PROFILE.rating.value} na 5`} className="text-xl" />
                <span className="font-semibold">
                  {GOOGLE_PROFILE.rating.value.toLocaleString('pl-PL', { minimumFractionDigits: 1 })} w Google
                </span>
                <span className="text-mist">(opinie: {GOOGLE_PROFILE.rating.count})</span>
              </a>
              <a
                href={GOOGLE_PROFILE.reviewUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex min-h-11 items-center font-semibold text-lime underline decoration-lime/30 decoration-2 underline-offset-4 hover:decoration-lime"
              >
                Napisz opinię
                <span className="sr-only"> (otwiera się w nowej karcie)</span>
              </a>
            </div>
          )}

          <div className="intro-fade mt-3" style={delay(600)}>
            <SocialIcons />
          </div>

          <p className="intro-fade mt-4 text-mist" style={delay(620)}>
            Napisz:{' '}
            <a href={`mailto:${CONTACT.email}`} className="font-semibold text-paper underline decoration-lime/40 decoration-2 underline-offset-4 transition-colors hover:text-lime">
              {CONTACT.email}
            </a>
          </p>
        </div>

        <div className="relative pb-14 pt-10 sm:pb-16 lg:col-span-5 lg:pb-0 lg:pt-0">
          {/* phones: full-bleed burgundy band with a wavy top behind the devices */}
          <div aria-hidden className="absolute inset-y-0 -left-[50vw] -right-[50vw] -z-10 bg-lime lg:hidden" />
          <svg aria-hidden viewBox="0 0 400 40" preserveAspectRatio="none" className="absolute bottom-full left-1/2 -z-10 h-7 w-screen -translate-x-1/2 text-lime sm:h-10 lg:hidden">
            <path fill="currentColor" d="M0 40 L0 22 C60 2 120 2 200 18 C280 34 340 34 400 14 L400 40 Z" />
          </svg>
          <div ref={devices} className="hx-par">
            <Devices />
          </div>
          <p className="intro-fade relative mt-12 text-sm text-ink/85 md:mt-14 lg:ml-auto lg:max-w-[22rem] lg:text-right" style={delay(1900)}>
            Na ekranie: Bella Italia, projekt koncepcyjny Stronivo.{' '}
            <a href="/realizacje" className="font-semibold text-ink underline underline-offset-4">
              Zobacz projekt
            </a>
          </p>
        </div>
      </div>
    </section>
  )
}

/** CSS laptop + phone with real screenshots, and the cable plugging into the laptop. */
function Devices() {
  return (
    <div className="relative mx-auto w-full max-w-[44rem] lg:-mr-[6%] lg:ml-0 lg:w-[112%] lg:max-w-none">
      <div className="hx-device relative">
        {/* lid */}
        <div className="relative mx-[7%] rounded-t-[1.1rem] bg-[#1b1514] p-[2.1%] pb-[2.6%] shadow-[0_40px_80px_-30px_rgb(36_17_15/0.6)] ring-1 ring-black/40 md:rounded-t-[1.5rem]">
          <span aria-hidden className="absolute left-1/2 top-[0.9%] size-1 -translate-x-1/2 rounded-full bg-[#3b3330]" />
          <div className="relative aspect-[16/10] overflow-hidden rounded-[0.25rem] bg-paper">
            <picture>
              <source type="image/avif" srcSet={`${SHOT}-desktop-900.avif 900w, ${SHOT}-desktop-1600.avif 1600w`} sizes={LAPTOP_SIZES} />
              <source type="image/webp" srcSet={`${SHOT}-desktop-900.webp 900w, ${SHOT}-desktop-1600.webp 1600w`} sizes={LAPTOP_SIZES} />
              <img
                src={`${SHOT}-desktop-900.webp`}
                width={1600}
                height={1000}
                fetchPriority="high"
                alt="Strona restauracji Bella Italia (projekt koncepcyjny Stronivo) na ekranie laptopa"
                className="size-full object-cover object-top"
              />
            </picture>
            {/* screen is off until the cable plugs in */}
            <div aria-hidden className="hx-off absolute inset-0 bg-[linear-gradient(160deg,#211a19,#0c0908)]" />
          </div>
        </div>
        {/* base */}
        <div aria-hidden className="relative h-[0.95rem] rounded-b-[1.4rem] bg-[linear-gradient(#ece6e0,#bdb5ae_70%,#8f8780)] shadow-[0_26px_40px_-18px_rgb(36_17_15/0.7)] md:h-[1.35rem]">
          <span className="absolute left-1/2 top-0 h-[38%] w-[16%] -translate-x-1/2 rounded-b-lg bg-[#a69d96]" />
        </div>

        {/* cable from the bottom right into the side of the base, with the plug from the logo */}
        <svg aria-hidden viewBox="0 0 300 120" className="pointer-events-none absolute right-[-6%] top-[calc(100%-0.6rem)] w-[30%] overflow-visible md:top-[calc(100%-0.8rem)]">
          <path className="hx-cable" pathLength={1} d="M300 118 C 230 118, 200 6, 120 6 L 62 6" fill="none" stroke="#24110f" strokeWidth="6" strokeLinecap="round" />
          <g className="hx-plug">
            <rect x="30" y="-3" width="36" height="18" rx="4" fill="#d4a24c" />
            <path d="M30 1h-10M30 11h-10" stroke="#d4a24c" strokeWidth="4" strokeLinecap="round" />
          </g>
        </svg>
      </div>

      {/* phone */}
      <div className="hx-phone absolute -bottom-[8%] left-0 w-[21%] sm:left-[1%]">
        <div className="hx-depth">
        <div className="hx-float rounded-[1.2rem] bg-[#1b1514] p-[5%] shadow-[0_30px_60px_-20px_rgb(36_17_15/0.65)] ring-1 ring-black/40 md:rounded-[1.9rem]">
          <div className="relative aspect-[9/19.5] overflow-hidden rounded-[0.9rem] bg-paper md:rounded-[1.45rem]">
            <picture>
              <source type="image/avif" srcSet={`${SHOT}-mobile-200.avif 200w, ${SHOT}-mobile-400.avif 400w`} sizes="(min-width: 1024px) 150px, 22vw" />
              <source type="image/webp" srcSet={`${SHOT}-mobile-200.webp 200w, ${SHOT}-mobile-400.webp 400w`} sizes="(min-width: 1024px) 150px, 22vw" />
              <img
                src={`${SHOT}-mobile-400.webp`}
                width={600}
                height={1298}
                decoding="async"
                alt="Ta sama strona Bella Italia na telefonie"
                className="size-full object-cover object-top"
              />
            </picture>
            <span aria-hidden className="absolute left-1/2 top-[2.4%] h-[3%] w-[30%] -translate-x-1/2 rounded-full bg-black" />
          </div>
        </div>
        </div>
      </div>
    </div>
  )
}
