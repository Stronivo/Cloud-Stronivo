import { type CSSProperties } from 'react'
import { HeroScene } from '../components/HeroScene'
import { MagneticLink } from '../components/Magnetic'
import { CONTACT } from '../data/site'

const delay = (ms: number) => ({ '--d': ms }) as CSSProperties

/**
 * Hero: brand and motto on the left, the animated "plug in → websites fly out" scene on the right
 * (on phones the scene comes first, under the navbar).
 */
export function Hero() {
  return (
    <section
      id="start"
      aria-labelledby="hero-title"
      className="relative isolate flex flex-col overflow-hidden bg-[radial-gradient(70%_60%_at_75%_45%,#fffaf2_0%,transparent_70%)] lg:min-h-[100svh] lg:justify-center"
    >
      <div className="pointer-events-none order-1 mt-[4.5rem] w-full overflow-hidden md:mt-20 lg:absolute lg:right-[1%] lg:top-1/2 lg:order-none lg:mt-0 lg:w-[56%] lg:-translate-y-[44%] lg:overflow-visible xl:right-[3%] xl:w-[53%]">
        <div className="mx-auto w-[112%] -translate-x-[6%] lg:w-full lg:translate-x-0">
          <HeroScene />
        </div>
      </div>

      <div className="container-x relative order-2 w-full pb-10 pt-1 md:pt-4 lg:order-none lg:pb-24 lg:pt-28">
        <div className="relative z-10 max-w-[34rem] lg:max-w-[30rem] xl:max-w-[34rem]">
          <p className="eyebrow intro-fade flex items-center gap-3" style={delay(0)}>
            <span className="relative inline-flex size-2">
              <span className="absolute inset-0 rounded-full bg-lime blink" />
            </span>
            Strony internetowe · Żory i Śląsk
          </p>

          <h1 id="hero-title" className="intro-fade mt-3 font-display text-paper md:mt-6" style={delay(80)}>
            <span className="block text-[clamp(3.2rem,15vw,5.4rem)] font-bold leading-[0.9] tracking-[-0.055em] lg:text-[clamp(5rem,7.4vw,7.6rem)]">
              Stronivo<span className="text-lime">.</span>
            </span>{' '}
            <span
              className="mt-3 block text-[clamp(1.4rem,6vw,2rem)] md:mt-5 font-medium leading-[1.12] tracking-[-0.03em] lg:text-[clamp(2rem,2.8vw,2.7rem)]"
            >
              Podłączamy Twoją firmę <span className="text-lime">do internetu.</span>
            </span>
          </h1>

          <p className="intro-fade mt-4 max-w-[30rem] text-[0.95rem] leading-[1.6] md:mt-6 md:text-base text-mist md:text-lg md:leading-relaxed" style={delay(480)}>
            Nowoczesne, szybkie strony internetowe dla firm z Żor i Śląska — dobrze wyglądają na telefonie i pomagają
            zdobywać klientów.
          </p>

          <div className="intro-fade mt-6 flex flex-col gap-3 md:mt-8 sm:flex-row sm:flex-wrap md:gap-4" style={delay(600)}>
            <MagneticLink href="/kontakt" className="w-full sm:w-auto">Napisz do nas</MagneticLink>
            <MagneticLink href="/realizacje" variant="ghost" className="w-full sm:w-auto">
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
