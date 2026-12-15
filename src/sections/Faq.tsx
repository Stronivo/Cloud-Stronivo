import { useState } from 'react'
import { CONTACT, FAQ } from '../data/site'
import { Reveal, SplitText, Stagger } from '../components/Reveal'
import { MagneticLink } from '../components/Magnetic'

/** Accordion of common questions. Answers stay in the HTML (only visually collapsed) for search engines. */
export function Faq() {
  const [open, setOpen] = useState<number | null>(null)

  return (
    <section id="faq" aria-labelledby="faq-title" className="relative border-t border-line py-20 md:py-32">
      <div className="container-x grid gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-5">
          <div className="lg:sticky lg:top-32">
            <SplitText id="faq-title" text={['Pytania', 'i odpowiedzi.']} className="h-section" />
            <Reveal delay={120}>
              <p className="mt-6 max-w-sm text-base leading-[1.7] text-mist md:text-lg">
                Nie ma tu Twojego pytania? Napisz na{' '}
                <a
                  href={`mailto:${CONTACT.email}`}
                  className="text-paper underline decoration-line underline-offset-4 transition-colors hover:text-lime hover:decoration-lime"
                >
                  {CONTACT.email}
                </a>{' '}
                — chętnie odpowiemy.
              </p>
              <div className="mt-8 hidden lg:block">
                <MagneticLink href="/kontakt">Zadaj pytanie</MagneticLink>
              </div>
            </Reveal>
          </div>
        </div>

        <Stagger as="ul" className="lg:col-span-7">
          {FAQ.map((item, i) => {
            const isOpen = open === i
            const id = `faq-${i}`
            return (
              <li key={item.q} className="border-b border-line first:border-t-2 first:border-paper">
                <h3>
                  <button
                    type="button"
                    aria-expanded={isOpen}
                    aria-controls={`${id}-a`}
                    id={`${id}-q`}
                    onClick={() => setOpen(isOpen ? null : i)}
                    className="group/q flex w-full items-center justify-between gap-6 py-6 text-left md:py-7"
                  >
                    <span
                      className={`text-lg font-bold leading-snug tracking-[-0.02em] transition-colors duration-300 md:text-[1.3rem] ${
                        isOpen ? 'text-lime' : 'group-hover/q:text-lime'
                      }`}
                    >
                      {item.q}
                    </span>
                    <span
                      aria-hidden
                      className={`relative flex size-11 shrink-0 items-center justify-center rounded-full border transition-all duration-500 ease-out-expo ${
                        isOpen ? 'rotate-[135deg] border-lime bg-lime text-ink' : 'border-line text-paper group-hover/q:border-lime group-hover/q:text-lime'
                      }`}
                    >
                      <span className="absolute h-[2px] w-4 rounded-full bg-current" />
                      <span className="absolute h-4 w-[2px] rounded-full bg-current" />
                    </span>
                  </button>
                </h3>
                <div
                  id={`${id}-a`}
                  role="region"
                  aria-labelledby={`${id}-q`}
                  className={`grid transition-[grid-template-rows,opacity] duration-500 ease-out-expo ${
                    isOpen ? 'grid-rows-[1fr] opacity-100' : 'grid-rows-[0fr] opacity-0'
                  }`}
                >
                  <div className="overflow-hidden">
                    <p
                      className={`max-w-2xl pb-7 pr-14 leading-relaxed text-mist transition-transform duration-700 ease-out-expo md:text-lg ${
                        isOpen ? 'translate-y-0' : '-translate-y-3'
                      }`}
                    >
                      {item.a}
                    </p>
                  </div>
                </div>
              </li>
            )
          })}
        </Stagger>
      </div>
    </section>
  )
}
