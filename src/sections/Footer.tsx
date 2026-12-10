import { COMPANY, CONTACT, NAV, SOCIALS } from '../data/site'
import { Logo } from '../components/Logo'

const YEAR = new Date().getFullYear()

export function Footer() {

  return (
    <footer className="relative overflow-hidden border-t border-line/60 pt-20 md:pt-28">
      <div className="container-x">
        <div className="grid gap-12 md:grid-cols-12">
          <div className="md:col-span-5">
            <a href="/" aria-label="Stronivo — strona główna" className="text-2xl">
              <Logo />
            </a>
            <p className="mt-5 max-w-sm leading-relaxed text-mist">
              Podłączamy Twoją firmę do internetu. Strony internetowe dla firm z Żor i Śląska.
            </p>
            <a
              href="/kontakt"
              className="mt-6 inline-flex min-h-12 items-center gap-3 rounded-full bg-lime px-6 font-display font-medium text-ink transition-colors hover:bg-paper"
            >
              Rozpocznij projekt
            </a>
          </div>

          <nav aria-label="Stopka — nawigacja" className="md:col-span-2">
            <p className="eyebrow">Strona</p>
            <ul className="mt-5 space-y-2.5">
              {NAV.map((n) => (
                <li key={n.id}>
                  <a href={n.href} className="text-mist transition-colors hover:text-paper">
                    {n.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>

          <div className="md:col-span-3">
            <p className="eyebrow">Kontakt</p>
            <ul className="mt-5 space-y-2.5">
              <li>
                <a href={`mailto:${CONTACT.email}`} className="text-mist transition-colors hover:text-paper">
                  {CONTACT.email}
                </a>
              </li>
              <li>
                <a href={CONTACT.siteUrl} className="text-mist transition-colors hover:text-paper">
                  {CONTACT.site}
                </a>
              </li>
            </ul>
            <p className="eyebrow mt-8">Social media</p>
            <ul className="mt-5 flex flex-wrap gap-x-5 gap-y-2.5">
              {SOCIALS.map((s) => (
                <li key={s.label}>
                  <a href={s.href} target="_blank" rel="noopener noreferrer" className="text-mist transition-colors hover:text-paper">
                    {s.label}
                    <span className="sr-only"> — {s.handle} (otwiera się w nowej karcie)</span>
                  </a>
                </li>
              ))}
            </ul>
          </div>

          <div className="md:col-span-2">
            <p className="eyebrow">Informacje</p>
            <ul className="mt-5 space-y-2.5">
              <li>
                <a href="/polityka-prywatnosci" className="text-mist transition-colors hover:text-paper">
                  Polityka prywatności
                </a>
              </li>
              <li>
                <a href="/informacje-prawne" className="text-mist transition-colors hover:text-paper">
                  Informacje prawne
                </a>
              </li>
            </ul>
          </div>
        </div>
      </div>


      <div className="container-x mt-16 flex flex-col gap-3 border-t border-line/60 py-8 md:mt-20 text-sm text-mist md:flex-row md:items-center md:justify-between">
        <div className="space-y-1">
          <p suppressHydrationWarning>© {YEAR} Stronivo. Wszelkie prawa zastrzeżone.</p>
          <p className="text-xs">
            Usługi świadczy {COMPANY.name} w ramach działalności nierejestrowanej.
          </p>
        </div>
        <a href="#main" className="transition-colors hover:text-paper">
          Wróć na górę ↑
        </a>
      </div>
    </footer>
  )
}
