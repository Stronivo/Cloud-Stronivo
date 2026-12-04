const ITEMS = [
  'Strony internetowe',
  'Strony WWW',
  'Landing page',
  'Odświeżanie stron',
  'SEO i szybkość',
  'Strony pod telefon',
  'Żory',
  'Rybnik',
  'Jastrzębie-Zdrój',
  'Katowice',
  'Śląsk',
]

/** Slow scrolling band of what we do and where — decorative, the same words are real content below. */
export function Marquee() {
  const row = (
    <div className="flex shrink-0 items-center">
      {ITEMS.map((t) => (
        <span key={t} className="flex items-center">
          <span className="whitespace-nowrap px-5 font-display text-[clamp(1.15rem,2.4vw,1.6rem)] font-medium tracking-[-0.02em] text-paper md:px-7">
            {t}
          </span>
          <svg viewBox="0 0 40 24" className="h-4 w-7 shrink-0 md:h-5 md:w-8">
            <path d="M0 12 H22" stroke="#9e1b32" strokeWidth="3" strokeLinecap="round" />
            <rect x="20" y="5" width="12" height="14" rx="3" fill="#9e1b32" />
            <path d="M32 9 h6 M32 15 h6" stroke="#9e1b32" strokeWidth="2" strokeLinecap="round" />
          </svg>
        </span>
      ))}
    </div>
  )
  return (
    <div aria-hidden className="overflow-hidden border-y border-line/70 bg-ink-2 py-4 md:py-5">
      <div className="marquee flex w-max">
        {row}
        {row}
      </div>
    </div>
  )
}
