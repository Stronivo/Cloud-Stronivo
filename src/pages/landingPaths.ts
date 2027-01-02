/** Local and niche landing pages: only what the router, footer and price list need (texts are in data/landings.ts). */
export const LANDING_PATHS = {
  '/strony-internetowe-zory': { crumb: 'Strony internetowe Żory', short: 'Żory', group: 'city' },
  '/strony-internetowe-rybnik': { crumb: 'Strony internetowe Rybnik', short: 'Rybnik', group: 'city' },
  '/strony-internetowe-jastrzebie-zdroj': { crumb: 'Strony internetowe Jastrzębie-Zdrój', short: 'Jastrzębie-Zdrój', group: 'city' },
  '/strony-internetowe-katowice': { crumb: 'Strony internetowe Katowice', short: 'Katowice', group: 'city' },
  '/strona-wizytowka': { crumb: 'Strona wizytówka', short: 'Strona wizytówka', group: 'type' },
  '/strona-dla-firmy-budowlanej': { crumb: 'Strona dla firmy budowlanej', short: 'Dla firmy budowlanej', group: 'type' },
  '/strona-dla-restauracji': { crumb: 'Strona dla restauracji', short: 'Dla restauracji i kawiarni', group: 'type' },
  '/tani-sklep-internetowy': { crumb: 'Tani sklep internetowy', short: 'Sklep internetowy', group: 'type' },
} as const

export type LandingPath = keyof typeof LANDING_PATHS
export const isLandingPath = (p: string): p is LandingPath => p in LANDING_PATHS

export const landingLinks = (group: 'city' | 'type') =>
  Object.entries(LANDING_PATHS)
    .filter(([, l]) => l.group === group)
    .map(([href, l]) => ({ href, label: l.short }))
