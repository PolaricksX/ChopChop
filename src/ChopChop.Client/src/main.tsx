import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { Auth0Provider } from '@auth0/auth0-react'
import './index.css'
import App from './App.tsx'
import { handleAuthRedirect } from './redirectNavigation'
import { authProviderTokenOptions } from './authProviderOptions'
import { clientSetting } from './runtimeConfig'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <Auth0Provider
      domain={clientSetting('VITE_AUTH0_DOMAIN', import.meta.env.VITE_AUTH0_DOMAIN) ?? 'dev-55ll2x7q7gclx8c2.ca.auth0.com'}
      clientId={clientSetting('VITE_AUTH0_CLIENT_ID', import.meta.env.VITE_AUTH0_CLIENT_ID) ?? '2WTazHwh53cl5B8JV7VeJu7uj414sJBk'}
      {...authProviderTokenOptions}
      cacheLocation="localstorage"
      onRedirectCallback={handleAuthRedirect}
      authorizationParams={{
        audience: clientSetting('VITE_AUTH0_COOKBOOK_AUDIENCE', import.meta.env.VITE_AUTH0_COOKBOOK_AUDIENCE),
        redirect_uri: `${window.location.origin}/`,
        scope: 'openid profile email',
      }}
    >
      <App />
    </Auth0Provider>
  </StrictMode>,
)
