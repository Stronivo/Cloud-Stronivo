import type { LandingPath } from '../pages/landingPaths'
import type { PRICING } from './site'

type PriceName = (typeof PRICING)[number]['name']

export type Landing = {
  title: string
  description: string
  h1: string
  lead: string
  /** areaServed in structured data: a city, or null for the whole region */
  city: string | null
  blocks: { h: string; p?: string[]; items?: { t: string; d: string }[] }[]
  prices: PriceName[]
  priceNote: string
  /** concept project shown on the page (slug from PROJECTS) */
  project?: { slug: string; text: string }
  faq: { q: string; a: string }[]
  related: LandingPath[]
}

/**
 * Landing pages for towns and kinds of websites. Every page has its own text: do not copy one and swap
 * the town's name (Google treats such pages as doorway pages). Stronivo has no published client work in
 * these towns yet, so nothing here may suggest otherwise.
 */
export const LANDINGS: Record<LandingPath, Landing> = {
  '/strony-internetowe-zory': {
    title: 'Strony internetowe Żory – od 300 zł | Stronivo',
    description:
      'Strony internetowe dla firm w Żorach od 300 zł. Jawny cennik, hosting w cenie, prosta strona w 7 dni. Stronivo to studio z Żor. Napisz i zapytaj.',
    h1: 'Strony internetowe dla firm w Żorach',
    lead: 'Stronivo działa w Żorach. Robimy strony dla lokalnych firm: od wizytówki za 300 zł po sklep internetowy za 800 zł. Cenę znasz, zanim napiszesz.',
    city: 'Żory',
    blocks: [
      {
        h: 'Dlaczego firma z Żor potrzebuje własnej strony',
        p: [
          'W mieście tej wielkości dużo zleceń idzie z polecenia. Tyle że osoba, która dostała Twój numer od znajomego, i tak najpierw wpisze nazwę firmy w Google. Jeśli nic tam nie ma, dzwoni do kogoś innego.',
          'Profil na Facebooku pomaga, ale nie każdy ma tam konto, a oferta szybko ginie pod nowymi postami. Na stronie usługi, ceny i telefon są zawsze w tym samym miejscu.',
        ],
      },
      {
        h: 'Dla kogo robimy strony w Żorach',
        items: [
          { t: 'Usługi na miejscu', d: 'Fryzjer, kosmetyczka, mechanik, gabinet. Najważniejsze są godziny, cennik i dojazd.' },
          { t: 'Firmy z dojazdem do klienta', d: 'Hydraulik, elektryk, sprzątanie, ogrody. Strona pokazuje, gdzie dojeżdżasz i jak szybko się skontaktować.' },
          { t: 'Lokale', d: 'Restauracje i kawiarnie, także te w okolicy Starego Rynku. Gość chce zobaczyć menu, zanim wyjdzie z domu.' },
          { t: 'Nowe firmy', d: 'Dopiero zaczynasz? Strona wizytówka wystarczy na start, a później można ją rozbudować.' },
        ],
      },
      {
        h: 'Co daje studio z tego samego miasta',
        p: [
          'Znamy Żory i okolicę, więc nie musisz tłumaczyć, gdzie jest Twoja dzielnica ani skąd przyjeżdżają klienci. Piszesz bezpośrednio do osoby, która robi Twoją stronę.',
          'Wszystko da się załatwić mailowo: wysyłasz opis firmy i zdjęcia, a my przygotowujemy projekt.',
        ],
      },
    ],
    prices: ['Strona wizytówka', 'Strona One Page', 'Strona firmowa', 'Sklep internetowy'],
    priceNote: 'Hosting jest w cenie. Domenę kupujesz osobno, a my pomagamy ją wybrać i podłączyć.',
    project: { slug: 'bella-italia', text: 'Tak może wyglądać strona lokalu: menu, zdjęcia wnętrza i rezerwacja stolika na pierwszym ekranie.' },
    faq: [
      { q: 'Ile kosztuje strona internetowa w Żorach?', a: 'W Stronivo od 300 zł za stronę wizytówkę. Strona One Page kosztuje 350 zł, strona firmowa 450 zł, a sklep internetowy 800 zł. To stałe ceny z cennika.' },
      { q: 'Czy w cenie 300 zł jest domena i hosting?', a: 'Hosting jest w cenie. Domenę (adres strony) kupujesz osobno na swoje dane, dzięki czemu należy do Ciebie. Pomagamy ją wybrać i podłączyć.' },
      { q: 'Jak szybko strona będzie gotowa?', a: 'Prosta strona, czyli wizytówka albo One Page, powstaje do 7 dni. Przy większych stronach termin ustalamy na początku.' },
      { q: 'Czy trzeba się spotkać?', a: 'Nie. Całą współpracę prowadzimy mailowo, więc nie tracisz czasu na dojazdy, nawet jeśli masz do nas dwie ulice.' },
    ],
    related: ['/strona-wizytowka', '/strony-internetowe-rybnik', '/strony-internetowe-jastrzebie-zdroj'],
  },

  '/strony-internetowe-rybnik': {
    title: 'Strony internetowe Rybnik – ceny od 300 zł | Stronivo',
    description:
      'Strony internetowe Rybnik: wizytówka 300 zł, strona firmowa 450 zł, wielostronicowa 550 zł. Hosting w cenie i stałe ceny. Zobacz, co warto mieć na stronie.',
    h1: 'Strony internetowe dla firm z Rybnika',
    lead: 'W Rybniku niemal w każdej branży jest kilka firm do wyboru. Dobra strona sprawia, że klient rozumie w kilka sekund, czemu ma zadzwonić właśnie do Ciebie.',
    city: 'Rybnik',
    blocks: [
      {
        h: 'Co klient porównuje, zanim wybierze',
        items: [
          { t: 'Zakres usług', d: 'Konkretna lista zamiast „kompleksowej obsługi”. Osobna podstrona dla każdej ważnej usługi.' },
          { t: 'Cenę', d: 'Choćby widełki. Kto podaje ceny, dostaje mniej pytań „a ile to kosztuje” i więcej prawdziwych zapytań.' },
          { t: 'Efekty pracy', d: 'Kilka własnych zdjęć jest lepszych niż najładniejsze zdjęcie z banku.' },
          { t: 'Kontakt', d: 'Telefon, który na komórce wybiera się jednym dotknięciem.' },
        ],
      },
      {
        h: 'Dzielnice i okolice też mają znaczenie',
        p: [
          'Rybnik jest rozległy. Ktoś z Niedobczyc, Boguszowic czy Chwałowic chce wiedzieć, czy do niego dojedziesz. Dlatego na stronie firmy usługowej opisujemy obszar działania zwykłym zdaniem, a nie listą słów kluczowych.',
          'Jeśli masz kilka różnych usług, zwykle lepsza jest strona wielostronicowa. Każda usługa dostaje własny adres, który można wysłać klientowi i który Google może pokazać osobno.',
        ],
      },
      {
        h: 'Masz już stronę, ale nie przynosi zapytań?',
        p: [
          'Często wystarczy odświeżenie: czytelny nagłówek, szybsze ładowanie i wygodny widok na telefonie. Wyślij nam adres strony, a napiszemy, co warto zmienić i czy nowa strona w ogóle ma sens.',
        ],
      },
    ],
    prices: ['Strona firmowa', 'Strona wielostronicowa', 'Strona katalogowa', 'Strona rezerwacyjna'],
    priceNote: 'Ceny są takie same dla firm z Rybnika i z Żor. Nie doliczamy nic za odległość.',
    faq: [
      { q: 'Czy pracujecie z firmami z Rybnika?', a: 'Tak. Jesteśmy z sąsiednich Żor i obsługujemy cały Rybnik oraz okolice. Współpraca odbywa się mailowo.' },
      { q: 'Ile podstron powinna mieć strona mojej firmy?', a: 'Jeśli masz jedną usługę, wystarczy strona One Page za 350 zł. Przy trzech i więcej usługach lepiej sprawdza się strona firmowa za 450 zł lub wielostronicowa za 550 zł.' },
      { q: 'Czy odświeżycie moją starą stronę?', a: 'Tak. Napisz, jaki masz adres i co Ci przeszkadza. Cenę odświeżenia podajemy po obejrzeniu strony, przed rozpoczęciem pracy.' },
      { q: 'Czy zagwarantujecie pierwsze miejsce w Google na Rybnik?', a: 'Nie, i nikt uczciwy tego nie zagwarantuje. Przygotowujemy stronę tak, żeby Google dobrze ją rozumiał: szybkie ładowanie, jasne nagłówki, opisy i dane firmy.' },
    ],
    related: ['/strona-dla-firmy-budowlanej', '/strony-internetowe-zory', '/strony-internetowe-katowice'],
  },

  '/strony-internetowe-jastrzebie-zdroj': {
    title: 'Strony internetowe Jastrzębie-Zdrój od 300 zł | Stronivo',
    description:
      'Strona internetowa dla firmy z Jastrzębia-Zdroju od 300 zł. Wygodna na telefonie, z hostingiem w cenie. Prosta strona gotowa do 7 dni.',
    h1: 'Strony internetowe w Jastrzębiu-Zdroju',
    lead: 'Proste, szybkie strony dla firm z Jastrzębia-Zdroju, zaprojektowane najpierw pod telefon. Bo właśnie z telefonu ktoś szuka fryzjera, mechanika albo obiadu w pobliżu.',
    city: 'Jastrzębie-Zdrój',
    blocks: [
      {
        h: 'Strona zaprojektowana od telefonu',
        p: [
          'Większość stron powstaje na dużym monitorze i dopiero potem jest ściskana do ekranu telefonu. My robimy odwrotnie. Najpierw sprawdzamy, czy na małym ekranie widać, czym się zajmujesz, kiedy masz otwarte i jak zadzwonić.',
          'Dopiero potem rozbudowujemy układ na komputer.',
        ],
      },
      {
        h: 'Trzy sytuacje, w których strona pomaga od razu',
        items: [
          { t: 'Klient jest na osiedlu obok', d: 'Widzi Twój adres, mapę dojazdu i godziny otwarcia. Nie musi pisać i czekać na odpowiedź.' },
          { t: 'Klient jest spoza miasta', d: 'Ktoś jedzie do Parku Zdrojowego albo wraca zza czeskiej granicy i szuka miejsca po drodze. Strona to jedyne, co o Tobie widzi.' },
          { t: 'Klient wraca', d: 'Zapisał adres strony i sprawdza nowy cennik albo wolny termin, bez przewijania starych postów.' },
        ],
      },
      {
        h: 'Zaczynasz od zera? Oto czego potrzebujemy',
        items: [
          { t: 'Kilka zdań o firmie', d: 'Co robisz, dla kogo i od kiedy. Resztę tekstu pomożemy ułożyć.' },
          { t: 'Zdjęcia', d: 'Mogą być z telefonu, byle jasne i prawdziwe.' },
          { t: 'Dane kontaktowe', d: 'Telefon, e-mail, godziny i obszar, na którym działasz.' },
        ],
      },
    ],
    prices: ['Strona wizytówka', 'Strona One Page', 'Landing Page'],
    priceNote: 'To trzy najprostsze rodzaje stron. Jeśli potrzebujesz czegoś większego, zobacz cały cennik.',
    project: { slug: 'noire', text: 'Koncepcja dla studia kosmetycznego. Na telefonie nazwa, zdjęcie i przycisk umówienia wizyty mieszczą się na pierwszym ekranie.' },
    faq: [
      { q: 'Czy strona będzie wygodna na telefonie?', a: 'Tak. Od telefonu zaczynamy projekt, a przed publikacją sprawdzamy stronę także na tablecie i komputerze.' },
      { q: 'Nie mam profesjonalnych zdjęć. Czy to problem?', a: 'Nie. Dobre zdjęcia z telefonu wystarczą. Podpowiemy, co sfotografować.' },
      { q: 'Ile czasu zajmuje prosta strona?', a: 'Wizytówka lub One Page powstaje do 7 dni od otrzymania informacji i zdjęć.' },
      { q: 'Czy mogę zacząć od wizytówki i później ją rozbudować?', a: 'Tak. Możemy dodać podstrony, galerię albo rezerwacje. Zakres i cenę zmiany ustalamy przed rozpoczęciem.' },
    ],
    related: ['/strona-wizytowka', '/strona-dla-restauracji', '/strony-internetowe-zory'],
  },

  '/strony-internetowe-katowice': {
    title: 'Strony internetowe Katowice dla małych firm | Stronivo',
    description:
      'Strony internetowe Katowice dla małych firm: landing page 400 zł, strona firmowa 450 zł, rezerwacyjna 650 zł. Jawne ceny i bezpośredni kontakt.',
    h1: 'Strony internetowe dla małych firm w Katowicach',
    lead: 'Duże agencje z Katowic często robią wycenę po rozmowie. U nas cennik jest jawny: landing page za 400 zł, strona firmowa za 450 zł, strona z rezerwacją za 650 zł.',
    city: 'Katowice',
    blocks: [
      {
        h: 'W dużym mieście wygrywa konkret',
        p: [
          'Hasło „kosmetyczka Katowice” walczy z dziesiątkami salonów. „Laminacja brwi Ligota” już z kilkoma. Dlatego przy katowickich firmach zaczynamy od pytania, w czym jesteś najlepszy i z której części miasta przychodzą klienci.',
          'Strona ma jasno odpowiadać na to jedno, konkretne pytanie klienta. Reszta oferty może poczekać niżej.',
        ],
      },
      {
        h: 'Jaka strona do jakiego celu',
        items: [
          { t: 'Reklama w Google lub na Instagramie', d: 'Landing page: jedna oferta i jeden przycisk. Nie wysyłaj płatnego ruchu na ogólną stronę główną.' },
          { t: 'Gabinet albo salon', d: 'Strona rezerwacyjna. Klient wybiera termin sam, także wieczorem, gdy nie odbierasz telefonu.' },
          { t: 'Fotograf, architekt, tatuażysta', d: 'Portfolio. Mało tekstu, dużo prac, szybkie ładowanie zdjęć.' },
          { t: 'Firma usługowa', d: 'Strona firmowa z osobnym miejscem na ofertę, realizacje i kontakt.' },
        ],
      },
      {
        h: 'Małe studio zamiast dużej agencji',
        p: [
          'Nie mamy działu handlowego ani opiekuna klienta. Rozmawiasz z osobą, która projektuje stronę. Nie poprowadzimy Ci wielkiej kampanii, ale jeśli potrzebujesz porządnej strony w rozsądnej cenie, to dokładnie to robimy.',
        ],
      },
    ],
    prices: ['Landing Page', 'Strona portfolio', 'Strona firmowa', 'Strona rezerwacyjna'],
    priceNote: 'Hosting w cenie. Domenę kupujesz osobno na swoje dane.',
    project: { slug: 'noire', text: 'Koncepcja strony studia beauty w Katowicach: usługi z cenami, galeria i umawianie wizyty.' },
    faq: [
      { q: 'Ile kosztuje strona internetowa dla firmy z Katowic?', a: 'Landing page 400 zł, strona portfolio 350 zł, strona firmowa 450 zł, strona rezerwacyjna 650 zł. Ceny są takie same niezależnie od miasta.' },
      { q: 'Czy jesteście z Katowic?', a: 'Nie, studio działa w Żorach. Firmy z Katowic obsługujemy zdalnie, mailowo.' },
      { q: 'Czy prowadzicie też reklamy Google?', a: 'Nie, robimy strony. Możemy przygotować landing page, na który skierujesz swoją reklamę.' },
      { q: 'Jak wygląda płatność?', a: 'Sposób płatności ustalamy indywidualnie przed rozpoczęciem pracy, razem z zakresem i terminem.' },
    ],
    related: ['/strona-dla-restauracji', '/tani-sklep-internetowy', '/strony-internetowe-rybnik'],
  },

  '/strona-wizytowka': {
    title: 'Strona wizytówka za 300 zł z hostingiem | Stronivo',
    description:
      'Strona wizytówka dla małej firmy za 300 zł: opis usług i kontakt, hosting w cenie, gotowa do 7 dni. Sprawdź, co zawiera i kiedy wystarczy.',
    h1: 'Strona wizytówka dla Twojej firmy za 300 zł',
    lead: 'Jedna strona z tym, co najważniejsze: kim jesteś, co robisz i jak się z Tobą skontaktować. Najprostszy sposób, żeby firma była w internecie.',
    city: null,
    blocks: [
      {
        h: 'Co jest na stronie wizytówce',
        items: [
          { t: 'Nagłówek', d: 'Jedno zdanie, z którego od razu wiadomo, czym się zajmujesz i gdzie.' },
          { t: 'Usługi', d: 'Krótka lista z opisem, a jeśli chcesz, także z cenami.' },
          { t: 'Kontakt', d: 'Telefon i e-mail do kliknięcia, godziny oraz obszar działania.' },
          { t: 'Podstawy SEO', d: 'Tytuł, opis i dane firmy, które Google potrafi odczytać.' },
        ],
      },
      {
        h: 'Wizytówka czy coś większego?',
        p: [
          'Wizytówka wystarczy, gdy klienci trafiają do Ciebie z polecenia i chcą tylko sprawdzić firmę albo znaleźć numer.',
          'Jeśli chcesz pokazać zdjęcia realizacji, opinie i kilka sekcji oferty, weź One Page za 350 zł. Gdy masz kilka różnych usług, lepsza będzie strona firmowa za 450 zł.',
        ],
      },
      {
        h: 'Od wiadomości do gotowej strony',
        items: [
          { t: 'Piszesz do nas', d: 'Wystarczy kilka zdań o firmie i dane kontaktowe.' },
          { t: 'Przygotowujemy stronę', d: 'Układamy tekst, dobieramy kolory i wysyłamy Ci do obejrzenia.' },
          { t: 'Publikujemy', d: 'Podłączamy Twoją domenę i strona działa. Całość trwa do 7 dni.' },
        ],
      },
    ],
    prices: ['Strona wizytówka', 'Strona One Page', 'Strona firmowa'],
    priceNote: '300 zł to cena za wykonanie strony razem z hostingiem. Domena jest płatna osobno, u wybranego sprzedawcy.',
    faq: [
      { q: 'Co dokładnie obejmuje 300 zł?', a: 'Projekt i wykonanie jednej strony, dopasowanie do telefonów, podstawy SEO, hosting i uruchomienie. Domenę kupujesz osobno, a my pomagamy ją podłączyć.' },
      { q: 'Czy dostanę rachunek?', a: 'Tak, na życzenie wystawiamy rachunek. Stronivo działa jako działalność nierejestrowana, więc nie wystawiamy faktur z VAT.' },
      { q: 'Kto pisze teksty na stronę?', a: 'Ty wysyłasz najważniejsze informacje, a my układamy z nich krótkie i czytelne teksty do Twojej akceptacji.' },
      { q: 'Czy mogę mieć własny adres, np. mojafirma.pl?', a: 'Tak. Kupujesz domenę na swoje dane, a my podłączamy ją do strony.' },
    ],
    related: ['/strony-internetowe-zory', '/strony-internetowe-jastrzebie-zdroj', '/strona-dla-firmy-budowlanej'],
  },

  '/strona-dla-firmy-budowlanej': {
    title: 'Strona dla firmy budowlanej i remontowej – 450 zł | Stronivo',
    description:
      'Strona internetowa dla firmy budowlanej lub remontowej za 450 zł: oferta, galeria realizacji i formularz wyceny. Żory, Rybnik i cały Śląsk.',
    h1: 'Strona internetowa dla firmy budowlanej i remontowej',
    lead: 'Oferta, zdjęcia realizacji i formularz wyceny w jednym miejscu. Klient widzi, co robisz, i od razu wysyła konkretne zapytanie. Cena: 450 zł.',
    city: null,
    blocks: [
      {
        h: 'Zdjęcia robią tu największą robotę',
        p: [
          'Nikt nie zamawia remontu łazienki po przeczytaniu, że firma jest „solidna i terminowa”. Przekonuje zdjęcie łazienki przed i po. Dlatego galeria realizacji jest na tej stronie najważniejsza.',
          'Zdjęcia zmniejszamy tak, żeby strona ładowała się szybko także na budowie, przy słabym zasięgu.',
        ],
      },
      {
        h: 'Formularz, który oszczędza telefony',
        items: [
          { t: 'Rodzaj prac', d: 'Remont łazienki, elewacja, ogrodzenie, wykończenie pod klucz.' },
          { t: 'Miejscowość', d: 'Od razu wiesz, czy to Twój rejon.' },
          { t: 'Metraż i termin', d: 'Łatwiej ocenisz, czy zlecenie pasuje do kalendarza.' },
          { t: 'Opis', d: 'Klient pisze własnymi słowami, czego potrzebuje.' },
        ],
      },
      {
        h: 'Dla jakich firm',
        p: [
          'Ekipy remontowe, wykończenia wnętrz, dachy, elewacje, brukarstwo, instalacje, roboty ziemne. Jeśli jeździsz do klientów w kilku miastach, opiszemy obszar działania tak, żeby był jasny i dla ludzi, i dla Google.',
        ],
      },
    ],
    prices: ['Strona remontowo-budowlana', 'Strona wizytówka', 'Strona wielostronicowa'],
    priceNote: 'Jeśli dopiero zaczynasz i nie masz jeszcze zdjęć realizacji, zacznij od wizytówki i rozbuduj ją później.',
    faq: [
      { q: 'Ile kosztuje strona dla firmy remontowej?', a: '450 zł. W tej cenie jest oferta usług, galeria realizacji, formularz wyceny i hosting. Domena jest płatna osobno.' },
      { q: 'Mam dużo zdjęć w telefonie. Co z nimi zrobić?', a: 'Wyślij nam najlepsze, najlepiej w parach „przed” i „po”. Wybierzemy, przytniemy i zmniejszymy je tak, żeby strona działała szybko.' },
      { q: 'Czy mogę później dodać nowe realizacje?', a: 'Tak. Napisz do nas, a dodamy nowe zdjęcia. Zakres i cenę takiej zmiany ustalamy wcześniej.' },
      { q: 'Gdzie trafiają zapytania z formularza?', a: 'Na Twój adres e-mail. Możesz odpowiedzieć klientowi od razu, jak na zwykłą wiadomość.' },
    ],
    related: ['/strony-internetowe-rybnik', '/strony-internetowe-zory', '/strona-wizytowka'],
  },

  '/strona-dla-restauracji': {
    title: 'Strona dla restauracji i kawiarni – 450 zł | Stronivo',
    description:
      'Strona internetowa dla restauracji, kawiarni lub pizzerii za 450 zł: menu czytelne na telefonie, godziny, zdjęcia i dojazd. Zobacz przykładowy projekt.',
    h1: 'Strona internetowa dla restauracji i kawiarni',
    lead: 'Menu, godziny, zdjęcia i dojazd. Gość sprawdza te cztery rzeczy, zanim wyjdzie z domu, więc dajemy je na początku. Cena: 450 zł.',
    city: null,
    blocks: [
      {
        h: 'Menu jako strona, nie plik PDF',
        p: [
          'PDF na telefonie trzeba pobrać, powiększyć i przesuwać palcem. Menu zrobione jako zwykła strona otwiera się od razu, a Google potrafi je przeczytać, więc ktoś szukający pierogów ma szansę trafić do Ciebie.',
          'Można też podać w menu alergeny i oznaczyć dania wegetariańskie.',
        ],
      },
      {
        h: 'Co jeszcze warto pokazać',
        items: [
          { t: 'Aktualne godziny', d: 'Także w święta. Nic tak nie zniechęca jak zamknięte drzwi.' },
          { t: 'Prawdziwe wnętrze', d: 'Gość chce wiedzieć, czy to miejsce na randkę, czy na obiad z dziećmi.' },
          { t: 'Dojazd i parking', d: 'Mapa otwierana w telefonie jednym dotknięciem.' },
          { t: 'Rezerwacja', d: 'Przycisk z telefonem albo pełna rezerwacja terminu w stronie rezerwacyjnej.' },
        ],
      },
      {
        h: 'Strona i Instagram razem',
        p: [
          'Instagram pokazuje dzisiejsze danie, strona odpowiada na pytania. Łączymy jedno z drugim: w profilu dajesz link do strony, a na stronie są ikony prowadzące do Twoich profili.',
        ],
      },
    ],
    prices: ['Strona restauracji / kawiarni', 'Strona rezerwacyjna', 'Strona One Page'],
    priceNote: 'Mała kawiarnia z krótkim menu często zmieści się na stronie One Page za 350 zł.',
    project: { slug: 'bella-italia', text: 'Koncepcja strony włoskiej restauracji: nastrojowe zdjęcia, menu i rezerwacja stolika od pierwszego ekranu.' },
    faq: [
      { q: 'Ile kosztuje strona dla restauracji?', a: '450 zł, a z systemem rezerwacji terminu 650 zł. Hosting jest w cenie, domena osobno.' },
      { q: 'Co, jeśli zmieni się menu albo ceny?', a: 'Wysyłasz nam nowe menu, a my je podmieniamy. Zasady takich zmian ustalamy przed startem.' },
      { q: 'Czy robicie strony dla food trucków i cukierni?', a: 'Tak. Przy food trucku najważniejsze jest miejsce postoju, a przy cukierni zdjęcia i sposób zamawiania tortów.' },
      { q: 'Czy Bella Italia to Wasz klient?', a: 'Nie, to projekt koncepcyjny, który przygotowaliśmy, żeby pokazać nasz styl pracy.' },
    ],
    related: ['/strony-internetowe-zory', '/strony-internetowe-katowice', '/strony-internetowe-jastrzebie-zdroj'],
  },

  '/tani-sklep-internetowy': {
    title: 'Tani sklep internetowy za 800 zł | Stronivo',
    description:
      'Prosty sklep internetowy za 800 zł: produkty, koszyk i zamówienia online, hosting w cenie. Zobacz, dla kogo się nadaje i co przygotować przed startem.',
    h1: 'Tani sklep internetowy dla małej firmy',
    lead: 'Produkty, koszyk i zamówienia online za 800 zł. Dla osób, które chcą zacząć sprzedawać u siebie, a nie od razu budować wielki sklep.',
    city: null,
    blocks: [
      {
        h: 'Dla kogo taki sklep ma sens',
        p: [
          'Dla małych sprzedawców: rękodzieło, lokalne produkty, kosmetyki, ubrania, upominki. Jeśli masz od kilku do kilkudziesięciu produktów, prosty sklep w zupełności wystarczy.',
          'Jeśli potrzebujesz tysięcy produktów i połączenia z magazynem, ten pakiet nie będzie dobry. Powiemy to od razu, zamiast brać zlecenie.',
        ],
      },
      {
        h: 'Własny sklep a sprzedaż na platformach',
        items: [
          { t: 'Nie konkurujesz obok siebie', d: 'Na Twojej stronie nie ma tańszych ofert innych sprzedawców tuż pod Twoim produktem.' },
          { t: 'Własna marka', d: 'Klient zapamiętuje Ciebie, a nie nazwę platformy.' },
          { t: 'Możesz mieć oba', d: 'Platforma przyprowadza nowe osoby, a własny sklep zatrzymuje stałych klientów.' },
        ],
      },
      {
        h: 'Co przygotować przed startem',
        items: [
          { t: 'Zdjęcia i opisy', d: 'Nazwa, cena, wymiary lub skład i przynajmniej jedno dobre zdjęcie każdego produktu.' },
          { t: 'Dostawa i płatności', d: 'Zdecyduj, czym wysyłasz i jak klient ma płacić. Operator płatności pobiera własną prowizję.' },
          { t: 'Regulamin i zwroty', d: 'Sklep musi mieć regulamin, politykę prywatności i zasady zwrotów. Treść najlepiej skonsultować z prawnikiem.' },
        ],
      },
    ],
    prices: ['Sklep internetowy', 'Strona katalogowa', 'Landing Page'],
    priceNote: 'Nie chcesz jeszcze przyjmować zamówień online? Strona katalogowa za 600 zł pokaże produkty bez koszyka.',
    faq: [
      { q: 'Co jest w cenie 800 zł?', a: 'Projekt i wykonanie sklepu z produktami, koszykiem i zamówieniami online oraz hosting. Domena i prowizje operatora płatności są osobno.' },
      { q: 'Ile trwa zrobienie sklepu?', a: 'Dłużej niż prosta strona, bo zależy od liczby produktów. Termin ustalamy na początku.' },
      { q: 'Czy mogę zacząć od jednego produktu?', a: 'Tak. Przy jednym produkcie często lepszy i tańszy jest landing page za 400 zł.' },
      { q: 'Czy przygotujecie regulamin sklepu?', a: 'Nie, nie udzielamy porad prawnych. Umieścimy na stronie regulamin, który nam dostarczysz.' },
    ],
    related: ['/strony-internetowe-katowice', '/strony-internetowe-rybnik', '/strona-wizytowka'],
  },
}
