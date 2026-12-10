// Build-time prerender: writes a complete, indexable HTML file for every route.
// Runs after `vite build` (client) and `vite build --ssr src/entry-server.tsx --outDir .ssr`.
import { readFileSync, writeFileSync, readdirSync, rmSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

const root = resolve(import.meta.dirname, '..')
const dist = join(root, 'dist')
const ssrDir = join(root, '.ssr')

const { render, ROUTES, headTags, llmsTxt, llmsFullTxt } = await import(pathToFileURL(join(ssrDir, 'entry-server.js')).href)
const template = readFileSync(join(dist, 'index.html'), 'utf8')

// Preload the display font used by the hero headline (latin + latin-ext for Polish letters).
const assets = readdirSync(join(dist, 'assets'))
const fonts = assets.filter((f) => /^space-grotesk-latin(-ext-a)?-[\w-]+\.woff2$/.test(f))
const preload = fonts
  .map((f) => `<link rel="preload" href="/assets/${f}" as="font" type="font/woff2" crossorigin />`)
  .join('\n    ')

// Page entrance: the hero fades in on the first painted frame (no wait for the JS bundle).
const introScript =
  `<script>requestAnimationFrame(function(){requestAnimationFrame(function(){document.documentElement.classList.add('intro-done')})})</script>`

// Inline the single stylesheet (~11 kB brotli): removes the render-blocking request.
// Measured on mobile Lighthouse: FCP 1.52 → 1.36 s, LCP 2.30 → 2.06 s, SI 1.74 → 1.63 s.
const cssLink = template.match(/<link rel="stylesheet"[^>]*href="(\/assets\/[^"]+\.css)"[^>]*>/)
const css = readFileSync(join(dist, cssLink[1]), 'utf8')

for (const route of ROUTES) {
  const appHtml = await render(route.path)
  const html = template
    .replace(/<!--seo:start-->[\s\S]*?<!--seo:end-->/, headTags(route))
    .replace('<!--preload-->', preload)
    .replace('<!--app-->', appHtml)
    .replace(cssLink[0], () => `<style>${css}</style>`)
    .replace('</body>', () => `${introScript}\n  </body>`)
  if (html.includes('<!--app-->') || !html.includes('<h1')) throw new Error(`prerender failed for ${route.path}`)
  writeFileSync(join(dist, route.file), html)
  console.log(`prerendered ${route.path.padEnd(22)} → dist/${route.file} (${(html.length / 1024).toFixed(1)} kB)`)
}

// GEO: plain-text summaries for AI assistants (https://llmstxt.org), built from the same data as the pages.
writeFileSync(join(dist, 'llms.txt'), llmsTxt())
writeFileSync(join(dist, 'llms-full.txt'), llmsFullTxt())
console.log('wrote dist/llms.txt, dist/llms-full.txt')

rmSync(ssrDir, { recursive: true, force: true })
