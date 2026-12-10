import { MagneticLink } from './Magnetic'
import { Reveal } from './Reveal'
import { Wave } from './Wave'

/** Short call to action at the end of a subpage. */
export function CtaBand({ text = 'Masz pomysł na stronę? Napisz do nas.' }: { text?: string }) {
  return (
    <section className="on-dark relative bg-lime py-14 text-ink md:py-20">
      <Wave edge="top" className="text-lime" />
      <Reveal className="container-x flex flex-col items-start gap-8 md:flex-row md:items-center md:justify-between">
        <p className="max-w-[24ch] text-[clamp(1.8rem,3.6vw,3rem)] font-extrabold leading-[1.02] tracking-[-0.045em]">{text}</p>
        <MagneticLink href="/kontakt" variant="dark" className="w-full sm:w-auto">
          Przejdź do kontaktu
        </MagneticLink>
      </Reveal>
    </section>
  )
}
