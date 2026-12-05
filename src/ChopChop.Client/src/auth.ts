import { clientSetting } from './runtimeConfig'

export type TokenOptions = {
  authorizationParams: { audience: string; scope: string }
  cacheMode?: 'off'
}

type TokenGetter = (options: TokenOptions) => Promise<string | undefined>
export type ApiName = 'ai' | 'review' | 'recipes' | 'cookbook' | 'mealPlanner' | 'pantry' | 'equipment' | 'user'
export type ApiPermission =
  | 'recipe-generations.create'
  | 'recipe-generations.read'
  | 'recipe-generations.confirm'
  | 'reviews.create'
  | 'reviews.read'
  | 'reviews.write'
  | 'reviews.moderate'
  | 'recipes.read'
  | 'recipes.write'
  | 'recipes.publish'
  | 'cookbook.read'
  | 'cookbook.write'
  | 'mealplans.read'
  | 'mealplans.write'
  | 'pantry.read'
  | 'pantry.write'
  | 'equipment.read'
  | 'equipment.write'
  | 'users.read'
  | 'users.write'
export type PantryPermission = Extract<ApiPermission, 'pantry.read' | 'pantry.write'>
export type EquipmentPermission = Extract<ApiPermission, 'equipment.read' | 'equipment.write'>

let tokenGetter: TokenGetter | undefined

export function isDevelopmentAuthEnabled() {
  return import.meta.env.DEV && import.meta.env.VITE_DEV_AUTH === 'true'
}

export async function getTokenOrReauthenticate(
  options: TokenOptions,
  getToken: TokenGetter,
  reauthenticate: (authorizationParams: TokenOptions['authorizationParams']) => Promise<string | undefined>,
): Promise<string | undefined> {
  try {
    return await getToken(options)
  } catch (tokenError) {
    const code = typeof tokenError === 'object' && tokenError !== null && 'error' in tokenError
      ? tokenError.error : undefined
    if (typeof code !== 'string' || !['missing_refresh_token', 'invalid_grant', 'login_required', 'consent_required'].includes(code)) throw tokenError
    return reauthenticate(options.authorizationParams)
  }
}

export function setTokenGetter(getter?: TokenGetter) {
  tokenGetter = getter
}

export async function getApiAccessToken(
  api: ApiName,
  permission: ApiPermission,
  forceRefresh = false,
): Promise<string> {
  const apiAuth: Record<ApiName, { audience: string | undefined; permissions: ApiPermission[] }> = {
    ai: {
      audience: clientSetting('VITE_AUTH0_AI_RECIPE_AUDIENCE', import.meta.env.VITE_AUTH0_AI_RECIPE_AUDIENCE),
      permissions: ['recipe-generations.create', 'recipe-generations.read', 'recipe-generations.confirm'],
    },
    review: {
      audience: clientSetting('VITE_AUTH0_INTERACTIVE_REVIEW_AUDIENCE', import.meta.env.VITE_AUTH0_INTERACTIVE_REVIEW_AUDIENCE),
      permissions: ['reviews.create', 'reviews.read', 'reviews.write', 'reviews.moderate'],
    },
    recipes: {
      audience: clientSetting('VITE_AUTH0_RECIPE_MANAGEMENT_AUDIENCE', import.meta.env.VITE_AUTH0_RECIPE_MANAGEMENT_AUDIENCE),
      permissions: ['recipes.read', 'recipes.write', 'recipes.publish'],
    },
    cookbook: {
      audience: clientSetting('VITE_AUTH0_COOKBOOK_AUDIENCE', import.meta.env.VITE_AUTH0_COOKBOOK_AUDIENCE),
      permissions: ['cookbook.read', 'cookbook.write'],
    },
    mealPlanner: {
      audience: clientSetting('VITE_AUTH0_MEAL_PLANNER_AUDIENCE', import.meta.env.VITE_AUTH0_MEAL_PLANNER_AUDIENCE),
      permissions: ['mealplans.read', 'mealplans.write'],
    },
    pantry: {
      audience: clientSetting('VITE_AUTH0_PANTRY_AUDIENCE', import.meta.env.VITE_AUTH0_PANTRY_AUDIENCE),
      permissions: ['pantry.read', 'pantry.write'],
    },
    equipment: {
      audience: clientSetting('VITE_AUTH0_EQUIPMENT_AUDIENCE', import.meta.env.VITE_AUTH0_EQUIPMENT_AUDIENCE),
      permissions: ['equipment.read', 'equipment.write'],
    },
    user: {
      audience: clientSetting('VITE_AUTH0_USER_SERVICE_AUDIENCE', import.meta.env.VITE_AUTH0_USER_SERVICE_AUDIENCE),
      permissions: ['users.read', 'users.write'],
    },
  }
  const { audience, permissions } = apiAuth[api]
  if (!permissions.includes(permission)) {
    throw new Error(`Permission ${permission} is not valid for the ${api} API.`)
  }
  if (isDevelopmentAuthEnabled()) {
    return 'development-mode'
  }
  if (!audience) {
    const envVariable = {
      ai: 'VITE_AUTH0_AI_RECIPE_AUDIENCE',
      review: 'VITE_AUTH0_INTERACTIVE_REVIEW_AUDIENCE',
      recipes: 'VITE_AUTH0_RECIPE_MANAGEMENT_AUDIENCE',
      cookbook: 'VITE_AUTH0_COOKBOOK_AUDIENCE',
      mealPlanner: 'VITE_AUTH0_MEAL_PLANNER_AUDIENCE',
      pantry: 'VITE_AUTH0_PANTRY_AUDIENCE',
      equipment: 'VITE_AUTH0_EQUIPMENT_AUDIENCE',
      user: 'VITE_AUTH0_USER_SERVICE_AUDIENCE',
    }[api]
    throw new Error(`API access is not configured. Set ${envVariable} in .env.local.`)
  }
  if (!tokenGetter) {
    throw new Error('Auth0 is not ready to provide an API access token.')
  }

  const token = await tokenGetter({
    authorizationParams: { audience, scope: permission },
    ...(forceRefresh ? { cacheMode: 'off' } : {}),
  })
  if (!token) {
    throw new Error('Auth0 did not return an access token for the configured API audience.')
  }
  return token
}
