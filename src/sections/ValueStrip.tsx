import { Reveal } from '../components/Reveal'

const ITEMS = [
  { t: 'Indywidualne projekty', d: 'Każda strona projektowana od zera.' },
  { t: 'Responsywne strony', d: 'Wygodne na telefonie, tablecie i komputerze.' },
  { t: 'Nowoczesny design', d: 'Czysty układ i szybkie działanie.' },
  { t: 'Bezpośredni kontakt', d: 'Rozmawiasz z osobą, która tworzy stronę.' },
]

/** What every Stronivo website has: four facts in a row, divided by thin rules. */
export function ValueStrip() {
  return (
    <section aria-label="Co wyróżnia strony Stronivo" className="pb-10 sm:pb-14 md:pb-20">
      <ul className="container-x grid sm:grid-cols-2 lg:grid-cols-4">
        {ITEMS.map((it, i) => (
          <Reveal
            as="li"
            key={it.t}
            delay={i * 80}
            className="border-line py-6 sm:py-8 max-sm:border-t max-sm:first:border-t-0 sm:max-lg:[&:nth-child(n+3)]:border-t sm:[&:nth-child(even)]:border-l sm:[&:nth-child(even)]:pl-6 lg:border-l lg:px-6 lg:first:border-l-0 lg:first:pl-0 lg:[&:nth-child(3)]:border-l"
          >
            <p className="font-bold tracking-[-0.02em]">{it.t}</p>
            <p className="mt-1 text-[0.95rem] text-mist">{it.d}</p>
          </Reveal>
        ))}
      </ul>
    </section>
  )
}
