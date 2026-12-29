<!-- ===============================================
File: frontend/src/components/security/PermissionManager.vue
Description: Scoped permission administration interface
Modified: 2026-11-24 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
=============================================== -->

<template>
  <div v-if="modelValue" class="fixed inset-0 z-[90] flex items-center justify-center bg-black/50 p-3" @click.self="close">
    <section class="flex max-h-[92vh] w-full max-w-5xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl">
      <header class="flex items-center justify-between border-b border-border px-4 py-3">
        <div>
          <h2 class="text-sm font-semibold text-label">{{ labels.title }}</h2>
          <p class="mt-1 text-[10px] text-muted">{{ labels.scopeNote }}</p>
        </div>
        <button class="rounded-lg px-2 py-1 text-lg text-muted hover:bg-hover" @click="close">×</button>
      </header>

      <div class="min-h-0 flex-1 overflow-y-auto p-4">
        <div v-if="error" class="mb-3 rounded-lg border border-red-300 bg-red-50 px-3 py-2 text-xs text-red-700" role="alert">
          {{ error }}
        </div>

        <div class="grid gap-4 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.25fr)]">
          <section class="space-y-3 rounded-xl border border-border p-3">
            <h3 class="text-xs font-semibold text-label">{{ labels.grant }}</h3>

            <div class="space-y-1">
              <label class="text-[10px] text-muted">{{ labels.findUser }}</label>
              <div class="flex gap-2">
                <input v-model="userQuery" class="min-w-0 flex-1 rounded-lg border border-border bg-panel px-2.5 py-2 text-xs" :placeholder="labels.userSearch" @keyup.enter="searchUsers" />
                <button class="permission-action" :disabled="loading || userQuery.trim().length < 2" @click="searchUsers">{{ labels.search }}</button>
              </div>
              <div v-if="users.length" class="max-h-36 overflow-y-auto rounded-lg border border-border">
                <button
                  v-for="user in users"
                  :key="user.c_user_id"
                  class="flex w-full flex-col border-b border-border px-2.5 py-2 text-left last:border-0 hover:bg-hover"
                  :class="selectedUserId === user.c_user_id ? 'bg-hover' : ''"
                  @click="selectUser(user)"
                >
                  <span class="text-xs font-medium text-label">{{ user.c_user_full_name || user.c_user_email }}</span>
                  <span class="text-[10px] text-muted">{{ user.c_user_email }}</span>
                </button>
              </div>
              <div v-if="selectedUser" class="rounded-lg bg-hover px-2.5 py-2 text-[10px] text-label">
                {{ labels.selectedUser }}: {{ selectedUser.c_user_full_name || selectedUser.c_user_email }}
              </div>
            </div>

            <div class="space-y-1">
              <label class="text-[10px] text-muted">{{ labels.permission }}</label>
              <div class="relative">
                <button
                  type="button"
                  class="flex w-full items-center gap-2 rounded-lg border border-border bg-panel px-2.5 py-2 text-left text-xs hover:bg-hover"
                  :aria-expanded="permissionDropdownOpen"
                  aria-haspopup="listbox"
                  @click="permissionDropdownOpen = !permissionDropdownOpen"
                >
                  <component
                    :is="resolvePermissionIcon(selectedPermission?.permission_icon)"
                    class="h-4 w-4 shrink-0 text-muted"
                    aria-hidden="true"
                  />
                  <span v-if="selectedPermission" class="min-w-0 flex-1">
                    <span class="block truncate font-medium text-label">{{ selectedPermission.localized_title || selectedPermission.permission_title }}</span>
                    <span class="block truncate text-[10px] text-muted">{{ selectedPermission.permission_code }} · {{ selectedPermission.permission_icon || 'circle-help' }}</span>
                  </span>
                  <span v-else class="min-w-0 flex-1 text-muted">{{ labels.selectPermission }}</span>
                  <span class="text-muted">⌄</span>
                </button>

                <div v-if="permissionDropdownOpen" class="absolute inset-x-0 top-full z-30 mt-1 overflow-hidden rounded-lg border border-border bg-panel shadow-xl">
                  <div class="border-b border-border p-2">
                    <input
                      v-model="permissionQuery"
                      type="search"
                      class="w-full rounded-md border border-border bg-panel px-2.5 py-2 text-xs"
                      :placeholder="labels.permissionSearch"
                      @keydown.esc="permissionDropdownOpen = false"
                    />
                  </div>
                  <div class="max-h-64 overflow-y-auto p-1" role="listbox">
                    <button
                      v-for="permission in filteredManageableCatalog"
                      :key="permission.permission_code"
                      type="button"
                      role="option"
                      :aria-selected="permissionCode === permission.permission_code"
                      class="flex w-full items-center gap-2 rounded-md px-2.5 py-2 text-left hover:bg-hover"
                      :class="permissionCode === permission.permission_code ? 'bg-hover' : ''"
                      @click="selectPermission(permission)"
                    >
                      <component
                        :is="resolvePermissionIcon(permission.permission_icon)"
                        class="h-5 w-5 shrink-0 text-label"
                        aria-hidden="true"
                      />
                      <span class="min-w-0 flex-1">
                        <span class="block truncate text-xs font-medium text-label">{{ permission.localized_title || permission.permission_title }}</span>
                        <span class="block truncate text-[10px] text-muted">{{ permission.permission_code }}</span>
                        <span class="block truncate text-[10px] text-muted">{{ permission.permission_icon || 'circle-help' }}</span>
                      </span>
                      <span v-if="permissionCode === permission.permission_code" class="text-xs text-primary">✓</span>
                    </button>
                    <p v-if="permissionQuery && !filteredManageableCatalog.length" class="px-2.5 py-3 text-center text-[10px] text-muted">{{ labels.noPermissionMatches }}</p>
                  </div>
                </div>
              </div>
              <p v-if="selectedPermissionDescription" class="text-[10px] leading-5 text-muted">{{ selectedPermissionDescription }}</p>
            </div>

            <div class="space-y-1">
              <label class="text-[10px] text-muted">{{ labels.grantScope }}</label>
              <select v-model="grantScope" class="w-full rounded-lg border border-border bg-panel px-2.5 py-2 text-xs">
                <option v-if="canGrantGlobal" value="__GLOBAL__">{{ labels.globalScope }}</option>
                <option v-for="page in manageablePages" :key="page.page_key" :value="page.page_key">
                  {{ page.page_title }} · {{ page.page_key }}
                </option>
              </select>
              <label v-if="grantScope === '__GLOBAL__'" class="flex items-start gap-2 rounded-lg border border-amber-300 bg-amber-50 px-2.5 py-2 text-[10px] text-amber-900">
                <input v-model="globalConfirmed" type="checkbox" class="mt-0.5" />
                <span>{{ labels.confirmGlobal }}</span>
              </label>
              <p v-if="grantScope === '__GLOBAL__' && !globalConfirmed" class="text-[10px] text-amber-700">
                {{ labels.globalConfirmRequired }}
              </p>
            </div>

            <div class="grid grid-cols-2 gap-2">
              <div class="space-y-1">
                <label class="text-[10px] text-muted">{{ labels.startAt }}</label>
                <input v-model="validFrom" type="datetime-local" class="w-full rounded-lg border border-border bg-panel px-2 py-2 text-[10px]" />
              </div>
              <div class="space-y-1">
                <label class="text-[10px] text-muted">{{ labels.endAt }}</label>
                <input v-model="validUntil" type="datetime-local" class="w-full rounded-lg border border-border bg-panel px-2 py-2 text-[10px]" />
              </div>
            </div>

            <div class="space-y-1">
              <label class="text-[10px] text-muted">{{ labels.reason }}</label>
              <textarea v-model="grantReason" rows="2" class="w-full rounded-lg border border-border bg-panel px-2.5 py-2 text-xs" />
            </div>

            <button class="permission-action permission-primary w-full" :disabled="loading || !selectedUserId || !permissionCode || !grantScope || (grantScope === '__GLOBAL__' && !globalConfirmed)" @click="grantPermission">
              {{ labels.grant }}
            </button>
          </section>

          <section class="min-w-0 space-y-3 rounded-xl border border-border p-3">
            <div class="flex items-center justify-between">
              <h3 class="text-xs font-semibold text-label">{{ labels.history }}</h3>
              <span v-if="selectedUser" class="truncate text-[10px] text-muted">{{ selectedUser.c_user_email }}</span>
            </div>
            <input v-if="selectedUser" v-model="historyQuery" type="search" class="w-full rounded-lg border border-border bg-panel px-2.5 py-2 text-xs" :placeholder="labels.historySearch" />

            <div v-if="!selectedUser" class="rounded-lg border border-dashed border-border px-3 py-8 text-center text-xs text-muted">
              {{ labels.selectUserFirst }}
            </div>

            <div v-else-if="history.length === 0" class="rounded-lg border border-dashed border-border px-3 py-8 text-center text-xs text-muted">
              {{ labels.noGrants }}
            </div>
            <div v-else-if="filteredHistory.length === 0" class="rounded-lg border border-dashed border-border px-3 py-8 text-center text-xs text-muted">
              {{ labels.noHistoryMatches }}
            </div>

            <div v-else class="space-y-2">
              <article v-for="grant in filteredHistory" :key="grant.permit_id" class="rounded-lg border border-border p-2.5">
                <div class="flex items-start justify-between gap-2">
                  <div class="min-w-0">
                    <div class="break-all text-xs font-semibold text-label">{{ grant.permission_code }}</div>
                    <div class="mt-0.5 text-[10px] text-muted">{{ grant.permission_title }} · {{ grant.page_key || labels.globalScope }}</div>
                    <p v-if="localizedPermissionDescription(grant)" class="mt-1 text-[10px] leading-5 text-muted">{{ localizedPermissionDescription(grant) }}</p>
                  </div>
                  <span class="shrink-0 rounded-full px-2 py-0.5 text-[10px]" :class="grant.is_effective ? 'bg-emerald-100 text-emerald-700' : 'bg-hover text-muted'">
                    {{ grant.is_effective ? labels.active : labels.inactive }}
                  </span>
                </div>
                <div class="mt-2 grid grid-cols-2 gap-2 text-[10px] text-muted">
                  <span>{{ labels.startAt }}: {{ formatDate(grant.valid_from) }}</span>
                  <span>{{ labels.endAt }}: {{ grant.valid_until ? formatDate(grant.valid_until) : '—' }}</span>
                  <span>{{ labels.grantedBy }}: {{ grant.granted_by_name || grant.granted_by_email || grant.granted_by }}</span>
                  <span>{{ labels.grantedAt }}: {{ formatDate(grant.granted_at) }}</span>
                  <span v-if="grant.revoked_by">{{ labels.revokedBy }}: {{ grant.revoked_by_name || grant.revoked_by_email || grant.revoked_by }}</span>
                  <span v-if="grant.revoked_at">{{ labels.revokedAt }}: {{ formatDate(grant.revoked_at) }}</span>
                </div>
                <div v-if="grant.grant_reason" class="mt-2 text-[10px] text-muted">{{ grant.grant_reason }}</div>
                <div v-if="grant.is_active" class="mt-2 flex justify-end">
                  <button class="text-[10px] font-semibold text-red-500 hover:underline" :disabled="loading" @click="revokeGrant(grant.permit_id)">
                    {{ labels.revoke }}
                  </button>
                </div>
              </article>
            </div>
          </section>
        </div>

        <section v-if="canManageReportConfig" class="mt-4 space-y-3 rounded-xl border border-border p-3">
          <div>
            <h3 class="text-xs font-semibold text-label">{{ labels.reportConfig }}</h3>
            <p class="mt-1 text-[10px] text-muted">{{ labels.reportConfigNote }}</p>
          </div>

          <div v-if="reportPageConfigs.length" class="grid gap-2 md:grid-cols-2">
            <article
              v-for="config in reportPageConfigs"
              :key="config.page_key"
              class="space-y-2 rounded-lg border border-border p-2.5"
            >
              <div class="min-w-0">
                <div class="truncate text-xs font-semibold text-label">{{ config.page_desc || config.page_key }}</div>
                <div class="break-all text-[10px] text-muted">{{ config.page_key }}</div>
              </div>
              <label class="flex items-center gap-2 text-[10px] text-label">
                <input v-model="config.is_enabled" type="checkbox" @change="normalizeReportPageConfig(config)" />
                {{ labels.reportEnabled }}
              </label>
              <label class="flex items-center gap-2 text-[10px] text-label">
                <input v-model="config.allow_sharing" type="checkbox" :disabled="!config.is_enabled" />
                {{ labels.allowSharing }}
              </label>
              <label class="flex items-center gap-2 text-[10px] text-label">
                <input v-model="config.allow_public" type="checkbox" :disabled="!config.is_enabled" />
                {{ labels.allowPublic }}
              </label>
              <div class="flex justify-end">
                <button
                  class="permission-action permission-primary"
                  :disabled="loading"
                  @click="saveReportPageConfig(config)"
                >
                  {{ labels.saveConfig }}
                </button>
              </div>
            </article>
          </div>
          <div v-else class="rounded-lg border border-dashed border-border px-3 py-5 text-center text-xs text-muted">
            {{ labels.noReportPages }}
          </div>
        </section>
      </div>

      <footer class="flex items-center justify-between border-t border-border px-4 py-2.5">
        <span class="text-[10px] text-muted">{{ loading ? labels.loading : labels.auditNote }}</span>
        <button class="permission-action" @click="close">{{ labels.close }}</button>
      </footer>
    </section>
  </div>
