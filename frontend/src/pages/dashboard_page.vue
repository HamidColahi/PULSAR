<!--
 File: frontend/src/pages/dashboard_page.vue
 Description: PULSAR workspace dashboard with Favorites and Recent Pages
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { darkMode, language } from '@/stores/uiStore'
import TopControls from '@/components/top_controls.vue'
import PulsarNavigationHero from '@/components/navigation/PulsarNavigationHero.vue'
import { useNavigation } from '@/composables/useNavigation'
import { useTranslation } from '@/composables/useTranslation'
import axios from '@/utils/axiosInstance'
import ExternalWebComponent from '@/components/common/ExternalWebComponent.vue'
import PermissionManager from '@/components/security/PermissionManager.vue'
import RendererAccessPanel from '@/components/renderer/RendererAccessPanel.vue'

const router = useRouter()
const { navigation, loading, loadError, loadNavigation, setFavorite, flattenGroups } = useNavigation()
const { translate } = useTranslation()
const translations = ref({})
const externalComponents = ref([])
const workspace = ref(null)
const workspaceExpanded = ref(false)
const workspaceError = ref('')
const externalComponentsError = ref(null)
const administrationPermissions = ref(new Set())
const hasPermissionGrantAuthority = ref(false)
const rendererAdminPages = ref([])
const rendererAdminError = ref('')
const canManageExternalComponents = ref(false)
const rendererPageSearch = ref('')
const selectedRendererPageKey = ref('')
const permissionManagerOpen = ref(false)
const rendererAccessOpen = ref(false)
const specialPages = computed(() =>
  flattenGroups(navigation.value.groups || []).filter(item => item?.route_path)
)
const canManagePermissions = computed(() => administrationPermissions.value.has('SECURITY.PERMISSION.MANAGE') && hasPermissionGrantAuthority.value)
const canManageRenderer = computed(() => administrationPermissions.value.has('RENDERER.ACCESS.MANAGE'))
const canManageExternalComponentWorkspace = computed(() => administrationPermissions.value.has('EXTERNAL_COMPONENT.MANAGE') && canManageExternalComponents.value)
const canManageFieldGuidance = computed(() => administrationPermissions.value.has('DEVELOPER.FIELD_GUIDANCE.MANAGE'))
const canManageDictionary = computed(() => administrationPermissions.value.has('TRANSLATION.DICTIONARY.MANAGE'))
const hasAdministrationWorkspace = computed(() => canManagePermissions.value || canManageRenderer.value || canManageExternalComponentWorkspace.value || canManageFieldGuidance.value || canManageDictionary.value)
const filteredRendererPages = computed(() => {
  const query = rendererPageSearch.value.trim().toLocaleLowerCase()
  if (!query) return rendererAdminPages.value
  return rendererAdminPages.value.filter(item => `${item.page_title} ${item.page_key}`.toLocaleLowerCase().includes(query))
})

async function loadWorkspace() {
  try {
    const response = await axios.get('/profile/workspace')
    workspace.value = response.data || null
    workspaceError.value = ''
  } catch (error) {
    workspace.value = null
    workspaceError.value = error?.response?.data?.detail || 'Workspace information could not be loaded'
    console.error('dashboard_page: workspace loading failed', error)
  }
}

async function loadAdministrationCapabilities() {
  try {
    const response = await axios.get('/permissions/me')
    const effectiveGrants = Array.isArray(response.data) ? response.data.filter(grant => grant.is_effective === true) : []
    hasPermissionGrantAuthority.value = effectiveGrants.some(grant => grant.permission_code === 'SECURITY.PERMISSION.GRANT')
    administrationPermissions.value = new Set(
      effectiveGrants
        .filter(grant => grant.page_key === null && grant.global_confirmed === true)
        .map(grant => grant.permission_code)
    )

    const [rendererResult, externalResponse] = await Promise.all([
      administrationPermissions.value.has('RENDERER.ACCESS.MANAGE')
        ? axios.get('/renderer/admin/pages').then(response => ({ response })).catch(error => ({ error }))
        : Promise.resolve({ response: { data: [] } }),
      administrationPermissions.value.has('EXTERNAL_COMPONENT.MANAGE')
        ? axios.get('/external-components/manager/access').catch(() => ({ data: { can_view: false } }))
        : Promise.resolve({ data: { can_view: false } })
    ])

    rendererAdminPages.value = Array.isArray(rendererResult.response?.data)
      ? rendererResult.response.data
      : []
    rendererAdminError.value = rendererResult.error
      ? (rendererResult.error?.response?.data?.detail || 'Renderer administration pages could not be loaded.')
      : ''
    canManageExternalComponents.value = externalResponse.data?.can_view === true
    if (selectedRendererPageKey.value && !rendererAdminPages.value.some(page => page.page_key === selectedRendererPageKey.value)) {
      selectedRendererPageKey.value = ''
    }
  } catch (error) {
    administrationPermissions.value = new Set()
    hasPermissionGrantAuthority.value = false
    rendererAdminPages.value = []
    canManageExternalComponents.value = false
    console.error('dashboard_page: administration capability loading failed', error)
  }
}

