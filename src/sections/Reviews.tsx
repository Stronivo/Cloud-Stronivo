import { GOOGLE_PROFILE } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { Arrow, MagneticLink } from '../components/Magnetic'

/** Five stars filled up to `value` (e.g. 4.5). */
function Stars({ value, label }: { value: number; label: string }) {
  return (
    <span role="img" aria-label={label} className="relative inline-block whitespace-nowrap text-2xl leading-none tracking-[0.1em]">
      <span aria-hidden className="text-line">★★★★★</span>
      <span aria-hidden className="absolute inset-y-0 left-0 overflow-hidden text-gold" style={{ width: `${(value / 5) * 100}%` }}>
        ★★★★★
      </span>
    </span>
  )
}

const num = (n: number) => n.toLocaleString('pl-PL', { minimumFractionDigits: 1, maximumFractionDigits: 1 })

/** Stronivo's Google profile: rating and reviews copied from Google, plus a link to add one. */
export function Reviews() {
  const { rating, reviews, url, reviewUrl } = GOOGLE_PROFILE
  return (
    <section id="opinie" aria-labelledby="reviews-title" className="relative bg-ink-2 py-20 md:py-32">
      <div className="container-x grid gap-12 lg:grid-cols-12 lg:gap-8">
        <div className="lg:col-span-5">
          <SplitText id="reviews-title" text={['Stronivo', 'w Google.']} className="h-section" />
          <Reveal delay={120}>
            <p className="mt-8 max-w-md text-lg leading-relaxed text-mist">
              Mamy swój profil firmy w Google. Współpracowaliśmy już? Zostaw opinię — pomaga innym firmom z okolicy wybrać dobrze.
            </p>
            <div className="mt-8 flex flex-col gap-3 sm:flex-row sm:flex-wrap">
              <MagneticLink href={reviewUrl} target="_blank" rel="noopener noreferrer" className="w-full sm:w-auto">
                Dodaj opinię
                <span className="sr-only"> (otwiera się w nowej karcie)</span>
              </MagneticLink>
              <MagneticLink href={url} target="_blank" rel="noopener noreferrer" variant="ghost" className="w-full sm:w-auto">
                Zobacz profil
                <span className="sr-only"> w Google (otwiera się w nowej karcie)</span>
              </MagneticLink>
            </div>
          </Reveal>
        </div>

        <Reveal className="lg:col-span-6 lg:col-start-7" delay={150}>
          <div className="rounded-2xl bg-ink p-7 md:p-10">
            <div className="flex items-center gap-4">
              <img src="/icon-192.png" alt="" width={64} height={64} loading="lazy" className="size-16 rounded-xl" />
              <div>
                <p className="text-2xl font-bold tracking-[-0.03em]">Stronivo</p>
                <p className="text-mist">Strony internetowe dla firm · Żory i Śląsk</p>
              </div>
            </div>

            {rating && (
              <div className="mt-8 flex flex-wrap items-center gap-x-4 gap-y-2">
                <span className="text-5xl font-extrabold tracking-[-0.04em]">{num(rating.value)}</span>
                <Stars value={rating.value} label={`Ocena ${num(rating.value)} na 5`} />
                <span className="text-mist">liczba opinii w Google: {rating.count}</span>
              </div>
            )}

            {reviews.map((r) => (
              <figure key={r.author} className="mt-8 border-t border-line pt-6">
                <Stars value={r.stars} label={`${r.stars} na 5 gwiazdek`} />
                <blockquote className="mt-3 text-lg leading-relaxed">{r.text}</blockquote>
                <figcaption className="mt-3 text-sm text-mist">{r.author} · opinia z Google</figcaption>
              </figure>
            ))}

            <a
              href={url}
              target="_blank"
              rel="noopener noreferrer"
              className="group/btn mt-8 inline-flex min-h-11 items-center gap-2 border-t border-line pt-4 font-semibold text-lime"
            >
              Wszystkie opinie w Google
              <span className="sr-only"> (otwiera się w nowej karcie)</span>
              <Arrow />
            </a>
          </div>
        </Reveal>
      </div>
    </section>
  )
}
