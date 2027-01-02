/**
 * Content of the site in one place.
 * Anything marked TODO must be confirmed by Stronivo before publishing.
 */

export const NAV = [
  { id: 'start', label: 'Strona główna', href: '/' },
  { id: 'uslugi', label: 'Usługi', href: '/uslugi' },
  { id: 'cennik', label: 'Cennik', href: '/cennik' },
  { id: 'realizacje', label: 'Realizacje', href: '/realizacje' },
  { id: 'o-nas', label: 'O nas', href: '/o-nas' },
  { id: 'faq', label: 'FAQ', href: '/faq' },
  { id: 'kontakt', label: 'Kontakt', href: '/kontakt' },
] as const

export const CONTACT = {
  email: 'kontakt@stronivo.com',
  site: 'stronivo.com',
  siteUrl: 'https://www.stronivo.com',
}

/**
 * Who provides services under the Stronivo brand (and is the data controller):
 * a natural person running an unregistered activity (art. 5 Prawo przedsiębiorców) — no NIP, no CEIDG entry.
 */
export const COMPANY = {
  name: 'Olaf Kupski',
  form: 'działalność nierejestrowana',
  formLong: 'działalność nierejestrowana (art. 5 ustawy – Prawo przedsiębiorców)',
}

export const SOCIALS = [
  { label: 'Instagram', handle: 'stronivowebs', href: 'https://www.instagram.com/stronivowebs/' },
  { label: 'TikTok', handle: '@stronivo', href: 'https://www.tiktok.com/@stronivo' },
  { label: 'Facebook', handle: 'Stronivo', href: 'https://www.facebook.com/share/1Cs2hBayeC/' },
] as const

export type Project = {
  slug: string
  name: string
  industry: string
  summary: string
  /** what the site contains */
  scope: string
  url: string
  domain: string
  accent: string
  /** describes the page in image alt text, e.g. "restauracji Bella Italia" */
  subject: string
  /** image base path; variants: -desktop-{900,1600}, -mobile-{200,400,600} in .avif and .webp */
  image: string
}

/**
 * Demonstration projects — concept sites built to show our approach,
 * not commissioned client work. They are labelled as such in the UI.
 */
export const PROJECTS: Project[] = [
  {
    slug: 'noire',
    name: 'NOIRÉ',
    industry: 'Uroda · studio kosmetyczne',
    summary:
      'Spokojna, elegancka strona studia beauty. Ciepłe brązy, duża szeryfowa typografia, usługi z cenami i przycisk „Umów wizytę” zawsze pod ręką.',
    scope: 'Strona główna, usługi z cenami, produkty, galeria, opinie i umawianie wizyty.',
    url: 'https://noire-beauty-studio-swart.vercel.app',
    domain: 'noire-beauty-studio-swart.vercel.app',
    accent: '#8A6A55',
    subject: 'studia kosmetycznego NOIRÉ',
    image: '/work/noire',
  },
  {
    slug: 'bella-italia',
    name: 'Bella Italia',
    industry: 'Gastronomia · restauracja',
    summary:
      'Ciepły, elegancki klimat włoskiej restauracji. Szeryfowa typografia, nastrojowe wnętrza i rezerwacja stolika zawsze pod ręką.',
    scope: 'Strona główna, menu, o restauracji, galeria, opinie i rezerwacja stolika.',
    url: 'https://bellaitaliaweb.lovable.app',
    domain: 'bellaitaliaweb.lovable.app',
    accent: '#B4532F',
    subject: 'restauracji Bella Italia',
    image: '/work/bellaitalia',
  },
]

