<!-- File: frontend/src/components/renderer/RendererAccessPanel.vue -->
<!-- Description: Page-scoped Renderer grant administration -->
<!-- Modified: 2026-12-05 (Asia/Baku) -->
<!-- In collaboration with GPT4 Chat Assistant: Bahram -->

<template>
  <Teleport to="body">
    <div
      v-if="open"
      class="fixed inset-0 z-[120] flex items-center justify-center bg-slate-950/50 p-3 backdrop-blur-sm"
      @click.self="emit('close')"
    >
      <section class="flex max-h-[88vh] w-full max-w-5xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl">
        <header class="flex items-center gap-3 border-b border-border px-4 py-3">
          <div class="min-w-0 flex-1">
            <h2 class="text-sm font-semibold text-label">{{ labels.title }}</h2>
            <p class="mt-1 truncate text-[11px] text-muted">{{ pageKey }}</p>
          </div>
          <button type="button" class="pulsar-action" :disabled="loading" @click="loadAccess">{{ labels.refresh }}</button>
          <button type="button" class="pulsar-action" @click="emit('close')">{{ labels.close }}</button>
        </header>

        <div v-if="error" class="mx-4 mt-3 rounded-lg border border-red-300 bg-red-50 px-3 py-2 text-xs text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300" role="alert">
          {{ error }}
        </div>

        <div class="min-h-0 flex-1 overflow-auto p-4">
          <div class="mb-3 flex flex-wrap items-center gap-2">
            <input
              v-model="searchQuery"
              type="search"
              class="min-w-[220px] flex-1 rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"
              :placeholder="labels.searchUsers"
              @keyup.enter="applySearch"
            />
            <button type="button" class="pulsar-action" :disabled="loading" @click="applySearch">{{ labels.search }}</button>
          </div>
          <div v-if="loading" class="py-8 text-center text-xs text-muted">{{ labels.loading }}</div>
          <div v-else-if="!users.length" class="py-8 text-center text-xs text-muted">{{ appliedSearch ? labels.noMatches : labels.noUsers }}</div>
          <div v-else class="overflow-x-auto rounded-lg border border-border">
            <table class="w-full min-w-[640px] border-collapse text-xs">
              <thead class="sticky top-0 bg-panel-alt">
                <tr>
                  <th class="border-b border-border px-3 py-2 text-left font-semibold text-label">{{ labels.userId }}</th>
                  <th
                    v-for="renderer in renderers"
                    :key="renderer.c_renderer_type"
                    class="border-b border-l border-border px-3 py-2 text-center font-semibold text-label"
                  >
                    <div>{{ renderer.c_title }}</div>
                    <div class="mt-1 text-[10px] font-normal text-muted">{{ renderer.c_renderer_type }} · {{ renderer.c_state }}</div>
                  </th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="user in users" :key="user.userId" class="border-b border-border last:border-b-0">
                  <td class="max-w-[280px] px-3 py-2 text-muted">
                    <div class="truncate text-xs font-semibold text-label" :title="user.userId">{{ user.fullName || user.email || labels.userId }}</div>
                    <div v-if="user.email && user.fullName" class="truncate text-[10px] text-muted">{{ user.email }}</div>
                    <div class="mt-1 truncate font-mono text-[9px] text-muted" :title="user.userId">{{ user.userId }}</div>
                    <div class="mt-1 text-[10px]" :class="user.rendererEnabled ? 'text-emerald-600' : 'text-muted'">
                      {{ user.rendererEnabled ? labels.enabled : labels.disabled }}
                    </div>
                  </td>
                  <td
                    v-for="renderer in renderers"
                    :key="renderer.c_renderer_type"
                    class="border-l border-border px-3 py-2 text-center"
                  >
                    <input
                      type="checkbox"
                      :checked="user.grants[renderer.c_renderer_type] === true"
                      :disabled="isBusy(user.userId, renderer.c_renderer_type)"
                      :aria-label="user.userId + ' ' + renderer.c_title"
                      @change="updateGrant(user.userId, renderer.c_renderer_type, $event.target.checked)"
                    />
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
          <div v-if="totalUsers > pageSize" class="mt-3 flex items-center justify-between gap-2 text-[10px] text-muted">
            <span>{{ totalUsers }} · {{ labels.page }} {{ page + 1 }} / {{ totalPages }}</span>
            <div class="flex gap-2">
              <button type="button" class="pulsar-action" :disabled="loading || page === 0" @click="changePage(-1)">{{ labels.previous }}</button>
              <button type="button" class="pulsar-action" :disabled="loading || page + 1 >= totalPages" @click="changePage(1)">{{ labels.next }}</button>
            </div>
          </div>
          <p class="mt-3 text-[10px] text-muted">
            {{ labels.note }}
          </p>
        </div>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
import { computed, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'
import { language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  open: { type: Boolean, default: false },
  pageKey: { type: String, required: true }
})