function openRendererAccess() {
  if (selectedRendererPageKey.value) rendererAccessOpen.value = true
}

async function loadExternalComponents() {
  try {
    const response = await axios.get('/page/dashboard-runtime')
    externalComponents.value = (response.data?.external_components || []).filter(item => item.placement === 'DASHBOARD')
    externalComponentsError.value = null
  } catch (error) {
    externalComponents.value = []
    externalComponentsError.value = error?.response?.data?.detail || 'Dashboard components could not be loaded'
    console.error('dashboard_page: external component loading failed', error)
  }
}

const uiKeys = [
  'navigation.workspace', 'navigation.workspace.subtitle', 'navigation.hero.title',
  'navigation.available_pages', 'navigation.favorites',
  'navigation.recent_pages', 'navigation.my_favorites',
  'navigation.personal_shortcuts', 'navigation.no_favorites',
  'navigation.specialized_workspaces', 'navigation.specialized_workspaces.subtitle',
  'navigation.recent_description', 'navigation.no_recent',
  'navigation.visits', 'navigation.remove_favorite', 'navigation.workspace.loading',
  'administration.workspaceTitle', 'administration.workspaceSubtitle',
  'administration.permissions', 'administration.permissionCapability',
  'administration.renderer', 'administration.rendererCapability',
  'administration.externalComponents', 'administration.externalCapability',
  'administration.navigation', 'administration.navigationCapability',
  'administration.fieldGuidance', 'administration.fieldGuidanceCapability',
  'administration.dictionary', 'administration.dictionaryCapability',
  'administration.open', 'administration.searchPages', 'administration.selectPage',
  'administration.manageRendererAccess', 'administration.rendererNoPages',
  'onboarding.workspace.title', 'onboarding.workspace.subtitle',
  'onboarding.personal_identity', 'onboarding.personal_identity.description',
  'onboarding.my_profile', 'onboarding.profile_admin.description',
  'onboarding.profile_member.description', 'onboarding.menu.governance',
  'onboarding.manage_profile', 'onboarding.complete_identity',
]

async function loadTranslations() {
  const pageKeys = [
    ...(navigation.value.favorites || []).map(item => item.page_key),
    ...(navigation.value.recent || []).map(item => item.page_key)
  ]
  const keys = [...new Set([...uiKeys, ...pageKeys])]
  const entries = await Promise.all(
    keys.map(async key => [key, await translate(key, language.value)])
  )
  translations.value = Object.fromEntries(entries)
}

function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : (fallback || key)
}

function pageTitle(item) {
  const translated = translations.value[item.page_key]
  return translated && translated !== item.page_key
    ? translated
    : (item.title || item.page_key)
}

watch(
  () => [navigation.value.favorites, navigation.value.recent, language.value],
  loadTranslations,
  { deep: true, immediate: true }
)

function goToPage(page) {
  if (page?.route_path) {
    router.push(page.route_path)
    return
  }
  const pageKey = typeof page === 'string' ? page : page?.page_key
  if (pageKey) router.push(`/pages/${encodeURIComponent(pageKey)}`)
}

async function toggleFavorite(item) {
  try {
    await setFavorite(item.page_key, false)
  } catch (error) {
    console.error('dashboard_page: unable to update favorite', error)
  }
}

