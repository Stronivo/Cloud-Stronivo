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
    slug: 'easy-busy',
    name: 'Easy Busy',
    industry: 'Budownictwo · roboty ziemne',
    summary:
      'Mocna, techniczna identyfikacja dla firmy zajmującej się stabilizacją gruntu. Pełnoekranowe zdjęcia maszyn, jasna oferta i szybka ścieżka do wyceny.',
    url: 'https://easybusy.lovable.app',
    domain: 'easybusy.lovable.app',
    accent: '#D9A23A',
    subject: 'firmy budowlanej Easy Busy',
    image: '/work/easybusy',
  },
  {
    slug: 'bella-italia',
    name: 'Bella Italia',
    industry: 'Gastronomia · restauracja',
    summary:
      'Ciepły, elegancki klimat włoskiej restauracji. Szeryfowa typografia, nastrojowe wnętrza i rezerwacja stolika zawsze pod ręką.',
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
    short: 'Strony firmowe',
    body: 'Projektujemy szybkie, estetyczne i responsywne strony dopasowane do charakteru Twojej firmy.',
    tags: ['Projekt UI', 'Responsywność', 'CMS na życzenie'],
  },
  {
    no: '02',
    title: 'Landing page',
    short: 'Landing page',
    body: 'Tworzymy strony nastawione na konkretny cel — kontakt, zapytania i pozyskiwanie klientów.',
    tags: ['Jeden cel', 'Mocne CTA', 'Formularze'],
  },
  {
    no: '03',
    title: 'Odświeżanie stron',
    short: 'Redesign',
    body: 'Nadajemy istniejącym witrynom nowoczesny wygląd i poprawiamy komfort użytkowania.',
    tags: ['Redesign', 'UX', 'Nowa typografia'],
  },
  {
    no: '04',
    title: 'SEO i optymalizacja',
    short: 'SEO',
    body: 'Dbamy o techniczne podstawy widoczności w wyszukiwarkach, szybkość działania i prawidłowe wyświetlanie na urządzeniach.',
    tags: ['Core Web Vitals', 'Meta i Open Graph', 'Dostępność'],
  },
] as const

export const STEPS = [
  { no: '01', title: 'Rozmowa', body: 'Poznajemy Twoją firmę, cele i oczekiwania.' },
  { no: '02', title: 'Projekt', body: 'Tworzymy koncepcję wizualną dopasowaną do marki.' },
  { no: '03', title: 'Realizacja', body: 'Budujemy stronę, dopracowujemy szczegóły i testujemy działanie.' },
  {
    no: '04',
    title: 'Publikacja',
    body: 'Uruchamiamy gotową witrynę i pomagamy rozpocząć jej funkcjonowanie w internecie.',
  },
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
    q: 'Ile trwa wykonanie strony?',
    a: 'Prosty landing page powstaje szybciej niż rozbudowana strona firmowa. Dokładny termin ustalamy na początku współpracy, zanim zaczniemy pracę, więc od razu wiesz, kiedy strona będzie gotowa.',
  },
  {
    q: 'Czy strona będzie dobrze działać na telefonie?',
    a: 'Tak. Każdą stronę projektujemy z myślą o telefonach, tabletach i komputerach. Większość klientów wchodzi dziś na strony z telefonu, dlatego to dla nas podstawa.',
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
  {
    q: 'Pomożecie z domeną i uruchomieniem strony?',
    a: 'Tak. Po zakończeniu prac uruchamiamy gotową stronę i pomagamy przy domenie oraz pierwszych krokach, żeby wszystko działało od pierwszego dnia.',
  },
  {
    q: 'Jak zacząć współpracę?',
    a: 'Napisz do nas na kontakt@stronivo.com albo przez formularz na dole strony. Odpiszemy, zadamy kilka pytań o Twoją firmę i zaproponujemy kolejne kroki.',
  },
] as const
