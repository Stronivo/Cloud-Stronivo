import { Suspense, useCallback, useEffect, type ReactNode } from 'react'
import { Navbar } from './components/Navbar'
import { Hero } from './sections/Hero'
import { Work } from './sections/Work'
import { Services } from './sections/Services'
import { Process } from './sections/Process'
import { About } from './sections/About'
import { ValueStrip } from './sections/ValueStrip'
import { Why } from './sections/Why'
import { Collaboration } from './sections/Collaboration'
import { Reviews } from './sections/Reviews'
import { Contact } from './sections/Contact'
import { Pricing } from './sections/Pricing'
import { Faq } from './sections/Faq'
import { Footer } from './sections/Footer'
import { isLegalPath } from './pages/legalPaths'
import { isLandingPath } from './pages/landingPaths'
import { LandingPage, LegalPage } from './lazy'
import { SITE_PAGES, isSitePath, type SitePath } from './pages/sitePages'
import { PageIntro } from './components/PageIntro'
import { PageHeadingContext } from './components/headingLevel'
import { CtaBand } from './components/CtaBand'
import { ScrollProgress } from './components/ScrollProgress'

/** Suspense boundary: code-split parts (legal pages, cursor) and per-section hydration units. */
const Lazy = ({ children }: { children: ReactNode }) => <Suspense fallback={null}>{children}</Suspense>

export default function App({ path }: { path: string }) {
  const legal = isLegalPath(path) ? path : null
  const sub = isSitePath(path) ? path : null
  const landing = isLandingPath(path) ? path : null
  const notFound = !legal && !sub && !landing && path !== '/'

  const introDone = useCallback(() => document.documentElement.classList.add('intro-done'), [])

  // The inline script in the prerendered HTML usually got here first; this covers dev.
  useEffect(() => {
    requestAnimationFrame(introDone)
  }, [introDone])

  // Smooth, inertial scrolling with the mouse wheel (touch screens keep native scrolling).
  // Loaded after the page is interactive; skipped when the visitor prefers reduced motion.
  useEffect(() => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    let lenis: { destroy: () => void } | undefined
    let cancelled = false
    import('lenis').then(({ default: Lenis }) => {
      if (cancelled) return
      lenis = new Lenis({ autoRaf: true, lerp: 0.11, anchors: { offset: -96 } })
    })
    return () => {
      cancelled = true
      lenis?.destroy()
    }
  }, [])

  return (
    <div>
      <a
        href="#main"
        className="fixed left-4 top-4 z-[200] -translate-y-24 rounded-full bg-lime px-5 py-3 font-medium text-ink transition-transform focus:translate-y-0"
      >
        Przejdź do treści
      </a>
      <ScrollProgress />
      <Navbar path={path} />
      <main id="main" tabIndex={-1} className="outline-none">
        {legal ? (
          <Lazy>
            <LegalPage path={legal} />
          </Lazy>
        ) : landing ? (
          <Lazy>
            <LandingPage path={landing} />
          </Lazy>
        ) : notFound ? (
          <section className="container-x flex min-h-[80svh] flex-col justify-center pt-32">
            <p className="eyebrow">Błąd 404</p>
            <h1 className="mt-6 text-[clamp(2.6rem,8vw,7rem)] font-extrabold leading-[0.95] tracking-[-0.05em]">
              Ten kabel prowadzi donikąd.
            </h1>
            <a href="/" className="mt-10 inline-flex min-h-12 w-fit items-center rounded-full bg-lime px-6 font-medium text-ink">
              Wróć na stronę główną
            </a>
          </section>
        ) : sub ? (
          <SubPage path={sub} />
        ) : (
          <>
            <Hero />
            <ValueStrip />
            {/* Suspense boundaries (no lazy loading): React hydrates the hero and navigation first,
                then each section in its own short task instead of one long one. */}
            <Lazy>
              <Work />
            </Lazy>
            <Lazy>
              <Services />
            </Lazy>
            <Lazy>
              <Why />
            </Lazy>
            <Lazy>
              <Process />
            </Lazy>
            <Lazy>
              <About compact />
            </Lazy>
            <Lazy>
              <Collaboration />
            </Lazy>
            <Lazy>
              <Reviews />
            </Lazy>
            <Lazy>
              <Faq />
            </Lazy>
            <Lazy>
              <Contact />
            </Lazy>
          </>
        )}
      </main>
      <Footer />
    </div>
  )
}

/** One subpage: intro with H1, its sections, and a call to action. */
function SubPage({ path }: { path: SitePath }) {
  const meta = SITE_PAGES[path]
  const first = (node: ReactNode) => (
    <div className="subpage-first">
      <PageHeadingContext.Provider value="h1">{node}</PageHeadingContext.Provider>
    </div>
  )
  const body: Record<SitePath, ReactNode> = {
    '/uslugi': (
      <>
        {first(<Services />)}
        <Why />
        <Process />
      </>
    ),
    '/cennik': first(<Pricing />),
    '/realizacje': first(<Work />),
    '/o-nas': (
      <>
        {first(<About />)}
        <Collaboration />
        <Reviews />
      </>
    ),
    '/faq': first(<Faq />),
    '/kontakt': first(<Contact />),
  }
  return (
    <>
      <PageIntro crumb={meta.crumb} />
      <Lazy>{body[path]}</Lazy>
      {path !== '/kontakt' && (
        <Lazy>
          <CtaBand />
        </Lazy>
      )}
    </>
  )
}