</template>

<script setup>
import {
  computed,
  ref,
  watch
} from 'vue'

import * as LucideIcons from '@lucide/vue'
import axios from '@/utils/axiosInstance'
import { language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  modelValue: {
    type: Boolean,
    default: false
  }
})

const emit = defineEmits(['update:modelValue'])
const { translate } = useTranslation()

const loading = ref(false)
const error = ref('')
const labels = ref({})
const userQuery = ref('')
const users = ref([])
const selectedUser = ref(null)
const selectedUserId = ref('')
const permissionCode = ref('')
const permissionDropdownOpen = ref(false)
const grantScope = ref('')
const globalConfirmed = ref(false)
const manageablePages = ref([])
const permissionQuery = ref('')
const historyQuery = ref('')
const catalog = ref([])
const adminGrants = ref([])
const history = ref([])
const reportPageConfigs = ref([])
const validFrom = ref(toLocalInput(new Date()))
const validUntil = ref('')
const grantReason = ref('')

const translationKeys = {
  title: 'security.permissionManager',
  scopeNote: 'security.scopeNote',
  grant: 'security.grant',
  findUser: 'security.findUser',
  userSearch: 'security.userSearch',
  search: 'security.search',
  selectedUser: 'security.selectedUser',
  permission: 'security.permission',
  selectPermission: 'security.selectPermission',
  permissionSearch: 'security.permissionSearch',
  historySearch: 'security.historySearch',
  noPermissionMatches: 'security.noPermissionMatches',
  noHistoryMatches: 'security.noHistoryMatches',
  scope: 'security.scope',
  grantScope: 'security.grantScope',
  globalScope: 'security.globalScope',
  pageScope: 'security.pageScope',
  selectPage: 'security.selectPage',
  confirmGlobal: 'security.confirmGlobal',
  globalConfirmRequired: 'security.globalConfirmRequired',
  globalConfirmPrompt: 'security.globalConfirmPrompt',
  startAt: 'security.startAt',
  endAt: 'security.endAt',
  reason: 'security.reason',
  history: 'security.history',
  selectUserFirst: 'security.selectUserFirst',
  noGrants: 'security.noGrants',
  active: 'security.active',
  inactive: 'security.inactive',
  grantedBy: 'security.grantedBy',
  grantedAt: 'security.grantedAt',
  revokedBy: 'security.revokedBy',
  revokedAt: 'security.revokedAt',
  revoke: 'security.revoke',
  loading: 'security.loading',
  auditNote: 'security.auditNote',
  close: 'security.close',
  errorData: 'security.error.data',
  errorSearch: 'security.error.search',
  errorHistory: 'security.error.history',
  errorGrant: 'security.error.grant',
  errorRevoke: 'security.error.revoke',
  errorAdmin: 'security.error.admin',
  reportConfig: 'security.reportConfig',
  reportConfigNote: 'security.reportConfigNote',
  reportEnabled: 'security.reportEnabled',
  allowSharing: 'security.allowSharing',
  allowPublic: 'security.allowPublic',
  saveConfig: 'security.saveConfig',
  noReportPages: 'security.noReportPages',
  errorReportConfig: 'security.error.reportConfig'
}

