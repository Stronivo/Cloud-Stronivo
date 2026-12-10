import { type CSSProperties } from 'react'
import { PROJECTS, type Project } from '../data/site'
import { Reveal, SplitText } from '../components/Reveal'
import { Arrow, MagneticLink } from '../components/Magnetic'
import { useInView } from '../hooks/useInView'

// Rendered widths: mockup ≈ 8/12 of the container on desktop, full width on phones; the phone is 24% of it.
const DESKTOP_SIZES = '(min-width: 1440px) 860px, (min-width: 768px) 60vw, 92vw'
const PHONE_SIZES = '(min-width: 1440px) 210px, (min-width: 768px) 15vw, 22vw'
const srcset = (base: string, kind: 'desktop' | 'mobile', widths: number[], ext: 'avif' | 'webp') =>
  widths.map((w) => `${base}-${kind}-${w}.${ext} ${w}w`).join(', ')

export function Work() {
  return (
    <section id="realizacje" aria-labelledby="work-title" className="relative border-t border-line/60 py-20 md:py-28">
      <div className="container-x">
        <div className="grid gap-10 md:grid-cols-12 md:items-end">
          <div className="md:col-span-8">
            <Reveal as="p" className="eyebrow mb-6">
              Realizacje
            </Reveal>
            <SplitText
              id="work-title"
              text={['Nie tylko projektujemy.', 'Tworzymy wrażenie.']}
              className="text-[1.9rem] leading-[1.1] font-semibold tracking-[-0.035em] md:text-[clamp(2.2rem,3.6vw,3.2rem)] md:leading-[1.05]"
            lineClassName="last:text-mist" />
          </div>
          <Reveal className="md:col-span-4 md:pb-3" delay={200}>
            <p className="text-lg leading-relaxed text-mist">
              Projekty pokazujące nasze podejście: czytelny układ, szybkie działanie i dopasowanie do telefonów.
            </p>
          </Reveal>
        </div>

        <Reveal
          className="mt-12 flex items-start gap-3 rounded-2xl border border-dashed border-line px-5 py-4 text-sm text-mist md:mt-16 md:items-center"
          delay={100}
        >
          <span aria-hidden className="mt-1.5 size-2 shrink-0 rounded-full bg-lime md:mt-0" />
          <p>
            <strong className="font-medium text-paper">Projekty demonstracyjne.</strong> Poniższe strony to koncepcje
            przygotowane przez Stronivo, aby pokazać nasze podejście do projektowania — nie są to realizacje dla klientów.
          </p>
        </Reveal>

        <ol className="mt-14 flex flex-col gap-20 md:mt-20 md:gap-28">
          {PROJECTS.map((p, i) => (
            <ProjectRow key={p.slug} project={p} index={i} />
          ))}
        </ol>

        <NextProject />
      </div>
    </section>
  )
}

