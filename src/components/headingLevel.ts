import { createContext, useContext } from 'react'

/** On a subpage the first section's heading is the page's <h1>; everywhere else sections use <h2>. */
export const PageHeadingContext = createContext<'h1' | 'h2'>('h2')
export const useSectionHeading = () => useContext(PageHeadingContext)