async function loadLabels() {
  const result = {}
  for (const [name, key] of Object.entries(translationKeys)) {
    result[name] = await translate(key, language.value)
  }
  labels.value = result
}

function errorMessage(errorObject, fallback) {
  const detail = errorObject?.response?.data?.detail
  if (typeof detail === 'string') return detail
  if (detail && typeof detail.message === 'string') return detail.message
  return errorObject?.message || fallback
}

function toLocalInput(value) {
  const date = new Date(value.getTime() - value.getTimezoneOffset() * 60000)
  return date.toISOString().slice(0, 16)
}

function toIso(value) {
  return value ? new Date(value).toISOString() : null
}

function formatDate(value) {
  if (!value) return '—'
  const date = new Date(value)
  return Number.isNaN(date.getTime()) ? String(value) : date.toLocaleString()
}

const manageableCatalog = computed(() => catalog.value)

const selectedPermission = computed(() =>
  catalog.value.find(item => item.permission_code === permissionCode.value) || null
)

function resolvePermissionIcon(iconName) {
  const normalized = String(iconName || 'circle-help')
    .trim()
    .replace(/(^|[-_\s]+)([a-z0-9])/g, (_, separator, character) => character.toUpperCase())
  return LucideIcons[normalized] || LucideIcons.CircleHelp
}

