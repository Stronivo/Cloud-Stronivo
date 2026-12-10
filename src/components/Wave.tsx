/**
 * Soft wave where a coloured section meets the next one. It is drawn in the colour of the
 * section it belongs to and sticks out of its top or bottom edge, over the neighbour's padding.
 * The parent section must be `relative` and must not clip (no overflow-hidden).
 */
export function Wave({ edge, className, flip = false }: { edge: 'top' | 'bottom'; className: string; flip?: boolean }) {
  const top = edge === 'top'
  return (
    <svg
      aria-hidden
      viewBox="0 0 1440 64"
      preserveAspectRatio="none"
      className={`pointer-events-none absolute inset-x-0 z-[1] block h-6 w-full sm:h-10 md:h-14 ${top ? 'wave-top bottom-[calc(100%-1px)]' : 'top-[calc(100%-1px)] rotate-180'} ${flip ? '-scale-x-100' : ''} ${className}`}
    >
      <path fill="currentColor" d="M0 64 L0 40 C240 6 480 4 720 26 C960 48 1200 50 1440 18 L1440 64 Z" />
    </svg>
  )
}
