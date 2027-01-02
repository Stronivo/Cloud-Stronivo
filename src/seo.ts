import { SITE_PAGES } from './pages/sitePages'
import { LANDING_PATHS, type LandingPath } from './pages/landingPaths'
import { LANDINGS } from './data/landings'
import { PRICING, COMPANY, CONTACT, FAQ, SOCIALS } from './data/site'

/**
 * Single source of truth for per-page metadata.
 * Used at build time by scripts/prerender.mjs to write static HTML for every route.
 *
 * The production domain answers on www (stronivo.com → 308 → www.stronivo.com),
 * so every absolute URL uses the www host to avoid canonicals that redirect.
 */
export const SITE_URL = 'https://www.stronivo.com'

export type RouteMeta = {
  path: string
  /** file written into dist/ ("index.html", "polityka-prywatnosci.html", "404.html") */
  file: string
  title: string
  description: string
  canonical?: string
  robots?: string
  ogType?: 'website' | 'article'
  jsonLd?: object
}

const OG_IMAGE = `${SITE_URL}/og-image.jpg`

// ProfessionalService is a LocalBusiness (and Organization) type: a local service-area business.
// Address is city-level only on purpose — clients are served remotely, no street address is published.
const organization = {
  '@type': 'ProfessionalService',
  '@id': `${SITE_URL}/#organization`,
  name: 'Stronivo',
  url: `${SITE_URL}/`,
  email: CONTACT.email,
  address: { '@type': 'PostalAddress', addressLocality: 'Żory', addressRegion: 'śląskie', addressCountry: 'PL' },
  logo: `${SITE_URL}/icon-512.png`,
  image: OG_IMAGE,
  slogan: 'Podłączamy Twoją firmę do internetu.',
  description:
    'Stronivo projektuje i tworzy nowoczesne strony internetowe i strony WWW dla firm, restauracji i kawiarni. Świadczy usługi na terenie Żor i Śląska, m.in. dla firm z Rybnika, Jastrzębia-Zdroju i Katowic: strony firmowe, landing page, odświeżanie stron oraz SEO i optymalizację.',
  areaServed: [
    { '@type': 'City', name: 'Żory' },
    { '@type': 'City', name: 'Rybnik' },
    { '@type': 'City', name: 'Jastrzębie-Zdrój' },
    { '@type': 'City', name: 'Katowice' },
    { '@type': 'AdministrativeArea', name: 'Województwo śląskie' },
  ],
  knowsAbout: ['strony internetowe', 'strony WWW', 'tworzenie stron WWW', 'projektowanie stron internetowych dla firm', 'landing page', 'sklepy internetowe', 'strony dla restauracji i kawiarni', 'opieka i rozwój stron', 'odświeżanie stron (redesign)', 'SEO'],
  sameAs: SOCIALS.map((s) => s.href),
  // Stronivo is a brand; services are provided by its founder as an unregistered activity (see /informacje-prawne).
  founder: { '@type': 'Person', name: COMPANY.name },
  priceRange: '300–800 zł',
  knowsLanguage: 'pl',
  contactPoint: { '@type': 'ContactPoint', contactType: 'customer service', email: CONTACT.email, availableLanguage: 'Polish', areaServed: 'PL' },
  hasOfferCatalog: {
    '@type': 'OfferCatalog',
    name: 'Cennik Stronivo',
    itemListElement: PRICING.map((p) => ({
      '@type': 'Offer',
      price: p.price,
      priceCurrency: 'PLN',
      url: `${SITE_URL}/cennik`,
      itemOffered: { '@type': 'Service', name: p.name, description: p.desc, areaServed: 'Żory i województwo śląskie' },
    })),
  },
}

const website = {
  '@type': 'WebSite',
  '@id': `${SITE_URL}/#website`,
  url: `${SITE_URL}/`,
  name: 'Stronivo',
  inLanguage: 'pl-PL',
  publisher: { '@id': `${SITE_URL}/#organization` },
}

const page = (path: string, name: string, extra: object = {}) => ({
  '@type': 'WebPage',
  '@id': `${SITE_URL}${path}#webpage`,
  url: `${SITE_URL}${path}`,
  name,
  inLanguage: 'pl-PL',
  isPartOf: { '@id': `${SITE_URL}/#website` },
  ...extra,
})

const faqPage = {
  '@type': 'FAQPage',
  '@id': `${SITE_URL}/faq#faq`,
  mainEntity: FAQ.map((f) => ({ '@type': 'Question', name: f.q, acceptedAnswer: { '@type': 'Answer', text: f.a } })),
}