loadNavigation().catch(() => {})
loadWorkspace()
loadExternalComponents()
loadAdministrationCapabilities()
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell dashboard-page min-h-screen">
    <TopControls pageTitleKey="dashboard_page" />
    <main class="mx-auto w-full max-w-[1500px] px-3 pb-8 pt-20 sm:px-5">
      <section v-if="externalComponents.length" class="mb-4 grid grid-cols-1 gap-4">
        <ExternalWebComponent
          v-for="item in externalComponents"
          :key="item.component_key + ':' + item.slot"
          :component="item"
          :runtime-context="{}"
          @component-event="payload => console.info('Dashboard external component event', payload)"
          @component-error="payload => console.error('Dashboard external component failed', payload)"
        />
      </section>
      <div v-if="externalComponentsError" class="mb-3 text-xs text-rose-500" role="status">
        {{ externalComponentsError }}
      </div>
      <section v-if="workspace" class="pulsar-surface dashboard-panel mb-4 p-4 sm:p-5">
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div class="min-w-0 flex-1">
            <div class="flex flex-wrap items-center gap-x-3 gap-y-1">
              <h2 class="text-base font-bold text-label">{{ t('onboarding.workspace.title', 'My Workspace') }}</h2>
              <span class="text-xs font-semibold text-label">{{ workspace.full_name || workspace.email }}</span>
              <span class="text-xs text-muted">{{ workspace.profile_title }}</span>
            </div>
            <p class="mt-1 text-xs text-muted">{{ t('onboarding.workspace.subtitle', 'Your personal identity and profile responsibilities') }}</p>
          </div>
          <div class="flex shrink-0 items-center gap-2">
            <span class="rounded-full bg-primary/10 px-3 py-1 text-xs font-semibold text-primary">
              {{ workspace.profile_role }}
            </span>
            <button
              type="button"
              class="flex h-9 w-9 items-center justify-center rounded-lg border border-border text-muted transition hover:border-primary hover:text-primary"
              :aria-expanded="workspaceExpanded"
              :aria-label="workspaceExpanded ? 'Collapse My Workspace' : 'Expand My Workspace'"
              :title="workspaceExpanded ? 'Collapse My Workspace' : 'Expand My Workspace'"
              @click="workspaceExpanded = !workspaceExpanded"
            >
              <svg class="h-4 w-4 transition-transform duration-200" :class="{ 'rotate-180': workspaceExpanded }" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="m6 9 6 6 6-6" />
              </svg>
            </button>
          </div>
        </div>
        <div v-if="workspaceExpanded" class="mt-4">
          <div class="grid grid-cols-1 gap-3 md:grid-cols-2">
            <div class="rounded-xl border border-border bg-panel/60 p-4">
              <div class="text-xs font-semibold uppercase tracking-wide text-muted">{{ t('onboarding.personal_identity', 'Personal identity') }}</div>
              <div class="mt-2 text-sm font-semibold text-label">{{ workspace.full_name || workspace.email }}</div>
              <div class="mt-1 text-xs text-muted">{{ workspace.email }}</div>
              <div class="mt-3 text-xs text-muted">{{ t('onboarding.personal_identity.description', 'Your personal account identity is separate from your organization profile.') }}</div>
              <button
                type="button"
                class="mt-3 rounded-lg bg-primary/10 px-3 py-2 text-xs font-semibold text-primary transition hover:bg-primary/15"
                @click="router.push('/profile')"
              >
                {{ t('onboarding.complete_identity', 'Complete personal identity') }}
              </button>
            </div>
            <div class="rounded-xl border border-border bg-panel/60 p-4">
              <div class="text-xs font-semibold uppercase tracking-wide text-muted">{{ t('onboarding.my_profile', 'My Profile') }}</div>
              <div class="mt-2 text-sm font-semibold text-label">{{ workspace.profile_title }}</div>
              <div class="mt-1 text-xs text-muted">{{ workspace.profile_type }} · {{ workspace.profile_sector }}</div>
              <div class="mt-3 text-xs text-muted">
                <template v-if="workspace.is_profile_admin">
                  {{ t('onboarding.profile_admin.description', 'As a profile administrator, you can manage profile administrators and submit access requests for members.') }}
                </template>
                <template v-else>
                  {{ t('onboarding.profile_member.description', 'You can maintain your personal identity. Profile administration is handled by the profile administrators.') }}
                </template>
              </div>
              <button
                v-if="workspace.is_profile_admin"
                type="button"
                class="mt-3 rounded-lg bg-primary/10 px-3 py-2 text-xs font-semibold text-primary transition hover:bg-primary/15"
                @click="router.push('/profile/governance')"
              >
                {{ t('onboarding.manage_profile', 'Profile administration') }}
              </button>
            </div>
          </div>
          <p v-if="workspace.is_profile_admin" class="mt-3 rounded-lg border border-border bg-panel/60 px-3 py-2 text-xs text-muted">
            {{ t('onboarding.menu.governance', 'Application menus and page permissions are managed only by the commercial system administrator. You may submit requests, but cannot edit user menus.') }}
          </p>
        </div>
      </section>
      <div v-else-if="workspaceError" class="mb-3 text-xs text-rose-500" role="status">
        {{ workspaceError }}
      </div>
      <PulsarNavigationHero
        :title="t('navigation.hero.title', 'Your universe, connected')"
        :subtitle="t('navigation.workspace.subtitle', 'Your permitted pages, favorites, and recent activity')"
        :stats="[
          { label: t('navigation.available_pages', 'Available pages'), value: navigation.page_count },
          { label: t('navigation.favorites', 'Favorites'), value: navigation.favorites.length },
          { label: t('navigation.recent_pages', 'Recent pages'), value: navigation.recent.length }
        ]"
      />

      <section v-if="specialPages.length" class="pulsar-surface dashboard-panel mb-4 p-4 sm:p-5">
        <div class="mb-3">
          <h3 class="text-base font-bold text-label">{{ t('navigation.specialized_workspaces', 'Specialized workspaces') }}</h3>
          <p class="mt-1 text-xs text-muted">{{ t('navigation.specialized_workspaces.subtitle', 'Dedicated pages registered in PULSAR navigation.') }}</p>
        </div>
        <div class="grid grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-3">
          <button v-for="item in specialPages" :key="item.action_key || item.page_key" type="button" class="dashboard-favorite-item rounded-xl border border-border p-3 text-start transition hover:border-focus" @click="goToPage(item)">
            <span class="block text-sm font-semibold text-label">{{ pageTitle(item) }}</span>
            <span class="mt-1 block text-[10px] text-muted">{{ item.action_key || item.page_key }}</span>
          </button>
        </div>
      </section>
      <div v-if="loading" class="pulsar-surface p-6 text-sm text-muted">{{ t('navigation.workspace.loading', 'Loading workspace...') }}</div>
      <div v-else-if="loadError" class="pulsar-surface p-6 text-sm text-rose-500">{{ loadError }}</div>
      <div v-else class="grid grid-cols-1 gap-4 2xl:grid-cols-2">
        <section class="pulsar-surface dashboard-panel p-4 sm:p-5">
          <div class="mb-4 flex items-center justify-between gap-3">
            <div>
              <h3 class="text-base font-bold text-label">{{ t('navigation.my_favorites', 'My Favorites') }}</h3>
              <p class="mt-1 text-xs text-muted">{{ t('navigation.personal_shortcuts', 'Your personal shortcuts') }}</p>
            </div>
            <span class="rounded-full bg-amber-400/15 px-2.5 py-1 text-xs font-semibold text-amber-600">{{ navigation.favorites.length }}</span>
          </div>
          <div v-if="navigation.favorites.length" class="grid grid-cols-1 gap-2 sm:grid-cols-2">
            <div v-for="item in navigation.favorites" :key="item.page_key" class="dashboard-favorite-item flex min-w-0 items-center gap-2 rounded-xl border border-border p-3 transition hover:border-focus">
              <button class="min-w-0 flex-1 text-start" type="button" @click="goToPage(item)">
                <div class="truncate text-sm font-semibold text-label">{{ pageTitle(item) }}</div>
                <div class="mt-1 truncate text-[10px] text-muted">{{ item.page_key }}</div>
              </button>
              <button type="button" class="rounded-lg p-2 text-amber-500 transition hover:bg-amber-400/10" :title="t('navigation.remove_favorite', 'Remove favorite')" @click="toggleFavorite(item)">
                <svg class="h-4 w-4" viewBox="0 0 24 24" fill="currentColor"><path d="m12 2.8 2.8 5.7 6.3.9-4.6 4.5 1.1 6.3-5.6-3-5.6 3 1.1-6.3L3 9.4l6.3-.9L12 2.8Z" /></svg>
              </button>
            </div>
          </div>
          <p v-else class="rounded-lg bg-panel px-3 py-5 text-center text-xs text-muted">{{ t('navigation.no_favorites', 'No favorites yet. Add a page from the navigation menu.') }}</p>
        </section>

        <section class="pulsar-surface dashboard-panel p-4 sm:p-5">
          <div class="mb-4">
            <h3 class="text-base font-bold text-label">{{ t('navigation.recent_pages', 'Recent pages') }}</h3>
            <p class="mt-1 text-xs text-muted">{{ t('navigation.recent_description', 'Pages you opened recently') }}</p>
          </div>
          <div v-if="navigation.recent.length" class="divide-y divide-border">
            <button v-for="item in navigation.recent" :key="item.page_key" type="button" class="dashboard-recent-item flex w-full items-center gap-3 py-3 text-start transition hover:text-primary" @click="goToPage(item)">
              <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-primary/10 text-primary">
                <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="4" y="4" width="16" height="16" rx="2" /><path d="M8 8h8M8 12h8M8 16h5" /></svg>
              </span>
              <span class="min-w-0 flex-1">
                <span class="block truncate text-sm font-semibold text-label">{{ pageTitle(item) }}</span>
                <span class="mt-1 block truncate text-[10px] text-muted">{{ item.page_key }}</span>
              </span>
              <span class="text-[10px] text-muted">{{ item.open_count }} {{ t('navigation.visits', 'visits') }}</span>
            </button>
          </div>
          <p v-else class="rounded-lg bg-panel px-3 py-5 text-center text-xs text-muted">{{ t('navigation.no_recent', 'Your recently visited pages will appear here.') }}</p>
        </section>
      </div>
      <section v-if="hasAdministrationWorkspace" class="pulsar-surface dashboard-panel mb-4 p-4 sm:p-5">
        <div class="mb-4">
          <h3 class="text-base font-bold text-label">{{ t('administration.workspaceTitle', 'Administration Workspace') }}</h3>
          <p class="mt-1 text-xs text-muted">{{ t('administration.workspaceSubtitle', 'Administrative capabilities available to your account') }}</p>
        </div>
        <div class="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-3">
          <article v-if="canManagePermissions" class="rounded-xl border border-border bg-panel/60 p-4">
            <h4 class="text-sm font-semibold text-label">{{ t('administration.permissions', 'Permission Management') }}</h4>
            <p class="mt-2 min-h-10 text-xs text-muted">{{ t('administration.permissionCapability', 'Manage permission definitions and user grants.') }}</p>
            <button type="button" class="mt-3 w-full rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white hover:opacity-90" @click="permissionManagerOpen = true">{{ t('administration.open', 'Open') }}</button>
          </article>

          <article v-if="canManageRenderer" class="rounded-xl border border-border bg-panel/60 p-4">
            <h4 class="text-sm font-semibold text-label">{{ t('administration.renderer', 'Renderer Access Management') }}</h4>
            <p class="mt-2 min-h-10 text-xs text-muted">{{ t('administration.rendererCapability', 'Manage Renderer access for authorized pages.') }}</p>
            <div v-if="rendererAdminError" class="mt-3 rounded-lg border border-rose-300 bg-rose-50 px-3 py-2 text-xs text-rose-700 dark:border-rose-900/50 dark:bg-rose-950/20 dark:text-rose-300" role="status">
              {{ rendererAdminError }}
            </div>
            <p v-else-if="!rendererAdminPages.length" class="mt-3 text-xs text-muted">
              {{ t('administration.rendererNoPages', 'No pages are currently available within your Renderer administration scope.') }}
            </p>
            <div v-else class="mt-3 space-y-2">
              <input v-model="rendererPageSearch" type="search" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" :placeholder="t('administration.searchPages', 'Search pages...')" />
              <select v-model="selectedRendererPageKey" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
                <option value="">{{ t('administration.selectPage', 'Select a page') }}</option>
                <option v-for="page in filteredRendererPages" :key="page.page_key" :value="page.page_key">{{ page.page_title }} · {{ page.page_key }}</option>
              </select>
              <button type="button" class="w-full rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary disabled:opacity-40" :disabled="!selectedRendererPageKey" @click="openRendererAccess">{{ t('administration.manageRendererAccess', 'Manage Renderer Access') }}</button>
            </div>
          </article>

          <article v-if="canManageExternalComponentWorkspace" class="rounded-xl border border-border bg-panel/60 p-4">
            <h4 class="text-sm font-semibold text-label">{{ t('administration.externalComponents', 'External Component Management') }}</h4>
            <p class="mt-2 min-h-10 text-xs text-muted">{{ t('administration.externalCapability', 'Manage external component definitions and placements.') }}</p>
            <button type="button" class="mt-3 w-full rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary" @click="router.push('/external-components')">{{ t('administration.open', 'Open') }}</button>
          </article>

          <article v-if="canManageFieldGuidance" class="rounded-xl border border-border bg-panel/60 p-4">
            <h4 class="text-sm font-semibold text-label">{{ t('administration.fieldGuidance', 'Field Guidance Designer') }}</h4>
            <p class="mt-2 min-h-10 text-xs text-muted">{{ t('administration.fieldGuidanceCapability', 'Create localized, mode-specific guidance for fields across dashboard pages.') }}</p>
            <button type="button" class="mt-3 w-full rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white transition hover:opacity-90" @click="router.push('/developer/field-guidance')">{{ t('administration.open', 'Open') }}</button>
          </article>
          <article v-if="canManageDictionary" class="rounded-xl border border-border bg-panel/60 p-4">
            <h4 class="text-sm font-semibold text-label">{{ t('administration.dictionary', 'Language & Content Dictionary') }}</h4>
            <p class="mt-2 min-h-10 text-xs text-muted">{{ t('administration.dictionaryCapability', 'Manage contextual multilingual content and translations.') }}</p>
            <button type="button" class="mt-3 w-full rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary" @click="router.push('/administration/dictionary')">{{ t('administration.open', 'Open') }}</button>
          </article>
          <article v-if="administrationPermissions.has('NAVIGATION.MANAGE')" class="rounded-xl border border-border bg-panel/60 p-4">
            <h4 class="text-sm font-semibold text-label">{{ t('administration.navigation', 'Navigation Management') }}</h4>
            <p class="mt-2 min-h-10 text-xs text-muted">{{ t('administration.navigationCapability', 'Manage navigation groups, nested categories, and page placement.') }}</p>
            <button type="button" class="mt-3 w-full rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary" @click="router.push('/navigation/manage')">{{ t('administration.open', 'Open') }}</button>
          </article>
        </div>
      </section>

    </main>
    <PermissionManager v-model="permissionManagerOpen" />
    <RendererAccessPanel :open="rendererAccessOpen" :page-key="selectedRendererPageKey" @close="rendererAccessOpen = false" />
  </div>