const emit = defineEmits(['close'])
const { translate } = useTranslation()
const labels = ref({
  title: 'Renderer Access Management',
  refresh: 'Refresh',
  close: 'Close',
  loading: 'Loading Renderer access...',
  noUsers: 'No active users have access to this page.',
  noMatches: 'No users match this search.',
  userId: 'User ID',
  searchUsers: 'Search name, email or user ID...',
  search: 'Search',
  page: 'Page',
  previous: 'Previous',
  next: 'Next',
  enabled: 'Renderer enabled',
  disabled: 'Renderer disabled',
  note: 'A grant takes effect only when the page Renderer capability and the Renderer type are both active.'
})
const loading = ref(false)
const error = ref('')
const rows = ref([])
const busyKeys = ref([])
const searchQuery = ref('')
const appliedSearch = ref('')
const page = ref(0)
const pageSize = 50
const totalUsers = ref(0)
const totalPages = computed(() => Math.max(1, Math.ceil(totalUsers.value / pageSize)))

const renderers = computed(() => {
  const unique = new Map()
  for (const row of rows.value) {
    if (!unique.has(row.c_renderer_type)) {
      unique.set(row.c_renderer_type, {
        c_renderer_type: row.c_renderer_type,
        c_title: row.c_title,
        c_state: row.c_state
      })
    }
  }
  return [...unique.values()]
})

const users = computed(() => {
  const grouped = new Map()
  for (const row of rows.value) {
    const userId = String(row.c_user_id)
    if (!grouped.has(userId)) grouped.set(userId, {
      userId,
      fullName: row.c_user_full_name || '',
      email: row.c_user_email || '',
      rendererEnabled: row.page_renderer_enabled === true,
      grants: {}
    })
    grouped.get(userId).grants[row.c_renderer_type] = row.is_granted === true
  }
  return [...grouped.values()]
})

function keyFor(userId, rendererType) {
  return userId + ':' + rendererType
}

function isBusy(userId, rendererType) {
  return busyKeys.value.includes(keyFor(userId, rendererType))
}

async function loadLabels() {
  const keys = {
    title: 'renderer.access.management',
    refresh: 'renderer.access.refresh',
    close: 'renderer.access.close',
    loading: 'renderer.access.loading',
    noUsers: 'renderer.access.no_users',
    noMatches: 'renderer.access.no_matches',
    userId: 'renderer.access.user_id',
    enabled: 'renderer.access.page_renderer_enabled',
    disabled: 'renderer.access.page_renderer_disabled',
    note: 'renderer.access.grant_note',
    searchUsers: 'renderer.access.search_users',
    search: 'renderer.access.search',
    page: 'renderer.access.page',
    previous: 'renderer.access.previous',
    next: 'renderer.access.next'
  }
  const next = {}
  for (const [name, key] of Object.entries(keys)) {
    const value = await translate(key, language.value)
    next[name] = value && value !== key ? value : labels.value[name]
  }
  labels.value = next
}

async function loadAccess() {
  if (!props.pageKey) return
  loading.value = true
  error.value = ''
  try {
    const response = await axios.get('/renderer/admin/access', {
      params: {
        page_key: props.pageKey,
        search: appliedSearch.value,
        limit: pageSize,
        offset: page.value
      }
    })
    rows.value = Array.isArray(response.data?.items) ? response.data.items : []
    totalUsers.value = Number(response.data?.total || 0)
  } catch (err) {
    rows.value = []
    totalUsers.value = 0
    error.value = err?.response?.data?.detail?.message ||
      err?.response?.data?.detail ||
      err?.message ||
      'Unable to load Renderer access.'
  } finally {
    loading.value = false
  }
}

async function applySearch() {
  appliedSearch.value = searchQuery.value.trim()
  page.value = 0
  await loadAccess()
}

async function changePage(delta) {
  page.value = Math.max(0, Math.min(totalPages.value - 1, page.value + delta))
  await loadAccess()
}

async function updateGrant(userId, rendererType, enabled) {
  const key = keyFor(userId, rendererType)
  if (isBusy(userId, rendererType)) return
  busyKeys.value = [...busyKeys.value, key]
  error.value = ''
  try {
    await axios.put('/renderer/admin/access', {
      c_user_id: userId,
      page_key: props.pageKey,
      c_renderer_type: rendererType,
      enabled
    })
    const row = rows.value.find(item =>
      String(item.c_user_id) === userId &&
      item.c_renderer_type === rendererType
    )
    if (row) row.is_granted = enabled
  } catch (err) {
    error.value = err?.response?.data?.detail?.message ||
      err?.response?.data?.detail ||
      err?.message ||
      'Unable to update Renderer access.'
    await loadAccess()
  } finally {
    busyKeys.value = busyKeys.value.filter(item => item !== key)
  }
}

watch(language, loadLabels, { immediate: true })

watch(
  () => [props.open, props.pageKey],
  ([isOpen], previous) => {
    if (isOpen) {
      if (previous && previous[1] !== props.pageKey) {
        searchQuery.value = ''
        appliedSearch.value = ''
        page.value = 0
      }
      loadAccess()
    }
  },
  { immediate: true }
)
</script>
