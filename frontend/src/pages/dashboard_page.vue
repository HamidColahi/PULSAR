<!--
 File: frontend/src/pages/dashboard_page.vue
 Description: PULSAR workspace dashboard with Favorites and Recent Pages
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { darkMode, language } from '@/stores/uiStore'
import TopControls from '@/components/top_controls.vue'
import PulsarNavigationHero from '@/components/navigation/PulsarNavigationHero.vue'
import { useNavigation } from '@/composables/useNavigation'
import { useTranslation } from '@/composables/useTranslation'
import axios from '@/utils/axiosInstance'
import ExternalWebComponent from '@/components/common/ExternalWebComponent.vue'

const router = useRouter()
const { navigation, loading, loadError, loadNavigation, setFavorite } = useNavigation()
const { translate } = useTranslation()
const translations = ref({})
const externalComponents = ref([])
const externalComponentsError = ref(null)
const canManageExternalComponents = ref(false)

async function loadExternalComponentManagerAccess() {
  try {
    const response = await axios.get('/external-components/manager/access')
    canManageExternalComponents.value = response.data?.can_update === true
  } catch {
    canManageExternalComponents.value = false
  }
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
  'navigation.recent_description', 'navigation.no_recent',
  'navigation.visits', 'navigation.remove_favorite', 'navigation.workspace.loading',
  'external_components.manager.open'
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

function goToPage(pageKey) {
  router.push(`/pages/${encodeURIComponent(pageKey)}`)
}

async function toggleFavorite(item) {
  try {
    await setFavorite(item.page_key, false)
  } catch (error) {
    console.error('dashboard_page: unable to update favorite', error)
  }
}

loadNavigation().catch(() => {})
loadExternalComponents()
loadExternalComponentManagerAccess()
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen">
    <TopControls pageTitleKey="dashboard_page" />
    <main class="mx-auto w-full max-w-[1500px] px-3 pb-8 pt-20 sm:px-5">
      <div v-if="canManageExternalComponents" class="mb-3 flex justify-end">
        <button
          type="button"
          class="rounded-xl border border-border px-3 py-2 text-xs font-semibold text-label transition hover:border-primary hover:text-primary"
          @click="router.push('/external-components')"
        >
          {{ t('external_components.manager.open', 'Manage external components') }}
        </button>
      </div>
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
      <PulsarNavigationHero
        :title="t('navigation.hero.title', 'Your universe, connected')"
        :subtitle="t('navigation.workspace.subtitle', 'Your permitted pages, favorites, and recent activity')"
        :stats="[
          { label: t('navigation.available_pages', 'Available pages'), value: navigation.page_count },
          { label: t('navigation.favorites', 'Favorites'), value: navigation.favorites.length },
          { label: t('navigation.recent_pages', 'Recent pages'), value: navigation.recent.length }
        ]"
      />

      <div v-if="loading" class="pulsar-surface p-6 text-sm text-muted">{{ t('navigation.workspace.loading', 'Loading workspace...') }}</div>
      <div v-else-if="loadError" class="pulsar-surface p-6 text-sm text-rose-500">{{ loadError }}</div>
      <div v-else class="grid grid-cols-1 gap-4 2xl:grid-cols-2">
        <section class="pulsar-surface p-4 sm:p-5">
          <div class="mb-4 flex items-center justify-between gap-3">
            <div>
              <h3 class="text-base font-bold text-label">{{ t('navigation.my_favorites', 'My Favorites') }}</h3>
              <p class="mt-1 text-xs text-muted">{{ t('navigation.personal_shortcuts', 'Your personal shortcuts') }}</p>
            </div>
            <span class="rounded-full bg-amber-400/15 px-2.5 py-1 text-xs font-semibold text-amber-600">{{ navigation.favorites.length }}</span>
          </div>
          <div v-if="navigation.favorites.length" class="grid grid-cols-1 gap-2 sm:grid-cols-2">
            <div v-for="item in navigation.favorites" :key="item.page_key" class="flex min-w-0 items-center gap-2 rounded-xl border border-border p-3 transition hover:border-focus">
              <button class="min-w-0 flex-1 text-start" type="button" @click="goToPage(item.page_key)">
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

        <section class="pulsar-surface p-4 sm:p-5">
          <div class="mb-4">
            <h3 class="text-base font-bold text-label">{{ t('navigation.recent_pages', 'Recent pages') }}</h3>
            <p class="mt-1 text-xs text-muted">{{ t('navigation.recent_description', 'Pages you opened recently') }}</p>
          </div>
          <div v-if="navigation.recent.length" class="divide-y divide-border">
            <button v-for="item in navigation.recent" :key="item.page_key" type="button" class="flex w-full items-center gap-3 py-3 text-start transition hover:text-primary" @click="goToPage(item.page_key)">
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
    </main>
  </div>
</template>
