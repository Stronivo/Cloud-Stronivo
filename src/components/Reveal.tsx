import { createElement, type CSSProperties, type ElementType, type ReactNode } from 'react'
import { useInView } from '../hooks/useInView'
import { useSectionHeading } from './headingLevel'

type RevealProps = {
  as?: ElementType
  className?: string
  delay?: number
  children: ReactNode
  id?: string
}

/** Fades + lifts its children in once they scroll into view. */
export function Reveal({ as = 'div', className = '', delay = 0, children, id }: RevealProps) {
  const [ref, inView] = useInView<HTMLElement>()
  return createElement(
    as,
    { ref, id, className: `reveal ${inView ? 'is-in' : ''} ${className}`, style: { '--d': delay } as CSSProperties },
    children,
  )
}

type SplitProps = {
  as?: ElementType
  text: string | string[]
  className?: string
  lineClassName?: string
  delay?: number
  id?: string
}

/** Heading whose lines slide up one after another out of a clip. Pass an array to force line breaks. */
export function SplitText({ as, text, className = '', lineClassName = '', delay = 0, id }: SplitProps) {
  const level = useSectionHeading()
  const [ref, inView] = useInView<HTMLElement>()
  const lines = Array.isArray(text) ? text : [text]
  return createElement(
    as ?? level,
    { ref, id, className: `${inView ? 'is-in' : ''} ${className}`, style: { '--d': delay } as CSSProperties },
    lines.map((line, li) => (
      <span key={li} className={`mask-line ${lineClassName}`}>
        <span style={{ '--i': li } as CSSProperties}>
          {line}
          {li < lines.length - 1 ? ' ' : ''}
        </span>
      </span>
    )),
  )
}
