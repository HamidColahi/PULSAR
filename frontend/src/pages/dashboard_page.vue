<!--
 File: frontend/src/pages/dashboard_page.vue
 Description: PULSAR dashboard with metadata-driven navigation, favorites, recent pages, and quick search
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { darkMode, language, languageMeta } from '@/stores/uiStore'
import TopControls from '@/components/top_controls.vue'
import { useNavigation } from '@/composables/useNavigation'
import { useTranslation } from '@/composables/useTranslation'

const router = useRouter()
const { navigation, loading, loadError, loadNavigation, setFavorite } = useNavigation()
const { translate } = useTranslation()
const translations = ref({})
const searchText = ref('')
const expandedGroups = ref({})
const isRtl = computed(() => languageMeta.value?.is_rtl === true)

const uiTranslationKeys = [
  'navigation.workspace', 'navigation.workspace.subtitle', 'navigation.search',
  'navigation.loading', 'navigation.no_matches', 'navigation.available_pages',
  'navigation.favorites', 'navigation.recent_pages', 'navigation.my_favorites',
  'navigation.personal_shortcuts', 'navigation.no_favorites',
  'navigation.recent_description', 'navigation.no_recent', 'navigation.visits',
  'navigation.title', 'navigation.add_favorite', 'navigation.remove_favorite'
]

async function loadTranslations() {
  const pageKeys = []
  const groupCodes = []
  const visit = groups => {
    for (const group of groups || []) {
      groupCodes.push(group.group_code)
      for (const item of group.items || []) pageKeys.push(item.page_key)
      visit(group.children || [])
    }
  }
  visit(navigation.value.groups)
  const keys = [...new Set([
    ...uiTranslationKeys,
    ...pageKeys,
    ...groupCodes.map(code => `navigation.group.${code}`)
  ])]
  const entries = await Promise.all(
    keys.map(async key => [key, await translate(key, language.value)])
  )
  translations.value = Object.fromEntries(entries)
}

function t(key, fallback) {
  return translations.value[key] || fallback || key
}

function pageTitle(item) {
  const translated = translations.value[item.page_key]
  return translated && translated !== item.page_key
    ? translated
    : (item.title || item.page_key)
}

watch(
  () => [navigation.value.groups, language.value],
  loadTranslations,
  { deep: true, immediate: true }
)

function filterGroup(group, query) {
  const items = (group.items || []).filter(item =>
    !query || `${pageTitle(item)} ${item.page_key}`.toLowerCase().includes(query)
  )
  const children = (group.children || [])
    .map(child => filterGroup(child, query))
    .filter(child => child.items.length || child.children.length)
  return { ...group, items, children }
}

const filteredGroups = computed(() => {
  const query = searchText.value.trim().toLocaleLowerCase()
  return (navigation.value.groups || [])
    .map(group => filterGroup(group, query))
    .filter(group => group.items.length || group.children.length)
})

function filterUserPages(items) {
  const query = searchText.value.trim().toLocaleLowerCase()
  return (items || []).filter(item =>
    !query || `${pageTitle(item)} ${item.page_key}`.toLowerCase().includes(query)
  )
}

const filteredFavorites = computed(() => filterUserPages(navigation.value.favorites))
const filteredRecent = computed(() => filterUserPages(navigation.value.recent))

watch(() => navigation.value.groups, groups => {
  const next = { ...expandedGroups.value }
  for (const group of groups || []) {
    if (next[group.group_id] === undefined) next[group.group_id] = true
  }
  expandedGroups.value = next
}, { immediate: true })

function toggleGroup(groupId) {
  expandedGroups.value = {
    ...expandedGroups.value,
    [groupId]: !expandedGroups.value[groupId]
  }
}

function goToPage(pageKey) {
  router.push(`/pages/${encodeURIComponent(pageKey)}`)
}

async function toggleFavorite(item) {
  try {
    await setFavorite(item.page_key, !item.is_favorite)
  } catch (error) {
    console.error('dashboard_page: unable to update favorite', error)
  }
}

