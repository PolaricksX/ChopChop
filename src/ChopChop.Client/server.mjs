import { createServer } from 'node:http'
import { readFile } from 'node:fs/promises'
import { extname, resolve, sep } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(fileURLToPath(new URL('./dist/', import.meta.url)))
const configNames = [
  'VITE_AUTH0_DOMAIN', 'VITE_AUTH0_CLIENT_ID',
  'VITE_AUTH0_AI_RECIPE_AUDIENCE', 'VITE_AUTH0_INTERACTIVE_REVIEW_AUDIENCE',
  'VITE_AUTH0_RECIPE_MANAGEMENT_AUDIENCE', 'VITE_AUTH0_COOKBOOK_AUDIENCE',
  'VITE_AUTH0_MEAL_PLANNER_AUDIENCE', 'VITE_AUTH0_PANTRY_AUDIENCE',
  'VITE_AUTH0_EQUIPMENT_AUDIENCE', 'VITE_AUTH0_USER_SERVICE_AUDIENCE',
  'VITE_AI_RECIPE_API_URL', 'VITE_INTERACTIVE_REVIEW_API_URL',
  'VITE_RECIPE_MANAGEMENT_API_URL', 'VITE_COOKBOOK_API_URL',
  'VITE_MEAL_PLANNER_API_URL', 'VITE_PANTRY_API_URL',
  'VITE_EQUIPMENT_API_URL', 'VITE_USER_SERVICE_API_URL',
]
const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
}

for (const name of configNames) {
  if (!process.env[name]) throw new Error(`Missing required client setting ${name}`)
}

const server = createServer(async (request, response) => {
  response.setHeader('X-Content-Type-Options', 'nosniff')
  response.setHeader('X-Frame-Options', 'DENY')
  response.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin')
  if (request.method !== 'GET' && request.method !== 'HEAD') {
    response.writeHead(405, { Allow: 'GET, HEAD' }).end()
    return
  }
  let pathname
  try {
    pathname = new URL(request.url, 'http://localhost').pathname
  } catch {
    response.writeHead(400).end()
    return
  }
  if (pathname === '/runtime-config.js') {
    const config = Object.fromEntries(configNames.map(name => [name, process.env[name]]))
    const body = `window.chopChopConfig = ${JSON.stringify(config).replaceAll('<', '\\u003c')};`
    response.writeHead(200, { 'Content-Type': 'text/javascript; charset=utf-8', 'Cache-Control': 'no-store' }).end(body)
    return
  }
  let path
  try {
    path = resolve(root, `.${decodeURIComponent(pathname)}`)
  } catch {
    response.writeHead(400).end()
    return
  }
  if (path !== root && !path.startsWith(`${root}${sep}`)) {
    response.writeHead(403).end()
    return
  }
  if (path === root || !extname(path)) path = resolve(root, 'index.html')
  try {
    const body = await readFile(path)
    response.writeHead(200, { 'Content-Type': types[extname(path)] ?? 'application/octet-stream' }).end(body)
  } catch (error) {
    if (error.code === 'ENOENT' || error.code === 'EISDIR') {
      response.writeHead(404).end()
      return
    }
    console.error('Failed to serve client asset', error)
    response.writeHead(500).end()
  }
})

server.listen(8080, '0.0.0.0')
