import { CONTACT, SOCIALS } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { ContactForm } from '../components/ContactForm'
import { Wave } from '../components/Wave'

/** Burgundy contact section: big invitation and e-mail on the left, the form on the right. */
export function Contact() {
  return (
    <section id="kontakt" aria-labelledby="contact-title" className="on-dark relative bg-lime py-20 text-ink md:py-32">
      <Wave edge="top" className="text-lime" />
      <div className="container-x grid gap-14 lg:grid-cols-12 lg:gap-8">
        <div className="lg:col-span-5">
          <SplitText
            id="contact-title"
            text={['Masz pomysł na', 'swoją stronę?', 'Zróbmy z niego', 'coś dobrego.']}
            className="h-section lg:text-[clamp(2.8rem,4.6vw,4.6rem)]"
          />
          <Reveal delay={150}>
            <p className="mt-8 max-w-md text-lg leading-relaxed text-ink/85">
              Napisz kilka zdań o swojej firmie i o tym, czego potrzebujesz. Odpiszemy z propozycją i wyceną.
            </p>

            <p className="mt-10 text-sm font-semibold text-ink/80">E-mail</p>
            <a
              href={`mailto:${CONTACT.email}`}
              className="mt-2 inline-block break-all text-[clamp(1.4rem,2.6vw,2rem)] font-bold tracking-[-0.03em] underline decoration-gold decoration-2 underline-offset-8 transition-colors hover:text-gold"
            >
              {CONTACT.email}
            </a>

            <p className="mt-10 text-sm font-semibold text-ink/80">Social media</p>
            <ul className="mt-3 flex flex-wrap gap-2">
              {SOCIALS.map((s) => (
                <li key={s.label}>
                  <a
                    href={s.href}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex min-h-11 items-center gap-2 rounded-full border border-ink/45 px-4 text-sm transition-colors hover:border-ink hover:bg-ink hover:text-lime"
                  >
                    {s.label}
                    <span className="sr-only"> — {s.handle} (otwiera się w nowej karcie)</span>
                  </a>
                </li>
              ))}
            </ul>
          </Reveal>
        </div>

        <div id="formularz" className="scroll-mt-28 lg:col-span-6 lg:col-start-7">
          <Reveal>
            <ContactForm />
          </Reveal>
        </div>
      </div>
    </section>
  )
}
