<!--
 File: frontend/src/pages/administration_page.vue
 Description: Centralized Administration workspace for security and platform access
 Modified: 2026-12-10 (Asia/Baku)
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <main class="mx-auto w-full max-w-7xl space-y-5 p-4 sm:p-6" :dir="isRtl ? 'rtl' : 'ltr'">
    <header class="flex flex-wrap items-end justify-between gap-3">
      <div>
        <p class="text-[10px] font-bold uppercase tracking-[0.2em] text-primary">PULSAR</p>
        <h1 class="mt-1 text-xl font-bold text-label">{{ labels.title }}</h1>
        <p class="mt-1 text-xs text-muted">{{ labels.subtitle }}</p>
      </div>
      <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:border-primary" :disabled="loading" @click="loadAccess">
        {{ labels.refresh }}
      </button>
    </header>

    <div v-if="error" class="rounded-xl border border-rose-500/30 bg-rose-500/5 px-3 py-2 text-xs text-rose-600" role="alert">{{ error }}</div>

    <section class="grid gap-3 md:grid-cols-2 xl:grid-cols-3">
      <article v-if="canManagePermissions" class="rounded-2xl border border-border bg-panel p-4 shadow-sm">
        <div class="flex items-center gap-3">
          <span class="flex h-10 w-10 items-center justify-center rounded-xl bg-primary/10 text-primary">
            <svg viewBox="0 0 24 24" class="h-5 w-5" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 3 4.5 6v5.2c0 4.7 3.2 8 7.5 9.8 4.3-1.8 7.5-5.1 7.5-9.8V6L12 3Z"/><path d="m8.5 12 2.2 2.2 4.8-5"/></svg>
          </span>
          <div class="min-w-0 flex-1">
            <h2 class="text-sm font-semibold text-label">{{ labels.permissions }}</h2>
            <p class="mt-1 text-[10px] text-muted">{{ labels.permissionsDescription }}</p>
          </div>
        </div>
        <button type="button" class="mt-4 w-full rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white hover:opacity-90" @click="permissionManagerOpen = true">{{ labels.open }}</button>
      </article>

      <article v-if="canManageRenderer" class="rounded-2xl border border-border bg-panel p-4 shadow-sm">
        <div class="flex items-center gap-3">
          <span class="flex h-10 w-10 items-center justify-center rounded-xl bg-primary/10 text-primary">
            <svg viewBox="0 0 24 24" class="h-5 w-5" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="9" cy="8" r="3"/><path d="M3.5 19c.5-3 2.4-4.5 5.5-4.5 1.4 0 2.6.3 3.5.9M16 11v8m-4-4h8"/></svg>
          </span>
          <div class="min-w-0 flex-1">
            <h2 class="text-sm font-semibold text-label">{{ labels.renderer }}</h2>
            <p class="mt-1 text-[10px] text-muted">{{ labels.rendererDescription }}</p>
          </div>
        </div>
        <div class="mt-4 space-y-2">
          <input v-model="pageQuery" type="search" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" :placeholder="labels.searchPages" />
          <select v-model="selectedPageKey" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
            <option value="">{{ labels.selectPage }}</option>
            <option v-for="page in filteredPages" :key="page.page_key" :value="page.page_key">{{ page.title }} · {{ page.page_key }}</option>
          </select>
          <button type="button" class="w-full rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary disabled:opacity-40" :disabled="!selectedPageKey" @click="rendererAccessOpen = true">{{ labels.manageRendererAccess }}</button>
        </div>
      </article>

      <article v-if="canManageExternalComponents" class="rounded-2xl border border-border bg-panel p-4 shadow-sm">
        <div class="flex items-center gap-3">
          <span class="flex h-10 w-10 items-center justify-center rounded-xl bg-primary/10 text-primary">
            <svg viewBox="0 0 24 24" class="h-5 w-5" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M8 9h8M8 13h5M8 17h3"/></svg>
          </span>
          <div class="min-w-0 flex-1">
            <h2 class="text-sm font-semibold text-label">{{ labels.externalComponents }}</h2>
            <p class="mt-1 text-[10px] text-muted">{{ labels.externalComponentsDescription }}</p>
          </div>
        </div>
        <button type="button" class="mt-4 w-full rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary" @click="router.push('/external-components')">{{ labels.open }}</button>
      </article>
    </section>

    <div v-if="!loading && !canManagePermissions && !canManageRenderer && !canManageExternalComponents" class="rounded-xl border border-border bg-panel px-4 py-10 text-center text-sm text-muted">
      {{ labels.noAccess }}
    </div>

    <PermissionManager v-model="permissionManagerOpen" />
    <RendererAccessPanel :open="rendererAccessOpen" :page-key="selectedPageKey" @close="rendererAccessOpen = false" />
  </main>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import axios from '@/utils/axiosInstance'
