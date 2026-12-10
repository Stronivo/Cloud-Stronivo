import { MagneticLink } from './Magnetic'
import { Reveal } from './Reveal'

/** Short call to action at the end of a subpage. */
export function CtaBand({ text = 'Masz pomysł na stronę? Napisz do nas.' }: { text?: string }) {
  return (
    <section className="container-x pb-20 md:pb-28">
      <Reveal className="cta-sheen relative flex flex-col items-start gap-6 overflow-hidden rounded-[26px] bg-lime p-8 text-ink md:flex-row md:items-center md:justify-between md:p-12">
        <p className="max-w-[28ch] font-display text-[clamp(1.6rem,3.4vw,2.6rem)] font-semibold leading-[1.05] tracking-[-0.04em]">{text}</p>
        <MagneticLink href="/kontakt" variant="dark" className="w-full sm:w-auto">
          Przejdź do kontaktu
        </MagneticLink>
      </Reveal>
    </section>
  )
}
