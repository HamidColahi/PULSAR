<!--
File: frontend/src/pages/profile_identity_search_page.vue
Description: Commercial-system profile and user search with filters and CSV reporting.
Modified: 2026-12-12 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'

const { translate } = useTranslation()
const translations = ref({})
const fields = ref([])
const searchText = ref('')
const selectedField = ref('profile_title')
const selectedOperator = ref('contains')
const filterValue = ref('')
const filters = ref([])
const results = ref([])
const pagination = ref({ page: 1, page_size: 25, total: 0, pages: 0 })
const sortBy = ref('profile_title')
const sortDirection = ref('asc')
const loading = ref(false)
const exporting = ref(false)
const errorMessage = ref('')
const successMessage = ref('')

const translationKeys = [
  'profile.search.title', 'profile.search.subtitle', 'profile.search.query',
  'profile.search.field', 'profile.search.operator', 'profile.search.value',
  'profile.search.add_filter', 'profile.search.run', 'profile.search.clear',
  'profile.search.export', 'profile.search.filters', 'profile.search.results',
  'profile.search.no_results', 'profile.search.loading', 'profile.search.exporting',
  'profile.search.profile', 'profile.search.account', 'profile.search.email',
  'profile.search.type', 'profile.search.documents', 'profile.search.verified',
  'profile.search.page', 'profile.search.of', 'profile.search.previous',
  'profile.search.next', 'profile.search.contains', 'profile.search.equals',
  'profile.search.gte', 'profile.search.lte', 'profile.search.active',
  'profile.search.inactive', 'profile.search.remove', 'profile.search.load_error',
  'profile.search.search_error', 'profile.search.export_error'
]

async function loadTranslations() {
  const entries = await Promise.all(
    translationKeys.map(async key => [key, await translate(key, language.value)])
  )
  translations.value = Object.fromEntries(entries)
}

function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : fallback
}

const selectedFieldInfo = computed(() => fields.value.find(item => item.key === selectedField.value))
const availableOperators = computed(() => {
  if (selectedField.value === 'user_active') return ['is_true', 'is_false']
  return ['contains', 'eq']
})

function addFilter() {
  if (!selectedField.value) return
  const operator = availableOperators.value.includes(selectedOperator.value)
    ? selectedOperator.value
    : availableOperators.value[0]
  if (!['is_true', 'is_false'].includes(operator) && !String(filterValue.value).trim()) return
  filters.value.push({
    field: selectedField.value,
    operator,
    value: ['is_true', 'is_false'].includes(operator) ? null : filterValue.value
  })
  filterValue.value = ''
}

function removeFilter(index) {
  filters.value.splice(index, 1)
}

function buildPayload(page = 1) {
  return {
    search_text: searchText.value.trim() || null,
    filters: filters.value,
    page,
    page_size: pagination.value.page_size,
    sort_by: sortBy.value,
    sort_direction: sortDirection.value
  }
}

async function runSearch(page = 1) {
  loading.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const response = await axios.post('/profile/system/search', buildPayload(page))
    results.value = response.data.items || []
    pagination.value = response.data.pagination || pagination.value
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.search.search_error', 'Unable to search profile records. Check your commercial-system permissions.')
    results.value = []
  } finally {
    loading.value = false
  }
}

async function exportReport() {
  exporting.value = true
  errorMessage.value = ''
  try {
    const payload = {
      ...buildPayload(1),
      columns: [
        'profile_title', 'profile_type', 'profile_sector',
        'user_full_name', 'user_email', 'national_id',
        'legal_national_id', 'economic_code', 'registration_number',
        'document_status', 'document_type_code', 'document_count',
        'verified_document_count', 'contact', 'description'
      ]
    }
    const response = await axios.post('/profile/system/search/report', payload, { responseType: 'blob' })
    const url = window.URL.createObjectURL(new Blob([response.data], { type: 'text/csv;charset=utf-8' }))
    const link = document.createElement('a')
    link.href = url
    link.download = 'profile_identity_report.csv'
    document.body.appendChild(link)
    link.click()
    link.remove()
    window.URL.revokeObjectURL(url)
    successMessage.value = t('profile.search.export', 'Report exported successfully.')
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.search.export_error', 'Unable to export the report.')
  } finally {
    exporting.value = false
  }
}

function changePage(nextPage) {
  if (nextPage < 1 || nextPage > pagination.value.pages) return
  runSearch(nextPage)
}

function fieldLabel(key) {
  const field = fields.value.find(item => item.key === key)
  return field?.label || key
}

