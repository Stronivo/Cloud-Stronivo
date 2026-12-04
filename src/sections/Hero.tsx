import { useEffect, type CSSProperties } from 'react'
import { HeroCable } from '../components/cable/HeroCable'
import { MagneticLink } from '../components/Magnetic'
import { startHeroIntro } from '../intro/heroIntro'
import { CONTACT } from '../data/site'

const delay = (ms: number) => ({ '--d': ms }) as CSSProperties

/**
 * Centered, compact hero: the plug-in animation runs in a band at the top,
 * then the brand, what we do, and how to reach us — all within the first screen.
 */
export function Hero() {
  // In production the engine is already running (inlined in the HTML); this is a no-op
  // then, and the start path for the dev server or if the inline copy failed.
  useEffect(() => startHeroIntro(), [])

  return (
    <section
      id="start"
      aria-labelledby="hero-title"
      className="group relative isolate flex min-h-[88svh] flex-col overflow-hidden md:min-h-[92svh]"
    >
      {/* technical grid — fades towards the edges */}
      <div
        aria-hidden
        className="absolute inset-0 -z-10 opacity-[0.35] [background-image:linear-gradient(to_right,#e6dac5_1px,transparent_1px),linear-gradient(to_bottom,#e6dac5_1px,transparent_1px)] [background-size:96px_96px] [mask-image:radial-gradient(ellipse_70%_60%_at_50%_45%,#000_20%,transparent_75%)]"
      />

      <HeroCable />

      <div className="container-x relative z-10 flex flex-1 flex-col items-center justify-center pb-14 pt-24 text-center md:pb-20 md:pt-28">
        {/* the plug connects inside this band (positioned by the intro engine) */}
        <div data-hero-anchor="" aria-hidden className="h-[7.5rem] w-full md:h-[10rem]" />

        <p className="eyebrow intro-fade mt-4 flex items-center justify-center gap-3 md:mt-6" style={delay(0)}>
          <span className="relative inline-flex size-2">
            <span className="absolute inset-0 rounded-full bg-lime blink" />
          </span>
          Strony internetowe · Żory i Śląsk
        </p>

        <h1 id="hero-title" className="intro-fade mt-5 font-display text-paper md:mt-6" style={delay(80)}>
          <span className="block text-[clamp(3.4rem,16vw,5.2rem)] font-bold leading-[0.9] tracking-[-0.055em] md:text-[clamp(5.5rem,10vw,9.5rem)]">
            Stronivo<span className="text-lime">.</span>
          </span>{' '}
          <span className="mt-4 block text-[clamp(1.25rem,5.4vw,1.7rem)] font-medium leading-[1.15] tracking-[-0.025em] md:mt-5 md:text-[clamp(1.7rem,2.6vw,2.4rem)]">
            Strony internetowe dla firm z Żor i Śląska
          </span>
        </h1>

        <p className="intro-fade mt-6 max-w-[36rem] text-base leading-[1.7] text-mist md:text-lg md:leading-relaxed" style={delay(200)}>
          Podłączamy Twoją firmę do internetu. Projektujemy nowoczesne, szybkie strony, które dobrze wyglądają na telefonie
          i pomagają zdobywać klientów.
        </p>

        <div className="intro-fade mt-9 flex w-full max-w-[20rem] flex-col gap-3 sm:w-auto sm:max-w-none sm:flex-row sm:flex-wrap sm:justify-center md:gap-4" style={delay(320)}>
          <MagneticLink href="#kontakt" className="w-full sm:w-auto">Napisz do nas</MagneticLink>
          <MagneticLink href="#realizacje" variant="ghost" className="w-full sm:w-auto">
            Zobacz realizacje
          </MagneticLink>
        </div>

        <a
          href={`mailto:${CONTACT.email}`}
          className="intro-fade group/m mt-7 inline-flex min-h-11 items-center gap-2.5 rounded-full px-3 text-paper transition-colors hover:text-lime md:mt-7"
          style={delay(420)}
        >
          <svg aria-hidden viewBox="0 0 24 24" className="size-5 text-lime">
            <rect x="3" y="5" width="18" height="14" rx="3" fill="none" stroke="currentColor" strokeWidth="1.8" />
            <path d="M4 7l8 6 8-6" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
          </svg>
          <span className="font-display text-lg font-medium tracking-tight underline decoration-line underline-offset-[6px] transition-colors group-hover/m:decoration-lime">
            {CONTACT.email}
          </span>
        </a>
      </div>
    </section>
  )
}
