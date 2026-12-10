import { CONTACT, SOCIALS } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { ContactForm } from '../components/ContactForm'

export function Contact() {
  return (
    <section id="kontakt" aria-labelledby="contact-title" className="relative overflow-hidden border-t border-line/60 py-20 md:py-28">
      <div className="container-x">
        <p className="eyebrow mb-5">
          Kontakt
        </p>

        <SplitText id="contact-title" text={['Gotowy podłączyć', 'swój biznes?']} className="text-[1.9rem] leading-[1.1] font-semibold tracking-[-0.035em] md:text-[clamp(2.2rem,3.6vw,3.2rem)] md:leading-[1.05]" lineClassName="last:text-lime" />

        <div className="mt-6 grid gap-10 md:grid-cols-12 md:items-end">
          <Reveal className="md:col-span-6" delay={150}>
            <p className="max-w-lg text-base leading-[1.7] text-mist md:text-lg md:leading-relaxed">
              Napisz kilka zdań o swojej firmie i o tym, czego potrzebujesz. Odpowiemy z propozycją rozwiązania i wyceną.
            </p>
          </Reveal>
        </div>

        <div className="mt-12 grid gap-14 border-t border-line pt-12 md:mt-16 md:pt-14 lg:grid-cols-12 lg:gap-10">
          <Reveal className="lg:col-span-4">
            <dl className="space-y-8">
              <div>
                <dt className="eyebrow">E-mail</dt>
                <dd className="mt-3">
                  <a
                    href={`mailto:${CONTACT.email}`}
                    className="font-display text-2xl font-medium tracking-tight underline decoration-line decoration-1 underline-offset-8 transition-colors hover:text-lime hover:decoration-lime md:text-3xl"
                  >
                    {CONTACT.email}
                  </a>
                </dd>
              </div>
              <div>
                <dt className="eyebrow">Strona</dt>
                <dd className="mt-3">
                  <a href={CONTACT.siteUrl} className="text-lg transition-colors hover:text-lime">
                    {CONTACT.site}
                  </a>
                </dd>
              </div>
              <div>
                <dt className="eyebrow">Social media</dt>
                <dd className="mt-3">
                  <ul className="flex flex-wrap gap-2">
                    {SOCIALS.map((s) => (
                      <li key={s.label}>
                        <a
                          href={s.href}
                          target="_blank"
                          rel="noopener noreferrer"
                          className="inline-flex min-h-11 items-center gap-2 rounded-full border border-line px-4 text-sm transition-colors hover:border-lime hover:text-lime"
                        >
                          {s.label}
                          <span className="text-mist">· {s.handle}</span>
                          <span className="sr-only">(otwiera się w nowej karcie)</span>
                        </a>
                      </li>
                    ))}
                  </ul>
                </dd>
              </div>
            </dl>
          </Reveal>

          <div id="formularz" className="scroll-mt-28 lg:col-span-7 lg:col-start-6">
            <Reveal>
              <ContactForm />
            </Reveal>
          </div>
        </div>
      </div>
    </section>
  )
}