onMounted(async () => {
  await loadTranslations()
  try {
    const response = await axios.get('/profile/system/search/fields')
    fields.value = response.data.fields || []
    if (fields.value.length) selectedField.value = fields.value[0].key
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.search.load_error', 'Unable to load searchable fields. Check your commercial-system permissions.')
  }
})

watch(language, loadTranslations)
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen">
    <TopControls pageTitleKey="profile_identity_search_page" />
    <main class="mx-auto w-full max-w-[1500px] px-3 pb-10 pt-20 sm:px-5">
      <header class="mb-5">
        <h1 class="text-xl font-bold text-label">{{ t('profile.search.title', 'Profile & User Search') }}</h1>
        <p class="mt-1 text-sm text-muted">{{ t('profile.search.subtitle', 'Search profiles, accounts, identity data, contacts, and registered credentials.') }}</p>
      </header>

      <div v-if="errorMessage" class="mb-4 rounded-xl border border-rose-500/30 bg-rose-500/10 p-3 text-sm text-rose-600" role="alert">
        {{ errorMessage }}
      </div>
      <div v-if="successMessage" class="mb-4 rounded-xl border border-emerald-500/30 bg-emerald-500/10 p-3 text-sm text-emerald-600" role="status">
        {{ successMessage }}
      </div>

      <section class="pulsar-surface mb-4 p-4 sm:p-5">
        <label class="block text-xs font-semibold text-label">
          {{ t('profile.search.query', 'Search all properties') }}
          <input
            v-model="searchText"
            class="pulsar-field mt-1"
            type="search"
            maxlength="300"
            placeholder="Name, email, national ID, registration number, document title, phone..."
            @keyup.enter="runSearch(1)"
          />
        </label>

        <div class="mt-4 grid grid-cols-1 gap-3 md:grid-cols-[minmax(0,1.2fr)_minmax(150px,0.7fr)_minmax(150px,1fr)_auto]">
          <label class="text-xs font-semibold text-label">
            {{ t('profile.search.field', 'Property') }}
            <select v-model="selectedField" class="pulsar-field mt-1" @change="selectedOperator = availableOperators[0]">
              <option v-for="field in fields" :key="field.key" :value="field.key">{{ field.label }}</option>
            </select>
          </label>
          <label class="text-xs font-semibold text-label">
            {{ t('profile.search.operator', 'Condition') }}
            <select v-model="selectedOperator" class="pulsar-field mt-1">
              <option v-for="operator in availableOperators" :key="operator" :value="operator">
                {{ operator === 'contains' ? t('profile.search.contains', 'Contains') : operator === 'eq' ? t('profile.search.equals', 'Equals') : operator === 'is_true' ? t('profile.search.active', 'Is active') : t('profile.search.inactive', 'Is inactive') }}
              </option>
            </select>
          </label>
          <label v-if="!['is_true', 'is_false'].includes(selectedOperator)" class="text-xs font-semibold text-label">
            {{ t('profile.search.value', 'Value') }}
            <input v-model="filterValue" class="pulsar-field mt-1" @keyup.enter="addFilter" />
          </label>
          <div class="flex items-end">
            <button type="button" class="w-full rounded-xl border border-border px-4 py-2 text-sm font-semibold text-label" @click="addFilter">
              {{ t('profile.search.add_filter', 'Add filter') }}
            </button>
          </div>
        </div>

        <div v-if="filters.length" class="mt-4">
          <div class="mb-2 text-xs font-semibold text-label">{{ t('profile.search.filters', 'Active filters') }}</div>
          <div class="flex flex-wrap gap-2">
            <span v-for="(filter, index) in filters" :key="index" class="inline-flex items-center gap-2 rounded-full border border-border px-3 py-1.5 text-xs text-label">
              {{ fieldLabel(filter.field) }} · {{ filter.operator }}<template v-if="filter.value !== null"> · {{ filter.value }}</template>
              <button type="button" class="font-bold text-rose-600" :aria-label="t('profile.search.remove', 'Remove')" @click="removeFilter(index)">×</button>
            </span>
          </div>
        </div>

        <div class="mt-4 flex flex-wrap items-center justify-between gap-3">
          <div class="flex flex-wrap gap-2">
            <label class="text-xs text-muted">
              {{ t('profile.search.results', 'Sort by') }}
              <select v-model="sortBy" class="pulsar-field mt-1 min-w-[150px]">
                <option value="profile_title">Profile</option>
                <option value="profile_type">Profile type</option>
                <option value="user_full_name">User name</option>
                <option value="user_email">Email</option>
                <option value="created_at">Registration date</option>
              </select>
            </label>
            <label class="text-xs text-muted">
              {{ t('profile.search.operator', 'Order') }}
              <select v-model="sortDirection" class="pulsar-field mt-1">
                <option value="asc">Ascending</option>
                <option value="desc">Descending</option>
              </select>
            </label>
          </div>
          <div class="flex flex-wrap gap-2">
            <button type="button" class="rounded-xl border border-border px-4 py-2 text-sm font-semibold text-label" :disabled="loading || exporting" @click="filters = []; searchText = ''; runSearch(1)">
              {{ t('profile.search.clear', 'Clear') }}
            </button>
            <button type="button" class="rounded-xl bg-button px-4 py-2 text-sm font-semibold text-button disabled:opacity-50" :disabled="loading" @click="runSearch(1)">
              {{ loading ? t('profile.search.loading', 'Searching...') : t('profile.search.run', 'Search') }}
            </button>
            <button type="button" class="rounded-xl border border-border px-4 py-2 text-sm font-semibold text-label disabled:opacity-50" :disabled="exporting || loading" @click="exportReport">
              {{ exporting ? t('profile.search.exporting', 'Exporting...') : t('profile.search.export', 'Export CSV') }}
            </button>
          </div>
        </div>
      </section>

      <section class="pulsar-surface p-4 sm:p-5">
        <div class="mb-3 flex flex-wrap items-center justify-between gap-2">
          <h2 class="text-base font-bold text-label">{{ t('profile.search.results', 'Search results') }}</h2>
          <span class="text-xs text-muted">{{ pagination.total.toLocaleString() }} records</span>
        </div>
        <div v-if="loading" class="py-8 text-center text-sm text-muted">{{ t('profile.search.loading', 'Searching...') }}</div>
        <div v-else-if="results.length" class="overflow-x-auto">
          <table class="w-full min-w-[1000px] text-start text-sm">
            <thead class="text-xs text-muted">
              <tr class="border-b border-border">
                <th class="px-2 py-2 text-start">{{ t('profile.search.profile', 'Profile') }}</th>
                <th class="px-2 py-2 text-start">{{ t('profile.search.type', 'Type') }}</th>
                <th class="px-2 py-2 text-start">{{ t('profile.search.account', 'Account') }}</th>
                <th class="px-2 py-2 text-start">{{ t('profile.search.email', 'Email') }}</th>
                <th class="px-2 py-2 text-start">National ID</th>
                <th class="px-2 py-2 text-end">{{ t('profile.search.documents', 'Documents') }}</th>
                <th class="px-2 py-2 text-end">{{ t('profile.search.verified', 'Verified') }}</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="item in results" :key="item.user_id" class="border-b border-border/70">
                <td class="px-2 py-3 font-medium text-label">{{ item.profile_title }}</td>
                <td class="px-2 py-3 text-label">{{ item.profile_type }}</td>
                <td class="px-2 py-3 text-label">{{ item.user_full_name || [item.first_name, item.last_name].filter(Boolean).join(' ') }}</td>
                <td class="px-2 py-3 text-label">{{ item.user_email }}</td>
                <td class="px-2 py-3 text-label">{{ item.national_id || item.legal_national_id || '—' }}</td>
                <td class="px-2 py-3 text-end text-label">{{ item.document_count }}</td>
                <td class="px-2 py-3 text-end text-label">{{ item.verified_document_count }}</td>
              </tr>
            </tbody>
          </table>
        </div>
        <p v-else class="py-8 text-center text-sm text-muted">{{ t('profile.search.no_results', 'No matching records found.') }}</p>

        <div class="mt-4 flex flex-wrap items-center justify-between gap-3 border-t border-border pt-3">
          <span class="text-xs text-muted">{{ t('profile.search.page', 'Page') }} {{ pagination.page }} {{ t('profile.search.of', 'of') }} {{ pagination.pages || 1 }}</span>
          <div class="flex gap-2">
            <button type="button" class="rounded-lg border border-border px-3 py-1.5 text-xs text-label disabled:opacity-40" :disabled="pagination.page <= 1 || loading" @click="changePage(pagination.page - 1)">
              {{ t('profile.search.previous', 'Previous') }}
            </button>
            <button type="button" class="rounded-lg border border-border px-3 py-1.5 text-xs text-label disabled:opacity-40" :disabled="pagination.page >= pagination.pages || loading" @click="changePage(pagination.page + 1)">
              {{ t('profile.search.next', 'Next') }}
            </button>
          </div>
        </div>
      </section>
    </main>
  </div>
</template>