function selectPermission(permission) {
  permissionCode.value = permission.permission_code
  permissionDropdownOpen.value = false
  permissionQuery.value = ''
}

const selectedPermissionDescription = computed(() => {
  const permission = catalog.value.find(item => item.permission_code === permissionCode.value)
  return permission ? localizedPermissionDescription(permission) : ''
})

function localizedPermissionDescription(permission) {
  return language.value === 'fa'
    ? (permission.permission_desc_fa || permission.permission_desc || '')
    : (permission.permission_desc || permission.permission_desc_fa || '')
}

const canGrantGlobal = computed(() =>
  adminGrants.value.some(item =>
    item.page_key === null && item.global_confirmed === true
  )
)

const filteredManageableCatalog = computed(() => {
  const query = permissionQuery.value.trim().toLocaleLowerCase()
  if (!query) return manageableCatalog.value
  return manageableCatalog.value.filter(item =>
    [
      item.permission_code,
      item.localized_title,
      item.permission_title,
      item.permission_desc,
      item.permission_desc_fa,
      item.permission_icon
    ].filter(Boolean).join(' ').toLocaleLowerCase().includes(query)
  )
})

const filteredHistory = computed(() => {
  const query = historyQuery.value.trim().toLocaleLowerCase()
  if (!query) return history.value
  return history.value.filter(item =>
    [
      item.permission_code,
      item.permission_title,
      item.page_key,
      item.global_confirmed ? 'global' : 'page',
      item.granted_by_name,
      item.granted_by_email,
      item.granted_by,
      item.grant_reason,
      item.revoked_by_name,
      item.revoked_by_email
    ].filter(Boolean).join(' ').toLocaleLowerCase().includes(query)
  )
})