function ProjectRow({ project: p, index }: { project: Project; index: number }) {
  const flip = index % 2 === 1
  const [imgRef, imgIn] = useInView<HTMLDivElement>({ threshold: 0.2 })

  const titleId = `project-${p.slug}`

  return (
    <li className="grid items-center gap-10 md:grid-cols-12 md:gap-8" aria-labelledby={titleId}>
      {/* Mockups */}
      <div className={`md:col-span-8 ${flip ? 'md:order-2' : ''}`}>
        <a
          href={p.url}
          target="_blank"
          rel="noopener noreferrer"
          data-cursor="view"
          data-cursor-label="Zobacz"
          className="group/m block [perspective:1600px]"
        >
          <div
            className="relative pb-[9%] transition-transform duration-700 ease-out-expo [transform-style:preserve-3d] [transform:rotateX(var(--rx,0deg))_rotateY(var(--ry,0deg))]"
          >
            {/* Desktop display */}
            <div ref={imgRef}>
            <div className={`img-reveal ${imgIn ? 'is-in' : ''} relative`}>
              <div className="img-reveal-inner overflow-hidden rounded-[18px] border border-line bg-surface p-[1.2%] shadow-[0_50px_120px_-40px_rgb(36_17_15/0.28)]">
                <div className="flex items-center gap-2 px-2 pb-2.5 pt-1 md:px-3 md:pb-3">
                  <span className="flex gap-1.5" aria-hidden>
                    <i className="size-2 rounded-full bg-[#3a414c] md:size-2.5" />
                    <i className="size-2 rounded-full bg-[#3a414c] md:size-2.5" />
                    <i className="size-2 rounded-full bg-[#3a414c] md:size-2.5" />
                  </span>
                  <span className="mx-auto flex max-w-[60%] items-center gap-2 truncate rounded-full bg-ink/70 px-3 py-1 text-[0.65rem] text-mist md:text-xs">
                    <span aria-hidden className="size-1.5 shrink-0 rounded-full bg-lime" />
                    {p.domain}
                  </span>
                </div>
                <div className="relative aspect-[16/10] overflow-hidden rounded-[10px] bg-ink">
                  <picture>
                    <source type="image/avif" srcSet={srcset(p.image, 'desktop', [900, 1600], 'avif')} sizes={DESKTOP_SIZES} />
                    <source type="image/webp" srcSet={srcset(p.image, 'desktop', [900, 1600], 'webp')} sizes={DESKTOP_SIZES} />
                    <img
                      src={`${p.image}-desktop-900.webp`}
                      width={1600}
                      height={1000}
                      loading="lazy"
                      decoding="async"
                      alt={`Projekt demonstracyjny strony internetowej ${p.subject} — widok na komputerze`}
                      className="h-full w-full object-cover object-top transition-transform duration-[1200ms] ease-out-expo group-hover/m:scale-[1.035]"
                    />
                  </picture>
                </div>
              </div>
            </div>
            </div>

            {/* Phone */}
            <div
              className={`absolute bottom-0 w-[24%] transition-transform duration-700 ease-out-expo [transform:translateZ(60px)] group-hover/m:[transform:translateZ(90px)_translateY(-14px)] ${
                flip ? 'left-0 md:left-[-3%]' : 'right-0 md:right-[-3%]'
              }`}
            >
              <div className="will-change-transform">
              <Reveal delay={450}>
                <div className="rounded-[1.6rem] border border-[#3a414c] bg-[#0b0d11] p-[5%] shadow-[0_40px_80px_-20px_rgb(36_17_15/0.28)] md:rounded-[2.2rem]">
                  <div className="relative aspect-[9/19.5] overflow-hidden rounded-[1.15rem] bg-ink md:rounded-[1.7rem]">
                    <picture>
                      <source type="image/avif" srcSet={srcset(p.image, 'mobile', [200, 400, 600], 'avif')} sizes={PHONE_SIZES} />
                      <source type="image/webp" srcSet={srcset(p.image, 'mobile', [200, 400, 600], 'webp')} sizes={PHONE_SIZES} />
                      <img
                        src={`${p.image}-mobile-400.webp`}
                        width={600}
                        height={1298}
                        loading="lazy"
                        decoding="async"
                        alt={`Projekt demonstracyjny strony internetowej ${p.subject} — widok na telefonie`}
                        className="h-full w-full object-cover object-top"
                      />
                    </picture>
                    <span aria-hidden className="absolute left-1/2 top-[2.2%] h-[3.2%] w-[32%] -translate-x-1/2 rounded-full bg-black" />
                    <span className="sr-only"> — otwiera się w nowej karcie</span>
                  </div>
                </div>
              </Reveal>
              </div>
            </div>
          </div>
        </a>
      </div>

      {/* Info */}
      <div className={`md:col-span-4 ${flip ? 'md:order-1 md:pr-14' : 'md:pl-14'}`}>
        <Reveal>
          <div className="flex items-center gap-4 text-sm text-mist">
            <span className="font-display text-paper">{String(index + 1).padStart(2, '0')}</span>
            <span aria-hidden className="h-px w-10 bg-line" />
            <span>{p.industry}</span>
          </div>
          <h3 id={titleId} className="mt-6 text-[clamp(2.2rem,4.6vw,4rem)] font-semibold leading-none tracking-[-0.04em]">
            {p.name}
          </h3>
          <p className="mt-3 inline-flex items-center gap-2 rounded-full border border-line px-3 py-1 text-xs text-mist">
            <span aria-hidden className="size-1.5 rounded-full" style={{ background: p.accent } as CSSProperties} />
            Projekt demonstracyjny
          </p>
          <p className="mt-6 leading-relaxed text-mist">{p.summary}</p>
          <div className="mt-8">
            <MagneticLink href={p.url} target="_blank" rel="noopener noreferrer" variant="ghost">
              Zobacz projekt
              <span className="sr-only"> {p.name} (otwiera się w nowej karcie)</span>
            </MagneticLink>
          </div>
        </Reveal>
      </div>
    </li>
  )
}

/** Invitation in place of inventing more projects. */
function NextProject() {
  return (
    <Reveal className="mt-20 md:mt-28">
      <div>
      <a
        href="/kontakt"
        data-cursor="link"
        className="group/btn group/n relative flex flex-col gap-10 overflow-hidden rounded-[28px] border border-line p-8 transition-colors duration-500 hover:border-lime/60 md:flex-row md:items-center md:justify-between md:p-14"
      >
        <div>
          <p className="eyebrow">Twoja firma</p>
          <p className="mt-4 font-display text-[clamp(1.7rem,3.2vw,2.6rem)] font-semibold leading-[1] tracking-[-0.04em]">
            Tu może pojawić się Twoja strona<span className="text-lime">.</span>
          </p>
        </div>
        <div className="flex items-center gap-6">
          <span className="inline-flex size-14 items-center justify-center rounded-full bg-lime text-ink">
            <Arrow />
          </span>
        </div>
      </a>
      </div>
    </Reveal>
  )
}
