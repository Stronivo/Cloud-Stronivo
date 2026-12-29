import { type ReactNode } from 'react'
import { SOCIALS } from '../data/site'

const ICONS: Record<(typeof SOCIALS)[number]['label'], ReactNode> = {
  Instagram: (
    <g fill="none" stroke="currentColor" strokeWidth="2">
      <rect x="3" y="3" width="18" height="18" rx="5.5" />
      <circle cx="12" cy="12" r="4.2" />
      <circle cx="17.3" cy="6.7" r="1.4" fill="currentColor" stroke="none" />
    </g>
  ),
  TikTok: (
    <path fill="currentColor" d="M13 2h3.3c.3 2.5 1.9 4.2 4.4 4.5v3.3a8 8 0 0 1-4.4-1.4v6.7A6.6 6.6 0 1 1 9.7 8.5c.4 0 .7 0 1 .1v3.5a3.2 3.2 0 1 0 2.3 3z" />
  ),
  Facebook: (
    <path fill="currentColor" d="M14 22v-8.2h2.8l.4-3.3H14V8.4c0-.9.3-1.6 1.7-1.6h1.7V3.9c-.3 0-1.3-.1-2.5-.1-2.5 0-4.2 1.5-4.2 4.3v2.4H8v3.3h2.7V22z" />
  ),
}

/** Three round buttons leading to Stronivo's social media profiles. */
export function SocialIcons({ className = '' }: { className?: string }) {
  return (
    <ul className={`flex gap-4 ${className}`}>
      {SOCIALS.map((s) => (
        <li key={s.label}>
          <a
            href={s.href}
            target="_blank"
            rel="noopener noreferrer"
            aria-label={`Stronivo — ${s.label} (otwiera się w nowej karcie)`}
            title={s.label}
            className="flex size-12 items-center justify-center rounded-full border-2 border-paper text-paper transition-[background-color,color,border-color,transform] duration-300 hover:-translate-y-1 hover:border-lime hover:bg-lime hover:text-ink"
          >
            <svg aria-hidden viewBox="0 0 24 24" className="size-5">
              {ICONS[s.label]}
            </svg>
          </a>
        </li>
      ))}
    </ul>
  )
}