const canManageReportConfig = computed(() => canGrantGlobal.value)

async function loadManagerData() {
  loading.value = true
  error.value = ''

  try {
    const [grantResponse, catalogResponse, pagesResponse] = await Promise.all([
      axios.get('/permissions/me'),
      axios.get('/permissions/catalog'),
      axios.get('/permissions/pages')
    ])

    adminGrants.value = (grantResponse.data || []).filter(item =>
      item.permission_code === 'SECURITY.PERMISSION.GRANT' &&
      item.is_effective === true
    )
    manageablePages.value = pagesResponse.data || []
    const selectedPageIsManageable = manageablePages.value.some(
      page => page.page_key === grantScope.value
    )
    if (grantScope.value === '__GLOBAL__' && !canGrantGlobal.value) {
      grantScope.value = manageablePages.value[0]?.page_key || ''
    } else if (grantScope.value !== '__GLOBAL__' && !selectedPageIsManageable) {
      grantScope.value = manageablePages.value[0]?.page_key || (
        canGrantGlobal.value ? '__GLOBAL__' : ''
      )
    }
    catalog.value = await Promise.all(
      (catalogResponse.data || []).map(async permission => {
        const translated = await translate(
          permission.permission_code,
          language.value
        )
        return {
          ...permission,
          localized_title: translated === permission.permission_code
            ? permission.permission_title
            : translated
        }
      })
    )

    if (!adminGrants.value.length) {
      throw new Error(labels.value.errorAdmin)
    }

    reportPageConfigs.value = []
    if (canManageReportConfig.value) {
      await loadReportPageConfigs()
    }
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorData)
  } finally {
    loading.value = false
  }
}

