import { COMPANY, CONTACT, NAV, SOCIALS } from '../data/site'
import { Logo } from '../components/Logo'
import { Wave } from '../components/Wave'
import { Stagger } from '../components/Reveal'
import { landingLinks } from '../pages/landingPaths'

const YEAR = new Date().getFullYear()

export function Footer() {

  return (
    <footer className="on-dark relative bg-paper pt-20 text-ink md:pt-28">
      <Wave edge="top" className="text-paper" flip />
      <div className="container-x">
        <Stagger className="grid gap-12 md:grid-cols-12">
          <div className="md:col-span-5">
            <a href="/" aria-label="Stronivo — strona główna" className="logo-link text-2xl">
              <Logo />
            </a>
            <p className="mt-5 max-w-sm leading-relaxed text-ink/75">
              Podłączamy Twoją firmę do internetu. Strony internetowe dla firm z Żor i Śląska.
            </p>
            <a
              href="/kontakt"
              className="mt-6 inline-flex min-h-12 items-center gap-3 rounded-full bg-ink px-6 font-semibold text-paper transition-colors hover:bg-gold"
            >
              Rozpocznij projekt
            </a>
          </div>

          <nav aria-label="Stopka — nawigacja" className="md:col-span-2">
            <p className="text-sm font-semibold text-ink/55">Strona</p>
            <ul className="mt-5 space-y-2.5">
              {NAV.map((n) => (
                <li key={n.id}>
                  <a href={n.href} className="link-u text-ink/75 transition-colors hover:text-gold">
                    {n.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>

          <div className="md:col-span-3">
            <p className="text-sm font-semibold text-ink/55">Kontakt</p>
            <ul className="mt-5 space-y-2.5">
              <li>
                <a href={`mailto:${CONTACT.email}`} className="link-u text-ink/75 transition-colors hover:text-gold">
                  {CONTACT.email}
                </a>
              </li>
              <li>
                <a href={CONTACT.siteUrl} className="link-u text-ink/75 transition-colors hover:text-gold">
                  {CONTACT.site}
                </a>
              </li>
            </ul>
            <p className="mt-8 text-sm font-semibold text-ink/55">Social media</p>
            <ul className="mt-5 flex flex-wrap gap-x-5 gap-y-2.5">
              {SOCIALS.map((s) => (
                <li key={s.label}>
                  <a href={s.href} target="_blank" rel="noopener noreferrer" className="link-u text-ink/75 transition-colors hover:text-gold">
                    {s.label}
                    <span className="sr-only"> — {s.handle} (otwiera się w nowej karcie)</span>
                  </a>
                </li>
              ))}
            </ul>
          </div>

          <div className="md:col-span-2">
            <p className="text-sm font-semibold text-ink/55">Informacje</p>
            <ul className="mt-5 space-y-2.5">
              <li>
                <a href="/polityka-prywatnosci" className="link-u text-ink/75 transition-colors hover:text-gold">
                  Polityka prywatności
                </a>
              </li>
              <li>
                <a href="/informacje-prawne" className="link-u text-ink/75 transition-colors hover:text-gold">
                  Informacje prawne
                </a>
              </li>
            </ul>
          </div>
        </Stagger>

        <nav aria-label="Stopka — miasta i rodzaje stron" className="mt-14 grid gap-10 border-t border-ink/15 pt-10 md:grid-cols-2">
          {(
            [
              ['Strony internetowe w miastach', 'city'],
              ['Rodzaje stron', 'type'],
            ] as const
          ).map(([label, group]) => (
            <div key={group}>
              <p className="text-sm font-semibold text-ink/55">{label}</p>
              <ul className="mt-4 flex flex-wrap gap-x-6 gap-y-2.5">
                {landingLinks(group).map((l) => (
                  <li key={l.href}>
                    <a href={l.href} className="link-u text-ink/75 transition-colors hover:text-gold">
                      {l.label}
                    </a>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </nav>
      </div>


      <div className="container-x mt-16 flex flex-col gap-3 border-t border-ink/15 py-8 text-sm text-ink/65 md:mt-20 md:flex-row md:items-center md:justify-between">
        <div className="space-y-1">
          <p suppressHydrationWarning>© {YEAR} Stronivo. Wszelkie prawa zastrzeżone.</p>
          <p className="text-xs">
            Usługi świadczy {COMPANY.name} w ramach działalności nierejestrowanej.
          </p>
        </div>
        <a href="#main" className="transition-colors hover:text-gold">
          Wróć na górę ↑
        </a>
      </div>
    </footer>
  )
}