</template>


<style scoped>
/* Dark dashboard surfaces echo the PULSAR header's indigo-cyan-violet palette. */
.dashboard-page.dark .dashboard-panel {
  position: relative;
  overflow: hidden;
  border: 1px solid rgba(129, 140, 248, 0.30);
  background:
    radial-gradient(ellipse at 2% 0%, rgba(34, 211, 238, 0.13), transparent 42%),
    radial-gradient(ellipse at 100% 100%, rgba(139, 92, 246, 0.16), transparent 48%),
    linear-gradient(132deg, #111d3b 0%, #111832 48%, #1b1740 100%);
  box-shadow:
    0 16px 38px rgba(2, 6, 23, 0.28),
    inset 0 1px 0 rgba(191, 219, 254, 0.09);
}

.dashboard-page.dark .dashboard-panel::before {
  position: absolute;
  inset: 0 0 auto;
  height: 2px;
  content: "";
  background: linear-gradient(90deg, transparent, rgba(103, 232, 249, 0.75), rgba(167, 139, 250, 0.72), transparent);
  opacity: 0.75;
  pointer-events: none;
}

.dashboard-page.dark .dashboard-panel h3 {
  color: #eef4ff;
}

.dashboard-page.dark .dashboard-panel .text-muted {
  color: #aab8d5;
}

.dashboard-page.dark .dashboard-favorite-item {
  border-color: rgba(129, 140, 248, 0.25);
  background: linear-gradient(118deg, rgba(30, 48, 87, 0.78), rgba(31, 35, 75, 0.70));
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.035);
}

