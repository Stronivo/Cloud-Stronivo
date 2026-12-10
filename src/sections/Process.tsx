import { STEPS } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { useInView } from '../hooks/useInView'

/**
 * Four steps on one cable: horizontal on desktop, vertical on phones.
 * The cable ends in the plug from the logo at the last step — the site goes live.
 */
export function Process() {
  const [listRef, listIn] = useInView<HTMLOListElement>({ threshold: 0.25 })
  return (
    <section aria-labelledby="process-title" className="relative bg-ink-2 py-20 md:py-32">
      <div className="container-x">
        <div className="grid gap-6 lg:grid-cols-12 lg:items-end">
          <SplitText id="process-title" text={['Od pierwszej rozmowy', 'do gotowej strony.']} className="h-section lg:col-span-8" />
          <Reveal className="lg:col-span-4" delay={100}>
            <p className="max-w-md text-lg leading-relaxed text-mist">Cztery etapy. Zawsze wiesz, na czym jesteśmy i co wydarzy się dalej.</p>
          </Reveal>
        </div>

        <ol ref={listRef} className={`${listIn ? 'is-in' : ''} relative mt-14 grid gap-10 pl-12 md:mt-20 lg:grid-cols-4 lg:gap-8 lg:pl-0 lg:pt-16`}>
          {/* the cable: vertical on phones, horizontal on desktop */}
          <span aria-hidden className="cable-y absolute bottom-6 left-[0.6rem] top-2 w-[3px] rounded-full bg-paper lg:hidden" />
          <span aria-hidden className="cable-x absolute left-0 right-[2.6rem] top-[0.6rem] hidden h-[3px] rounded-full bg-paper lg:block" />
          <span aria-hidden className="absolute right-0 top-0 hidden h-[1.5rem] w-[2.8rem] rounded-[5px] bg-lime lg:block" />

          {STEPS.map((s, i) => (
            <Reveal as="li" key={s.no} delay={200 + i * 180} className="relative">
              <span aria-hidden className="absolute -left-12 top-0 flex size-[1.45rem] items-center justify-center rounded-full border-[3px] border-paper bg-ink-2 lg:-top-16 lg:left-0" />
              <p className="text-sm font-semibold tabular-nums text-lime">Etap {i + 1}</p>
              <h3 className="mt-2 text-[1.6rem] font-bold leading-[1.1] tracking-[-0.035em] md:text-[1.85rem]">{s.title}</h3>
              <p className="mt-3 max-w-sm leading-relaxed text-mist">{s.body}</p>
            </Reveal>
          ))}
        </ol>
      </div>
    </section>
  )
}
