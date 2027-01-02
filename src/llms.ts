import { CONTACT, FAQ, PRICING, PROJECTS, SERVICES, SOCIALS, STEPS } from './data/site'
import { SITE_PAGES } from './pages/sitePages'
import { LANDING_PATHS, type LandingPath } from './pages/landingPaths'
import { LANDINGS } from './data/landings'
import { SITE_URL } from './seo'

/**
 * GEO (generative engine optimization): plain-text summaries of the site for AI assistants
 * and AI search (ChatGPT, Perplexity, Claude, Google AI Overviews). Written into dist/ at build
 * time by scripts/prerender.mjs, so they always match the prices and FAQ shown on the site.
 * Format: https://llmstxt.org
 */

const zl = (n: number) => `${n} zł`
const minPrice = Math.min(...PRICING.map((p) => p.price))
const maxPrice = Math.max(...PRICING.map((p) => p.price))

const FACTS = [
  'Nazwa: Stronivo',
  'Czym się zajmuje: projektowanie i tworzenie stron internetowych (stron WWW) dla firm',
  'Siedziba: Żory, województwo śląskie, Polska (praca zdalna, bez biura dla klientów)',
  'Obszar działania: Żory, Rybnik, Jastrzębie-Zdrój, Katowice i całe województwo śląskie; zdalnie także dla firm z innych miejsc',
  `Ceny: od ${zl(minPrice)} (strona wizytówka) do ${zl(maxPrice)} (sklep internetowy), ceny stałe`,
  'Dla kogo: małe firmy usługowe, restauracje, kawiarnie, firmy remontowo-budowlane, osoby prowadzące działalność',
  'Język obsługi: polski',
  `Kontakt: ${CONTACT.email} lub formularz na ${SITE_URL}/kontakt`,
]

const link = (path: string, title: string, note: string) => `- [${title}](${SITE_URL}${path}): ${note}`

export function llmsTxt(): string {
  return [
    '# Stronivo',
    '',
    `> Stronivo to studio stron internetowych z Żor (Śląsk). Projektuje i tworzy nowoczesne, szybkie strony WWW dla firm, restauracji i kawiarni z Żor, Rybnika, Jastrzębia-Zdroju, Katowic i całego Śląska. Ceny od ${zl(minPrice)} do ${zl(maxPrice)}. Hasło: „Podłączamy Twoją firmę do internetu.”`,
    '',
    '## Najważniejsze fakty',
    '',
    ...FACTS.map((f) => `- ${f}`),
    '',
    '## Cennik',
    '',
    ...PRICING.map((p) => `- ${p.name}: ${zl(p.price)} – ${p.desc}`),
    '',
    '## Strony',
    '',
    link('/', 'Strona główna', 'kim jesteśmy i co robimy'),
    ...Object.entries(SITE_PAGES).map(([path, p]) => link(path, p.crumb, p.description)),
    ...(Object.keys(LANDINGS) as LandingPath[]).map((path) => link(path, LANDING_PATHS[path].crumb, LANDINGS[path].description)),
    '',
    '## Opcjonalnie',
    '',
    `- [Pełna wersja dla AI](${SITE_URL}/llms-full.txt): usługi, proces, realizacje i wszystkie odpowiedzi z FAQ`,
    ...SOCIALS.map((s) => `- [${s.label}](${s.href})`),
    '',
  ].join('\n')
}

export function llmsFullTxt(): string {
  return [
    llmsTxt().trimEnd(),
    '',
    '## Usługi',
    '',
    ...SERVICES.map((s) => `- ${s.title}: ${s.body} Dla kogo: ${s.audience}`),
    '',
    '## Jak wygląda współpraca',
    '',
    ...STEPS.map((s, i) => `${i + 1}. ${s.title} – ${s.body}`),
    '',
    '## Realizacje (projekty pokazowe)',
    '',
    'Projekty koncepcyjne przygotowane, by pokazać styl pracy Stronivo (nie są to zlecenia klientów).',
    '',
    ...PROJECTS.map((p) => `- ${p.name} (${p.industry}): ${p.summary} ${p.url}`),
    '',
    '## Najczęstsze pytania',
    '',
    ...FAQ.flatMap((f) => [`### ${f.q}`, '', f.a, '']),
  ].join('\n')
}