export const ROUTES: RouteMeta[] = [
  {
    path: '/',
    file: 'index.html',
    title: 'Stronivo | Nowoczesne strony internetowe dla firm – Żory, Śląsk',
    description:
      'Tworzymy nowoczesne strony internetowe dla restauracji, kawiarni i lokalnych firm z Żor i Śląska. Poznaj Stronivo i zbuduj profesjonalny wizerunek swojej marki.',
    canonical: `${SITE_URL}/`,
    jsonLd: {
      '@context': 'https://schema.org',
      '@graph': [organization, website, page('/', 'Stronivo | Nowoczesne strony internetowe dla firm – Żory, Śląsk', { about: { '@id': `${SITE_URL}/#organization` }, primaryImageOfPage: { '@type': 'ImageObject', url: OG_IMAGE, width: 1200, height: 630 } })],
    },
  },
  ...Object.entries(SITE_PAGES).map(([path, p]) => ({
    path,
    file: `${path.slice(1)}.html`,
    title: p.title,
    description: p.description,
    canonical: `${SITE_URL}${path}`,
    jsonLd: {
      '@context': 'https://schema.org',
      '@graph': [
        page(path, p.title, { breadcrumb: { '@id': `${SITE_URL}${path}#breadcrumb` } }),
        {
          '@type': 'BreadcrumbList',
          '@id': `${SITE_URL}${path}#breadcrumb`,
          itemListElement: [
            { '@type': 'ListItem', position: 1, name: 'Strona główna', item: `${SITE_URL}/` },
            { '@type': 'ListItem', position: 2, name: p.crumb, item: `${SITE_URL}${path}` },
          ],
        },
        ...(path === '/faq' ? [faqPage] : []),
      ],
    },
  })),
  ...(Object.keys(LANDINGS) as LandingPath[]).map((path) => {
    const l = LANDINGS[path]
    const url = `${SITE_URL}${path}`
    return {
      path,
      file: `${path.slice(1)}.html`,
      title: l.title,
      description: l.description,
      canonical: url,
      jsonLd: {
        '@context': 'https://schema.org',
        '@graph': [
          organization,
          page(path, l.title, { breadcrumb: { '@id': `${url}#breadcrumb` }, about: { '@id': `${url}#service` } }),
          {
            '@type': 'BreadcrumbList',
            '@id': `${url}#breadcrumb`,
            itemListElement: [
              { '@type': 'ListItem', position: 1, name: 'Strona główna', item: `${SITE_URL}/` },
              { '@type': 'ListItem', position: 2, name: LANDING_PATHS[path].crumb, item: url },
            ],
          },
          {
            '@type': 'Service',
            '@id': `${url}#service`,
            name: l.h1,
            serviceType: 'Tworzenie stron internetowych',
            description: l.description,
            provider: { '@id': `${SITE_URL}/#organization` },
            areaServed: l.city
              ? { '@type': 'City', name: l.city }
              : { '@type': 'AdministrativeArea', name: 'Województwo śląskie' },
            offers: PRICING.filter((p) => l.prices.includes(p.name)).map((p) => ({
              '@type': 'Offer',
              name: p.name,
              price: p.price,
              priceCurrency: 'PLN',
              url: `${url}#ceny`,
            })),
          },
          {
            '@type': 'FAQPage',
            '@id': `${url}#faq`,
            mainEntity: l.faq.map((f) => ({ '@type': 'Question', name: f.q, acceptedAnswer: { '@type': 'Answer', text: f.a } })),
          },
        ],
      },
    }
  }),
  {
    path: '/polityka-prywatnosci',
    file: 'polityka-prywatnosci.html',
    title: 'Polityka prywatności | Stronivo',
    description:
      'Polityka prywatności Stronivo: jakie dane przetwarzamy przy kontakcie przez formularz, w jakim celu, jak długo je przechowujemy i jakie prawa Ci przysługują.',
    canonical: `${SITE_URL}/polityka-prywatnosci`,
    ogType: 'article',
    jsonLd: {
      '@context': 'https://schema.org',
      ...page('/polityka-prywatnosci', 'Polityka prywatności | Stronivo', { dateModified: '2026-12-05' }),
    },
  },
  {
    path: '/informacje-prawne',
    file: 'informacje-prawne.html',
    title: 'Informacje prawne | Stronivo',
    description:
      'Informacje prawne Stronivo: kto świadczy usługi pod marką Stronivo (działalność nierejestrowana), kontakt oraz linki do profili w mediach społecznościowych.',
    canonical: `${SITE_URL}/informacje-prawne`,
    ogType: 'article',
    jsonLd: { '@context': 'https://schema.org', ...page('/informacje-prawne', 'Informacje prawne | Stronivo') },
  },
  {
    path: '/404',
    file: '404.html',
    title: 'Nie znaleziono strony | Stronivo',
    description: 'Ta strona nie istnieje. Wróć na stronę główną Stronivo.',
    robots: 'noindex, follow',
  },
]

const esc = (s: string) => s.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;')

/** <head> tags for one route. */
export function headTags(r: RouteMeta): string {
  const url = r.canonical ?? `${SITE_URL}${r.path}`
  const tags = [
    `<title>${esc(r.title)}</title>`,
    `<meta name="description" content="${esc(r.description)}" />`,
    r.robots ? `<meta name="robots" content="${r.robots}" />` : '',
    r.canonical ? `<link rel="canonical" href="${r.canonical}" />` : '',
    `<meta property="og:type" content="${r.ogType ?? 'website'}" />`,
    `<meta property="og:locale" content="pl_PL" />`,
    `<meta property="og:site_name" content="Stronivo" />`,
    `<meta property="og:url" content="${url}" />`,
    `<meta property="og:title" content="${esc(r.title)}" />`,
    `<meta property="og:description" content="${esc(r.description)}" />`,
    `<meta property="og:image" content="${OG_IMAGE}" />`,
    `<meta property="og:image:width" content="1200" />`,
    `<meta property="og:image:height" content="630" />`,
    `<meta property="og:image:alt" content="Stronivo – Podłączamy Twoją firmę do internetu. Laptop ze stroną restauracji Bella Italia (projekt koncepcyjny)." />`,
    `<meta name="twitter:card" content="summary_large_image" />`,
    r.jsonLd ? `<script type="application/ld+json">${JSON.stringify(r.jsonLd).replace(/</g, '\\u003c')}</script>` : '',
  ]
  return tags.filter(Boolean).join('\n    ')
}

export const routeForPath = (path: string) => ROUTES.find((r) => r.path === path) ?? ROUTES[ROUTES.length - 1]
