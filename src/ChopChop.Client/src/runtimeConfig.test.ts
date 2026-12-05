import { afterEach, describe, expect, it } from 'vitest'
import { clientSetting } from './runtimeConfig'

afterEach(() => {
  delete window.chopChopConfig
})

describe('clientSetting', () => {
  it('uses the deployed runtime value over the build-time value', () => {
    window.chopChopConfig = { VITE_PANTRY_API_URL: 'https://pantry.example' }
    expect(clientSetting('VITE_PANTRY_API_URL', 'http://localhost:5131')).toBe('https://pantry.example')
  })

  it('uses the build-time value when no runtime value exists', () => {
    expect(clientSetting('VITE_PANTRY_API_URL', 'http://localhost:5131')).toBe('http://localhost:5131')
  })
})
