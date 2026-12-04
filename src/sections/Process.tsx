import { STEPS } from '../data/site'
import type { CSSProperties } from 'react'
import { Reveal, SplitText } from '../components/Reveal'
import { useInView } from '../hooks/useInView'

/** Four steps side by side, joined by a thin cable. */
export function Process() {
  const [listRef, listIn] = useInView<HTMLOListElement>({ threshold: 0.2 })
  return (
    <section aria-labelledby="process-title" className="relative border-t border-line/60 py-20 md:py-28">
      <div className="container-x">
        <div className="grid gap-6 md:grid-cols-12 md:items-end">
          <div className="md:col-span-7">
            <Reveal as="p" className="eyebrow mb-5">
              <span className="text-lime">03</span> — Jak pracujemy
            </Reveal>
            <SplitText
              id="process-title"
              text="Od pierwszej rozmowy do gotowej strony."
              className="text-[2rem] leading-[1.08] md:text-[clamp(2.1rem,4.6vw,4rem)] font-semibold md:leading-[1] tracking-[-0.04em]"
            />
          </div>
          <Reveal className="md:col-span-5" delay={100}>
            <p className="text-base leading-[1.7] text-mist md:text-lg md:leading-relaxed">
              Cztery proste etapy. Zawsze wiesz, na jakim jesteśmy etapie i co wydarzy się dalej.
            </p>
          </Reveal>
        </div>

        <ol ref={listRef} className={`${listIn ? 'is-in' : ''} relative mt-8 grid sm:mt-12 sm:grid-cols-2 sm:gap-4 md:mt-16 lg:grid-cols-4 lg:gap-5`}>
          {/* cable behind the step numbers (desktop) */}
          <span aria-hidden className="draw-x absolute left-8 right-8 top-[3.1rem] hidden h-[3px] rounded-full bg-lime/40 lg:block" />
          {/* vertical cable through the badges (phones) */}
          <span aria-hidden className="draw-y absolute bottom-10 left-[1.3rem] top-10 w-[2px] rounded-full bg-lime/30 sm:hidden" />
          {STEPS.map((s, i) => (
            <Reveal as="li" key={s.no} delay={i * 60} className="relative flex gap-5 border-t border-line py-7 last:border-b sm:block sm:rounded-[22px] sm:border sm:bg-ink sm:p-7">
              <span style={{ '--d': 250 + i * 280 } as CSSProperties} className="pop relative z-[1] flex size-11 shrink-0 items-center justify-center rounded-full border-2 border-lime bg-ink font-display text-sm font-semibold tabular-nums text-lime">
                {s.no}
              </span>
              <div>
                <h3 className="mt-2 text-xl font-semibold tracking-[-0.03em] sm:mt-6 sm:text-2xl">{s.title}</h3>
                <p className="mt-2 leading-relaxed text-mist">{s.body}</p>
              </div>
            </Reveal>
          ))}
        </ol>
      </div>
    </section>
  )
}
