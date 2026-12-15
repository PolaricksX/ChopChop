declare global {
  interface Window {
    chopChopConfig?: Record<string, string>
  }
}

export function clientSetting(name: string, fallback: string | undefined): string | undefined {
  return window.chopChopConfig?.[name] ?? fallback
}
