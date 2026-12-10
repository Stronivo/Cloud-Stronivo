/** Top of a subpage: breadcrumb (the page's <h1> is the heading of its first section). */
export function PageIntro({ crumb }: { crumb: string }) {
  return (
    <nav aria-label="Okruszki" className="container-x intro-fade pb-6 pt-28 text-sm text-mist md:pb-8 md:pt-36">
      <ol className="flex items-center gap-2">
        <li>
          <a href="/" className="transition-colors hover:text-paper">
            Strona główna
          </a>
        </li>
        <li aria-hidden>/</li>
        <li aria-current="page" className="text-paper">
          {crumb}
        </li>
      </ol>
    </nav>
  )
}
