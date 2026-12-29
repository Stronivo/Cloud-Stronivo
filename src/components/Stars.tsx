/** Five stars filled up to `value` (e.g. 4.5). */
export function Stars({ value, label, className = 'text-2xl' }: { value: number; label: string; className?: string }) {
  return (
    <span role="img" aria-label={label} className={`relative inline-block whitespace-nowrap leading-none tracking-[0.1em] ${className}`}>
      <span aria-hidden className="text-line">★★★★★</span>
      <span aria-hidden className="absolute inset-y-0 left-0 overflow-hidden text-gold" style={{ width: `${(value / 5) * 100}%` }}>
        ★★★★★
      </span>
    </span>
  )
}