.dashboard-page.dark .dashboard-favorite-item:hover {
  border-color: rgba(103, 232, 249, 0.62);
  background:
    linear-gradient(118deg, rgba(8, 145, 178, 0.22), rgba(109, 40, 217, 0.24)),
    rgba(24, 37, 72, 0.92);
  box-shadow: 0 7px 22px rgba(2, 6, 23, 0.24), 0 0 0 1px rgba(103, 232, 249, 0.08);
}

.dashboard-page.dark .dashboard-recent-item {
  border-radius: 12px;
  padding-inline: 10px;
}

.dashboard-page.dark .dashboard-recent-item:hover {
  background: linear-gradient(100deg, rgba(34, 211, 238, 0.10), rgba(139, 92, 246, 0.14));
}

.dashboard-page.dark .dashboard-recent-item:hover .text-label {
  color: #a5f3fc;
}

.dashboard-page.dark .dashboard-panel .bg-panel {
  border: 1px dashed rgba(129, 140, 248, 0.22);
  background: rgba(15, 27, 55, 0.62);
}

@media (prefers-reduced-motion: no-preference) {
  .dashboard-page.dark .dashboard-favorite-item,
  .dashboard-page.dark .dashboard-recent-item {
    transition: background 180ms ease, border-color 180ms ease, box-shadow 180ms ease;
  }
}
</style>
