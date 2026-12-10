/** Subpages of the site (besides the homepage and the legal pages). Kept free of React code. */
export const SITE_PAGES = {
  '/uslugi': {
    crumb: 'Usługi',
    title: 'Usługi – strony internetowe dla firm, Żory i Śląsk | Stronivo',
    description:
      'Strony internetowe, landing page, odświeżanie stron oraz SEO dla firm z Żor, Rybnika, Jastrzębia-Zdroju i Katowic. Zobacz usługi Stronivo i to, jak pracujemy.',
  },
  '/cennik': {
    crumb: 'Cennik',
    title: 'Cennik stron internetowych – od 300 zł | Stronivo, Żory',
    description:
      'Cennik Stronivo: strona wizytówka 300 zł, landing page 400 zł, strona firmowa 450 zł, sklep internetowy 800 zł. Strony internetowe dla firm z Żor i Śląska.',
  },
  '/realizacje': {
    crumb: 'Realizacje',
    title: 'Realizacje – projekty stron internetowych | Stronivo',
    description:
      'Zobacz projekty stron internetowych Stronivo: nowoczesne, szybkie strony dla firm i lokali, dopasowane do telefonów. Strony WWW z Żor i Śląska.',
  },
  '/o-nas': {
    crumb: 'O nas',
    title: 'O nas – Stronivo, strony internetowe z Żor',
    description:
      'Stronivo to małe studio stron internetowych z Żor. Tworzymy nowoczesne strony WWW dla firm z Żor i Śląska z indywidualnym podejściem.',
  },
  '/faq': {
    crumb: 'FAQ',
    title: 'FAQ – pytania o strony internetowe | Stronivo',
    description:
      'Ile kosztuje strona internetowa, ile trwa jej wykonanie, czy będzie widoczna w Google? Odpowiedzi na najczęstsze pytania o strony WWW od Stronivo.',
  },
  '/kontakt': {
    crumb: 'Kontakt',
    title: 'Kontakt – zamów stronę internetową | Stronivo, Żory',
    description:
      'Skontaktuj się ze Stronivo: kontakt@stronivo.com lub formularz. Strony internetowe dla firm z Żor, Rybnika, Jastrzębia-Zdroju i Katowic.',
  },
} as const

export type SitePath = keyof typeof SITE_PAGES
export const isSitePath = (p: string): p is SitePath => p in SITE_PAGES