export const SERVICES = [
  {
    no: '01',
    title: 'Strony internetowe',
    body: 'Strona firmowa z ofertą, realizacjami i kontaktem — zaprojektowana od zera pod Twoją firmę, nie z gotowego szablonu.',
    audience: 'Firmy usługowe, warsztaty, gabinety, firmy remontowo-budowlane.',
    benefits: ['Klient szybko znajduje ofertę i kontakt', 'Dobrze działa na telefonie', 'Podstawy SEO od pierwszego dnia'],
    cta: { label: 'Zobacz ceny stron', href: '/cennik' },
  },
  {
    no: '02',
    title: 'Landing page',
    body: 'Jedna strona z jednym celem: zapytanie, zapis albo telefon. Dobra do reklam w Google i social mediach.',
    audience: 'Firmy, które promują jedną usługę, wydarzenie lub ofertę.',
    benefits: ['Jasny komunikat i jeden przycisk', 'Formularz kontaktowy', 'Szybkie ładowanie'],
    cta: { label: 'Zapytaj o landing page', href: '/kontakt' },
  },
  {
    no: '03',
    title: 'Strony dla restauracji',
    body: 'Menu, godziny otwarcia, zdjęcia lokalu i dojazd — wszystko, czego gość szuka, zanim do Ciebie przyjdzie.',
    audience: 'Restauracje, kawiarnie, pizzerie, cukiernie i bary.',
    benefits: ['Menu czytelne na telefonie', 'Godziny i dojazd zawsze pod ręką', 'Zdjęcia, które budują klimat'],
    cta: { label: 'Zobacz projekt restauracji', href: '/realizacje' },
  },
  {
    no: '04',
    title: 'Opieka i rozwój stron',
    body: 'Odświeżamy istniejące strony i rozbudowujemy je o nowe podstrony, sekcje czy funkcje, gdy firma rośnie.',
    audience: 'Firmy, które mają już stronę, ale wygląda staro lub słabo działa na telefonie.',
    benefits: ['Nowoczesny wygląd', 'Lepsza wygoda na telefonie', 'Zmiany i nowe treści, kiedy ich potrzebujesz'],
    cta: { label: 'Napisz, co chcesz zmienić', href: '/kontakt' },
  },
] as const

export const STEPS = [
  { no: '01', title: 'Poznajemy Twoją firmę', body: 'Rozmawiamy o tym, czym się zajmujesz, kim są Twoi klienci i czego oczekujesz od strony. Ustalamy cenę i termin.' },
  { no: '02', title: 'Projektujemy', body: 'Przygotowujemy układ i wygląd strony dopasowany do Twojej marki.' },
  { no: '03', title: 'Tworzymy', body: 'Budujemy stronę, dopracowujemy szczegóły i sprawdzamy, jak działa na telefonie, tablecie i komputerze.' },
  { no: '04', title: 'Publikujemy', body: 'Podłączamy domenę, uruchamiamy stronę i pomagamy w pierwszych krokach. Twoja firma jest w internecie.' },
] as const

/** Price list (PLN) — shown in the Cennik section and as offers in structured data. */
export const PRICING = [
  { name: 'Strona wizytówka', price: 300, desc: 'Jedna strona z najważniejszymi informacjami o firmie i kontaktem.' },
  { name: 'Strona One Page', price: 350, desc: 'Cała oferta na jednej, przewijanej stronie podzielonej na sekcje.' },
  { name: 'Strona portfolio', price: 350, desc: 'Prezentacja Twoich prac, zdjęć lub realizacji.' },
  { name: 'Landing Page', price: 400, desc: 'Strona nastawiona na jeden cel: zapytanie, zapis lub kontakt.' },
  { name: 'Strona firmowa', price: 450, desc: 'Kilka podstron: o firmie, oferta, realizacje i kontakt.' },
  { name: 'Strona restauracji / kawiarni', price: 450, desc: 'Menu, godziny otwarcia, zdjęcia lokalu i dojazd.' },
  { name: 'Blog internetowy', price: 450, desc: 'Strona z wpisami, które możesz samodzielnie dodawać.' },
  { name: 'Strona remontowo-budowlana', price: 450, desc: 'Oferta usług, galeria realizacji i formularz wyceny.' },
  { name: 'Strona wielostronicowa', price: 550, desc: 'Rozbudowana strona z wieloma podstronami i treściami.' },
  { name: 'Strona katalogowa', price: 600, desc: 'Katalog produktów lub usług z podziałem na kategorie.' },
  { name: 'Strona rezerwacyjna', price: 650, desc: 'Strona z możliwością rezerwacji terminu lub wizyty.' },
  { name: 'Sklep internetowy', price: 800, desc: 'Sklep z koszykiem, produktami i zamówieniami online.' },
] as const