import { language, languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import PermissionManager from '@/components/security/PermissionManager.vue'
import RendererAccessPanel from '@/components/renderer/RendererAccessPanel.vue'

const router = useRouter()
const { translate } = useTranslation()
const isRtl = computed(() => languageMeta.value?.is_rtl === true)
const loading = ref(false)
const error = ref('')
const grants = ref([])
const pages = ref([])
const pageQuery = ref('')
const selectedPageKey = ref('')
const canManageExternalComponents = ref(false)
const permissionManagerOpen = ref(false)
const rendererAccessOpen = ref(false)
const labels = ref({
  title: 'Administration',
  subtitle: 'Centralized administration and access management',
  refresh: 'Refresh',
  permissions: 'Permission Management',
  permissionsDescription: 'Search users and permission definitions, grant or revoke scoped permissions.',
  renderer: 'Renderer Access Management',
  rendererDescription: 'Manage export and rendering permissions for users on a selected page.',
  externalComponents: 'External Component Management',
  externalComponentsDescription: 'Manage registered external component placements.',
  open: 'Open',
  searchPages: 'Search pages...',
  selectPage: 'Select a page',
  manageRendererAccess: 'Manage Renderer Access',
  noAccess: 'You do not have access to Administration.',
  loading: 'Loading...',
  error: 'Unable to load Administration access.'
})
const translationKeys = Object.keys(labels.value).reduce((result, key) => {
  result[key] = 'administration.' + key
  return result
}, {})

async function loadLabels() {
  const next = { ...labels.value }
  for (const [name, key] of Object.entries(translationKeys)) {
    const value = await translate(key, language.value)
    if (value && value !== key) next[name] = value
  }
  labels.value = next
}

const canManagePermissions = computed(() => grants.value.some(item =>
  item.permission_code === 'SECURITY.PERMISSION.GRANT' && item.is_effective === true
))
const rendererGrants = computed(() => grants.value.filter(item =>
  item.permission_code === 'SECURITY.PERMISSION.GRANT' && item.is_effective === true
))
const canManageRenderer = computed(() => rendererGrants.value.length > 0)
const filteredPages = computed(() => {
  const query = pageQuery.value.trim().toLocaleLowerCase()
  if (!query) return pages.value
  return pages.value.filter(item =>
    (item.title + ' ' + item.page_key).toLocaleLowerCase().includes(query)
  )
})

async function loadAccess() {
  loading.value = true
  error.value = ''
  try {
    const [permissionResponse, navigationResponse, componentResponse] = await Promise.all([
      axios.get('/permissions/me'),
      axios.get('/navigation'),
      axios.get('/external-components/manager/access').catch(() => ({ data: { can_update: false } }))
    ])
    grants.value = Array.isArray(permissionResponse.data) ? permissionResponse.data : []
    const allPages = []
    const visit = groups => {
      for (const group of groups || []) {
        allPages.push(...(group.items || []))
        visit(group.children || [])
      }
    }
    visit(navigationResponse.data?.groups || [])
    const allowedKeys = new Set()
    for (const grant of rendererGrants.value) {
      if (grant.scope_type === 'SYSTEM' || grant.scope_type === 'SUBSYSTEM') {
        allPages.forEach(item => allowedKeys.add(item.page_key))
      } else if (grant.scope_type === 'PAGE' && grant.page_key) {
        allowedKeys.add(grant.page_key)
      }
    }
    pages.value = allPages.filter(item => allowedKeys.has(item.page_key))
    canManageExternalComponents.value = componentResponse.data?.can_update === true
    if (selectedPageKey.value && !pages.value.some(item => item.page_key === selectedPageKey.value)) {
      selectedPageKey.value = ''
    }
  } catch (err) {
    grants.value = []
    pages.value = []
    canManageExternalComponents.value = false
    error.value = err?.response?.data?.detail || err?.message || labels.value.error
  } finally {
    loading.value = false
  }
}

watch(language, loadLabels)
onMounted(() => {
  loadLabels()
  loadAccess()
})
</script>
