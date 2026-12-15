import { useCallback, useEffect, type RefObject } from 'react'
import { useScrollProgress } from './useScrollProgress'

/** Rich motion only for a mouse/trackpad, and never when the visitor prefers reduced motion. */
export const canAnimatePointer = () =>
  typeof window !== 'undefined' &&
  window.matchMedia('(hover: hover) and (pointer: fine)').matches &&
  !window.matchMedia('(prefers-reduced-motion: reduce)').matches

const reduced = () => typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches

/**
 * Pointer position over `area`, written as CSS variables on `target` (default: `area`):
 * --mx and --my from -1 to 1 (0 in the middle), --gx and --gy in % (for a light that follows the cursor).
 * One write per animation frame; back to the centre when the pointer leaves.
 */
export function usePointerVars(area: RefObject<HTMLElement | null>, target?: RefObject<HTMLElement | null>) {
  useEffect(() => {
    const el = area.current
    if (!el || !canAnimatePointer()) return
    const out = () => target?.current ?? el
    let raf = 0
    let x = 0.5
    let y = 0.5
    const write = () => {
      raf = 0
      const t = out()
      t.style.setProperty('--mx', ((x - 0.5) * 2).toFixed(3))
      t.style.setProperty('--my', ((y - 0.5) * 2).toFixed(3))
      t.style.setProperty('--gx', `${(x * 100).toFixed(1)}%`)
      t.style.setProperty('--gy', `${(y * 100).toFixed(1)}%`)
    }
    const move = (e: PointerEvent) => {
      const r = el.getBoundingClientRect()
      x = Math.min(1, Math.max(0, (e.clientX - r.left) / r.width))
      y = Math.min(1, Math.max(0, (e.clientY - r.top) / r.height))
      if (!raf) raf = requestAnimationFrame(write)
    }
    const enter = () => out().classList.add('is-pointer')
    const leave = () => {
      x = 0.5
      y = 0.5
      out().classList.remove('is-pointer')
      if (!raf) raf = requestAnimationFrame(write)
    }
    el.addEventListener('pointerenter', enter)
    el.addEventListener('pointermove', move)
    el.addEventListener('pointerleave', leave)
    return () => {
      cancelAnimationFrame(raf)
      el.removeEventListener('pointerenter', enter)
      el.removeEventListener('pointermove', move)
      el.removeEventListener('pointerleave', leave)
    }
  }, [area, target])
}

/**
 * Scroll parallax: writes --sp (-1 → 1 while the element crosses the viewport, 0 in the middle)
 * on the element. Off when the visitor prefers reduced motion.
 */
export function useScrollVar(ref: RefObject<HTMLElement | null>) {
  const setSp = useCallback(
    (p: number) => {
      if (reduced()) return
      ref.current?.style.setProperty('--sp', (p * 2 - 1).toFixed(3))
    },
    [ref],
  )
  useScrollProgress(ref, setSp)
}