/** Frequently asked questions — shown in the FAQ section and as FAQPage structured data. */
export const FAQ = [
  {
    q: 'Ile kosztuje strona internetowa?',
    a: 'Ceny zaczynają się od 300 zł za stronę wizytówkę. Landing page kosztuje 400 zł, strona firmowa 450 zł, a sklep internetowy 800 zł. Pełny cennik znajdziesz w sekcji Cennik. Napisz kilka zdań o swojej firmie, a podpowiemy, który rodzaj strony będzie najlepszy.',
  },
  {
    q: 'Jak długo trwa realizacja?',
    a: 'Prosta strona, czyli wizytówka albo One Page, powstaje do 7 dni. Większe strony trwają dłużej. Dokładny termin ustalamy na początku współpracy, zanim zaczniemy pracę, więc od razu wiesz, kiedy strona będzie gotowa.',
  },
  {
    q: 'Czy strona będzie działać na telefonie?',
    a: 'Tak. Każdą stronę projektujemy z myślą o telefonach, tabletach i komputerach. Większość klientów wchodzi dziś na strony z telefonu, dlatego to dla nas podstawa.',
  },
  {
    q: 'Czy pomagacie z domeną i hostingiem?',
    a: 'Tak. Hosting jest w cenie strony. Domenę kupujesz osobno na swoje dane, a my pomagamy ją wybrać i podłączyć, żeby wszystko działało od pierwszego dnia.',
  },
  {
    q: 'Jak wygląda płatność i czy dostanę rachunek?',
    a: 'Sposób płatności ustalamy indywidualnie przed rozpoczęciem pracy. Na życzenie wystawiamy rachunek. Stronivo działa jako działalność nierejestrowana, więc nie wystawiamy faktur z VAT.',
  },
  {
    q: 'Czy mogę później rozbudować stronę?',
    a: 'Tak. Stronę można później rozbudować o nowe podstrony, sekcje lub funkcje, na przykład blog albo rezerwacje. Zakres i cenę takiej zmiany ustalamy przed rozpoczęciem pracy.',
  },
  {
    q: 'Jak wygląda współpraca?',
    a: 'Napisz do nas na kontakt@stronivo.com albo przez formularz kontaktowy. Odpiszemy, zadamy kilka pytań o Twoją firmę, ustalimy cenę i termin, a potem projektujemy, budujemy i publikujemy stronę. Przez cały czas rozmawiasz bezpośrednio z osobą, która ją tworzy.',
  },
  {
    q: 'Czym zajmuje się Stronivo?',
    a: 'Stronivo to studio stron internetowych z Żor. Projektujemy i tworzymy strony WWW dla firm: strony wizytówki, strony firmowe, landing page, strony restauracji i kawiarni, blogi oraz sklepy internetowe. Odświeżamy też istniejące strony i dbamy o podstawy SEO.',
  },
  {
    q: 'Jaką stronę wybrać dla małej firmy?',
    a: 'Na start zwykle wystarcza strona wizytówka (300 zł) albo strona One Page (350 zł) z ofertą i kontaktem. Jeśli chcesz pokazać kilka usług, realizacje i osobną zakładkę kontaktową, lepsza będzie strona firmowa (450 zł). Gdy zależy Ci na zapytaniach z reklam, wybierz landing page (400 zł).',
  },
  {
    q: 'Ile kosztuje sklep internetowy albo strona restauracji?',
    a: 'Sklep internetowy z koszykiem, produktami i zamówieniami online kosztuje 800 zł. Strona restauracji lub kawiarni z menu, godzinami otwarcia, zdjęciami lokalu i dojazdem kosztuje 450 zł. Strona z rezerwacją terminu lub wizyty kosztuje 650 zł.',
  },
  {
    q: 'Czy moja strona będzie widoczna w Google?',
    a: 'Dbamy o techniczne podstawy SEO: szybkie ładowanie, poprawne nagłówki, opisy stron i dane dla wyszukiwarek. Nikt uczciwy nie zagwarantuje pierwszego miejsca w Google, ale dobra strona daje na to realną szansę.',
  },
  {
    q: 'Czy możecie odświeżyć moją obecną stronę?',
    a: 'Tak. Odświeżamy istniejące strony: nowoczesny wygląd, wygodniejsza obsługa, lepsze działanie na telefonie i szybsze ładowanie.',
  },
  {
    q: 'Czy pracujecie tylko w Żorach?',
    a: 'Najczęściej pracujemy dla firm z Żor, Rybnika, Jastrzębia-Zdroju, Katowic i całego Śląska. Wszystko możemy załatwić mailowo, więc odległość nie jest problemem.',
  },
] as const

/**
 * Google Business Profile. Links only carry the public place ID — no address or coordinates.
 * `rating` and `reviews` must be copied exactly from the real profile; while empty, the site
 * shows no stars and no quotes (never fill them with made-up content).
 */
const PLACE_ID = 'ChIJB94LKPPxoqQRgZbkc6RLoqo'

export const GOOGLE_PROFILE: {
  url: string
  reviewUrl: string
  rating: { value: number; count: number } | null
  reviews: { author: string; stars: number; text: string }[]
} = {
  url: `https://www.google.com/maps/search/?api=1&query=Stronivo&query_place_id=${PLACE_ID}`,
  reviewUrl: `https://search.google.com/local/writereview?placeid=${PLACE_ID}`,
  rating: { value: 5, count: 1 },
  reviews: [
    {
      author: 'Anna Kurasińska',
      stars: 5,
      text: 'Profesjonalna obsługa klienta, fachowa pomoc i dostępność 24/7. Polecam na 1000%.',
    },
  ],
}
