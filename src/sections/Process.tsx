import { STEPS } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'

/** Four steps side by side, joined by a thin cable. */
export function Process() {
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
              className="text-[clamp(2.1rem,4.6vw,4rem)] font-semibold leading-[1] tracking-[-0.04em]"
            />
          </div>
          <Reveal className="md:col-span-5" delay={100}>
            <p className="text-lg leading-relaxed text-mist">
              Cztery proste etapy. Zawsze wiesz, na jakim jesteśmy etapie i co wydarzy się dalej.
            </p>
          </Reveal>
        </div>

        <ol className="relative mt-12 grid gap-4 sm:grid-cols-2 md:mt-16 lg:grid-cols-4 lg:gap-5">
          {/* cable behind the step numbers (desktop) */}
          <span aria-hidden className="absolute left-8 right-8 top-[3.1rem] hidden h-[3px] rounded-full bg-lime/25 lg:block" />
          {STEPS.map((s, i) => (
            <Reveal as="li" key={s.no} delay={i * 60} className="relative rounded-[22px] border border-line bg-ink p-7">
              <span className="relative flex size-11 items-center justify-center rounded-full border-2 border-lime bg-ink font-display text-sm font-semibold tabular-nums text-lime">
                {s.no}
              </span>
              <h3 className="mt-6 text-2xl font-semibold tracking-[-0.03em]">{s.title}</h3>
              <p className="mt-2 leading-relaxed text-mist">{s.body}</p>
            </Reveal>
          ))}
        </ol>
      </div>
    </section>
  )
}