loadNavigation().catch(() => {})
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen">
    <TopControls pageTitleKey="dashboard_page" />
    <main :dir="isRtl ? 'rtl' : 'ltr'" class="mx-auto w-full max-w-[1800px] px-3 pb-8 pt-20 sm:px-5">
      <div class="mb-5 flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
        <div>
          <h2 class="text-xl font-bold text-label">{{ t('navigation.workspace', 'Workspace') }}</h2>
          <p class="mt-1 text-sm text-muted">{{ t('navigation.workspace.subtitle', 'Your permitted pages, favorites, and recent activity') }}</p>
        </div>
        <div class="relative w-full lg:max-w-md">
          <svg class="pointer-events-none absolute start-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
            <circle cx="10.8" cy="10.8" r="6.8" /><path d="m16 16 4.5 4.5" />
          </svg>
          <input v-model="searchText" type="search" class="w-full rounded-xl border border-border bg-panel py-3 ps-10 pe-4 text-sm text-label shadow-sm outline-none transition focus:border-focus" :placeholder="t('navigation.search', 'Search permitted pages...')" :aria-label="t('navigation.search', 'Search permitted pages...')" />
        </div>
      </div>

      <div class="grid grid-cols-1 items-start gap-4 xl:grid-cols-[290px_minmax(0,1fr)]">
        <aside class="pulsar-surface overflow-hidden">
          <div class="flex items-center justify-between border-b border-border px-4 py-3">
            <div class="flex items-center gap-2 text-sm font-bold text-label">{{ t('navigation.title', 'Navigation') }}</div>
            <span class="rounded-full bg-primary/10 px-2 py-0.5 text-xs font-semibold text-primary">{{ navigation.page_count }}</span>
          </div>
          <div v-if="loading" class="px-4 py-6 text-sm text-muted">{{ t('navigation.loading', 'Loading navigation...') }}</div>
          <div v-else-if="loadError" class="px-4 py-6 text-sm text-rose-500">{{ loadError }}</div>
          <div v-else class="max-h-[70vh] overflow-y-auto p-2">
            <section v-for="group in filteredGroups" :key="group.group_id" class="mb-1">
              <button type="button" class="flex w-full items-center gap-2 rounded-lg px-2.5 py-2 text-start text-xs font-bold uppercase tracking-wide text-muted transition hover:bg-primary/5 hover:text-label" :aria-expanded="expandedGroups[group.group_id] !== false" @click="toggleGroup(group.group_id)">
                <span class="min-w-0 flex-1 truncate">{{ t('navigation.group.' + group.group_code, group.title) }}</span>
                <span class="text-[10px]">{{ group.items.length }}</span>
                <svg class="h-3.5 w-3.5 transition-transform" :class="{ 'rotate-180': expandedGroups[group.group_id] !== false }" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m6 9 6 6 6-6" /></svg>
              </button>
              <div v-if="expandedGroups[group.group_id] !== false" class="space-y-0.5 ps-2">
                <div v-for="item in group.items" :key="item.page_key" class="group flex items-center gap-1 rounded-lg transition hover:bg-primary/10">
                  <button type="button" class="min-w-0 flex-1 truncate px-2.5 py-2 text-start text-sm text-label hover:text-primary" @click="goToPage(item.page_key)">{{ pageTitle(item) }}</button>
                  <button type="button" class="rounded-md p-1.5 text-muted hover:text-amber-500" :title="item.is_favorite ? t('navigation.remove_favorite', 'Remove favorite') : t('navigation.add_favorite', 'Add favorite')" :aria-label="item.is_favorite ? t('navigation.remove_favorite', 'Remove favorite') : t('navigation.add_favorite', 'Add favorite')" @click="toggleFavorite(item)">
                    <svg class="h-3.5 w-3.5" viewBox="0 0 24 24" :fill="item.is_favorite ? 'currentColor' : 'none'" stroke="currentColor" stroke-width="1.8"><path d="m12 2.8 2.8 5.7 6.3.9-4.6 4.5 1.1 6.3-5.6-3-5.6 3 1.1-6.3L3 9.4l6.3-.9L12 2.8Z" /></svg>
                  </button>
                </div>
                <div v-for="child in group.children" :key="child.group_id" class="ms-2 border-s border-border ps-2">
                  <div class="px-2 py-1.5 text-[11px] font-semibold text-muted">{{ t('navigation.group.' + child.group_code, child.title) }}</div>
                  <button v-for="item in child.items" :key="item.page_key" type="button" class="flex w-full items-center rounded-lg px-2.5 py-2 text-start text-sm text-label transition hover:bg-primary/10 hover:text-primary" @click="goToPage(item.page_key)">{{ pageTitle(item) }}</button>
                </div>
              </div>
            </section>
            <div v-if="!filteredGroups.length" class="px-3 py-8 text-center text-xs text-muted">{{ t('navigation.no_matches', 'No matching pages') }}</div>
          </div>
        </aside>

        <section class="min-w-0 space-y-5">
          <div class="grid grid-cols-1 gap-3 sm:grid-cols-3">
            <div class="pulsar-surface p-4"><div class="text-xs font-medium text-muted">{{ t('navigation.available_pages', 'Available pages') }}</div><div class="mt-2 text-2xl font-bold tabular-nums text-label">{{ navigation.page_count }}</div></div>
            <div class="pulsar-surface p-4"><div class="text-xs font-medium text-muted">{{ t('navigation.favorites', 'Favorites') }}</div><div class="mt-2 text-2xl font-bold tabular-nums text-label">{{ navigation.favorites.length }}</div></div>
            <div class="pulsar-surface p-4"><div class="text-xs font-medium text-muted">{{ t('navigation.recent_pages', 'Recent pages') }}</div><div class="mt-2 text-2xl font-bold tabular-nums text-label">{{ navigation.recent.length }}</div></div>
          </div>

          <section class="pulsar-surface p-4 sm:p-5">
            <div class="mb-4 flex items-center justify-between gap-3">
              <div><h3 class="text-base font-bold text-label">{{ t('navigation.my_favorites', 'My Favorites') }}</h3><p class="mt-1 text-xs text-muted">{{ t('navigation.personal_shortcuts', 'Your personal shortcuts') }}</p></div>
              <span class="rounded-full bg-amber-400/15 px-2.5 py-1 text-xs font-semibold text-amber-600">{{ filteredFavorites.length }}</span>
            </div>
            <div v-if="filteredFavorites.length" class="grid grid-cols-1 gap-2 sm:grid-cols-2 2xl:grid-cols-3">
              <div v-for="item in filteredFavorites" :key="item.page_key" class="flex min-w-0 items-center gap-2 rounded-xl border border-border p-3 transition hover:border-focus">
                <button class="min-w-0 flex-1 text-start" type="button" @click="goToPage(item.page_key)"><div class="truncate text-sm font-semibold text-label">{{ pageTitle(item) }}</div><div class="mt-1 truncate text-[10px] text-muted">{{ item.page_key }}</div></button>
                <button type="button" class="rounded-lg p-2 text-amber-500 transition hover:bg-amber-400/10" :title="t('navigation.remove_favorite', 'Remove favorite')" @click="toggleFavorite(item)">
                  <svg class="h-4 w-4" viewBox="0 0 24 24" fill="currentColor"><path d="m12 2.8 2.8 5.7 6.3.9-4.6 4.5 1.1 6.3-5.6-3-5.6 3 1.1-6.3L3 9.4l6.3-.9L12 2.8Z" /></svg>
                </button>
              </div>
            </div>
            <p v-else class="rounded-lg bg-panel px-3 py-5 text-center text-xs text-muted">{{ t('navigation.no_favorites', 'No favorites yet. Add a page from the navigation list.') }}</p>
          </section>

          <section class="pulsar-surface p-4 sm:p-5">
            <div class="mb-4"><h3 class="text-base font-bold text-label">{{ t('navigation.recent_pages', 'Recent pages') }}</h3><p class="mt-1 text-xs text-muted">{{ t('navigation.recent_description', 'Pages you opened recently') }}</p></div>
            <div v-if="filteredRecent.length" class="divide-y divide-border">
              <button v-for="item in filteredRecent" :key="item.page_key" type="button" class="flex w-full items-center gap-3 py-3 text-start transition hover:text-primary" @click="goToPage(item.page_key)">
                <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-primary/10 text-primary"><svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="4" y="4" width="16" height="16" rx="2" /><path d="M8 8h8M8 12h8M8 16h5" /></svg></span>
                <span class="min-w-0 flex-1"><span class="block truncate text-sm font-semibold text-label">{{ pageTitle(item) }}</span><span class="mt-1 block truncate text-[10px] text-muted">{{ item.page_key }}</span></span>
                <span class="text-[10px] text-muted">{{ item.open_count }} {{ t('navigation.visits', 'visits') }}</span>
              </button>
            </div>
            <p v-else class="rounded-lg bg-panel px-3 py-5 text-center text-xs text-muted">{{ t('navigation.no_recent', 'Your recently visited pages will appear here.') }}</p>
          </section>
        </section>
      </div>
    </main>
  </div>
</template>
