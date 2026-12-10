<!--
 File: frontend/src/components/navigation/NavigationSidebar.vue
 Description: Global permission-filtered navigation drawer with quick search
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import axios from '@/utils/axiosInstance'
import { language, languageMeta, userIdentity } from '@/stores/uiStore'
import { useNavigation } from '@/composables/useNavigation'
import { useTranslation } from '@/composables/useTranslation'
import NavigationGroup from '@/components/navigation/NavigationGroup.vue'

const props = defineProps({
  open: { type: Boolean, default: false }
})
const emit = defineEmits(['close'])
const router = useRouter()
const { navigation, loading, loadError, loadNavigation, setFavorite } = useNavigation()
const { translate } = useTranslation()
const translations = ref({})
const searchText = ref('')
const canOpenAdministration = ref(false)
const expandedGroups = ref({})
const isRtl = computed(() => languageMeta.value?.is_rtl === true)

function close() {
  emit('close')
}

function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : (fallback || key)
}

function pageTitle(item) {
  if (item.is_admin_action) return t('navigation.administration_workspace', 'Administration Workspace')
  const translated = translations.value[item.page_key]
  return translated && translated !== item.page_key
    ? translated
    : (item.title || item.page_key)
}

async function loadTranslations() {
  const keys = [
    'navigation.title', 'navigation.search', 'navigation.loading',
    'navigation.no_matches', 'navigation.add_favorite',
    'navigation.remove_favorite', 'navigation.dashboard', 'navigation.available_pages', 'navigation.administration', 'navigation.administration_workspace'
  ]
  const visit = groups => {
    for (const group of groups || []) {
      keys.push(`navigation.group.${group.group_code}`)
      for (const item of group.items || []) keys.push(item.page_key)
      visit(group.children || [])
    }
  }
  visit(navigation.value.groups)
  const entries = await Promise.all(
    [...new Set(keys)].map(async key => [key, await translate(key, language.value)])
  )
  translations.value = Object.fromEntries(entries)
}

function filterGroup(group, query) {
  const sourceItems = [...(group.items || [])]
  if (group.group_code === 'ADMIN' && canOpenAdministration.value) {
    sourceItems.push({ page_key: '__administration__', title: 'Administration', is_admin_action: true })
  }
  const items = sourceItems.filter(item =>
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

watch(
  () => props.open,
  async isOpen => {
    if (!isOpen) return
    try {
      await loadNavigation()
      await loadAdministrationAccess()
      await loadTranslations()
      const next = { ...expandedGroups.value }
      for (const group of navigation.value.groups || []) {
        if (next[group.group_id] === undefined) next[group.group_id] = true
      }
      expandedGroups.value = next
    } catch {
      return
    }
  },
  { immediate: true }
)

watch(language, () => {
  if (props.open) loadTranslations()
})

watch(() => userIdentity.value?.id, () => {
  close()
})

function goToDashboard() {
  close()
  router.push('/dashboard')
}

async function loadAdministrationAccess() {
  canOpenAdministration.value = false
  try {
    const [permissionResponse, componentResponse] = await Promise.all([
      axios.get('/permissions/me').catch(() => ({ data: [] })),
      axios.get('/external-components/manager/access').catch(() => ({ data: { can_view: false } }))
    ])
    const grants = Array.isArray(permissionResponse.data) ? permissionResponse.data : []
    canOpenAdministration.value = grants.some(item =>
      item.permission_code === 'SECURITY.PERMISSION.GRANT' && item.is_effective === true
    ) || componentResponse.data?.can_view === true
  } catch {
    canOpenAdministration.value = false
  }
}

function toggleGroup(groupId) {
  expandedGroups.value = {
    ...expandedGroups.value,
    [groupId]: !expandedGroups.value[groupId]
  }
}

async function goToPage(pageKey) {
  close()
  if (pageKey === '__administration__') {
    await router.push('/administration')
    return
  }
  await router.push(`/pages/${encodeURIComponent(pageKey)}`)
}

async function toggleFavorite(item) {
  try {
    await setFavorite(item.page_key, !item.is_favorite)
    await loadTranslations()
  } catch (error) {
    console.error('navigation_sidebar: unable to update favorite', error)
  }
}
</script>

<template>
  <Teleport to="body">
    <Transition name="navigation-drawer">
      <div v-if="open" class="fixed inset-0 z-[70] flex" :dir="isRtl ? 'rtl' : 'ltr'">
        <button type="button" class="absolute inset-0 bg-slate-950/45 backdrop-blur-[2px]" aria-label="Close navigation" @click="close"></button>
        <aside class="relative flex h-full w-[min(88vw,360px)] flex-col border-e border-border bg-panel shadow-2xl">
          <div class="flex items-center justify-between border-b border-border px-4 py-4">
            <div class="flex items-center gap-2 text-sm font-bold text-label">
              <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-primary/10 text-primary">
                <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M4 5h16M4 12h16M4 19h16" /></svg>
              </span>
              {{ t('navigation.title', 'Navigation') }}
            </div>
            <button type="button" class="rounded-lg p-2 text-muted hover:bg-primary/10 hover:text-label" aria-label="Close navigation" @click="close">
              <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m6 6 12 12M18 6 6 18" /></svg>
            </button>
          </div>

          <div class="border-b border-border p-2">
            <button type="button" class="flex w-full items-center gap-2 rounded-lg px-3 py-2 text-start text-sm font-semibold text-label transition hover:bg-primary/10 hover:text-primary" @click="goToDashboard">
              <svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1V10Z" /></svg>
              {{ t('navigation.dashboard', 'Dashboard') }}
            </button>
          </div>

          <div class="border-b border-border p-3">
            <div class="relative">
              <svg class="pointer-events-none absolute start-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="10.8" cy="10.8" r="6.8" /><path d="m16 16 4.5 4.5" /></svg>
              <input v-model="searchText" type="search" class="w-full rounded-xl border border-border bg-panel py-2.5 ps-10 pe-3 text-sm text-label outline-none focus:border-focus" :placeholder="t('navigation.search', 'Search permitted pages...')" />
            </div>
          </div>

          <div v-if="loading" class="p-5 text-sm text-muted">{{ t('navigation.loading', 'Loading navigation...') }}</div>
          <div v-else-if="loadError" class="p-5 text-sm text-rose-500">{{ loadError }}</div>
          <nav v-else class="min-h-0 flex-1 overflow-y-auto p-2">
            <NavigationGroup
              v-for="group in filteredGroups"
              :key="group.group_id"
              :group="group"
              :expanded-groups="expandedGroups"
              :page-title="pageTitle"
              :translate="t"
              :go-to-page="goToPage"
              :toggle-favorite="toggleFavorite"
              :toggle-group="toggleGroup"
            />
            <p v-if="!filteredGroups.length" class="px-3 py-8 text-center text-xs text-muted">
              {{ t('navigation.no_matches', 'No matching pages') }}
            </p>
          </nav>

          <div class="border-t border-border px-4 py-3 text-[10px] text-muted">
            {{ navigation.page_count }} {{ t('navigation.available_pages', 'available pages') }}
          </div>
        </aside>
      </div>
    </Transition>
  </Teleport>
</template>

<style scoped>
.navigation-drawer-enter-active,
.navigation-drawer-leave-active {
  transition: opacity 160ms ease;
}
.navigation-drawer-enter-from,
.navigation-drawer-leave-to {
  opacity: 0;
}
</style>