async function loadReportPageConfigs() {
  try {
    const response = await axios.get('/reports/config/pages')
    reportPageConfigs.value = (response.data || []).map(item => ({ ...item }))
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorReportConfig)
  }
}

function normalizeReportPageConfig(config) {
  if (!config.is_enabled) {
    config.allow_public = false
  }
}

async function saveReportPageConfig(config) {
  if (!config?.page_key) return
  loading.value = true
  error.value = ''

  try {
    const response = await axios.put(
      '/reports/config/pages/' + encodeURIComponent(config.page_key),
      {
        is_enabled: config.is_enabled === true,
        allow_sharing: config.allow_sharing === true,
        allow_public: config.allow_public === true
      }
    )
    Object.assign(config, response.data)
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorReportConfig)
  } finally {
    loading.value = false
  }
}

async function searchUsers() {
  if (userQuery.value.trim().length < 2) return
  loading.value = true
  error.value = ''

  try {
    const response = await axios.get('/permissions/users/lookup', {
      params: { query: userQuery.value.trim() }
    })
    users.value = response.data || []
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorSearch)
  } finally {
    loading.value = false
  }
}

async function selectUser(user) {
  selectedUser.value = user
  selectedUserId.value = user.c_user_id
  await loadHistory()
}

async function loadHistory() {
  if (!selectedUserId.value) {
    history.value = []
    return
  }

  loading.value = true
  error.value = ''

  try {
    const response = await axios.get('/permissions/users/' + selectedUserId.value + '/grants')
    history.value = response.data || []
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorHistory)
  } finally {
    loading.value = false
  }
}

async function grantPermission() {
  if (!selectedUserId.value || !permissionCode.value || !grantScope.value) return
  loading.value = true
  error.value = ''

  try {
    if (grantScope.value === '__GLOBAL__') {
      if (!globalConfirmed.value) return
      const confirmed = window.confirm(labels.value.globalConfirmPrompt)
      if (!confirmed) return
    }

    await axios.post('/permissions/grants', {
      c_user_id: selectedUserId.value,
      permission_code: permissionCode.value,
      page_key: grantScope.value === '__GLOBAL__' ? null : grantScope.value,
      global_confirmed: grantScope.value === '__GLOBAL__' && globalConfirmed.value === true,
      valid_from: toIso(validFrom.value),
      valid_until: toIso(validUntil.value),
      grant_reason: grantReason.value || null
    })

    grantReason.value = ''
    validUntil.value = ''
    globalConfirmed.value = false
    await loadHistory()
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorGrant)
  } finally {
    loading.value = false
  }
}

async function revokeGrant(permitId) {
  loading.value = true
  error.value = ''

  try {
    await axios.delete('/permissions/grants/' + permitId)
    await loadHistory()
  } catch (err) {
    error.value = errorMessage(err, labels.value.errorRevoke)
  } finally {
    loading.value = false
  }
}

function close() {
  emit('update:modelValue', false)
}

watch(
  () => props.modelValue,
  async open => {
    if (open) {
      await loadLabels()
      await loadManagerData()
    }
  }
)

watch(grantScope, value => {
  if (value !== '__GLOBAL__') globalConfirmed.value = false
})

watch(language, loadLabels)
</script>

<style scoped>
.permission-action {
  border: 1px solid var(--pulsar-level-border);
  border-radius: 0.55rem;
  padding: 0.48rem 0.7rem;
  color: var(--pulsar-level-text);
  font-size: 0.68rem;
  font-weight: 600;
  background: var(--pulsar-level-surface);
}
.permission-action:hover {
  background: var(--pulsar-level-hover);
}
.permission-action:disabled {
  cursor: not-allowed;
  opacity: 0.45;
}
.permission-primary {
  border-color: var(--pulsar-level-accent);
  color: var(--pulsar-level-accent);
}
</style>
