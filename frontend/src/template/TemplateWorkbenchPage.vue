<!--
 File: frontend/src/template/TemplateWorkbenchPage.vue
 Description: Dedicated coded-page example with a real data-backed Template Workbench
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
 Last Modified: 2026-12-12 (Asia/Baku)
-->
<script setup>
import { computed, onMounted, onUnmounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import TopControls from '@/components/top_controls.vue'
import { darkMode, language, languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import axios from '@/utils/axiosInstance'
import { usePageNavigation } from '@/composables/usePageNavigation'

const route = useRoute()
const { registerPage, resetNavigation } = usePageNavigation()
const { translate } = useTranslation()
const translations = ref({})
const records = ref([])
const loading = ref(false)
const saving = ref(false)
const error = ref('')
const search = ref('')
const access = ref({ view: false, insert: false, update: false, delete: false })
const dialogOpen = ref(false)
const editingId = ref(null)
const form = reactive({
  template_code: '', template_name: '', template_type: 'DOCUMENT',
  description: '', template_body: '', parametersText: '{}', is_active: true
})
const isRtl = computed(() => languageMeta.value?.is_rtl === true)
const launchContext = computed(() => parseObject(route.query.context))
const selectedRecord = computed(() => parseObject(route.query.selected_record))
const launchParameters = computed(() => parseObject(route.query.parameters))
const effectiveTemplateId = computed(() => {
  const value = launchParameters.value.template_id ??
    selectedRecord.value.c_template_id ??
    selectedRecord.value.template_id
  const parsed = Number(value)
  return Number.isInteger(parsed) && parsed > 0 ? parsed : null
})
const effectiveTemplateType = computed(() => launchParameters.value.template_type || null)

const translationKeys = [
  'page_template_workbench', 'template.workbench.subtitle', 'template.workbench.search',
  'template.workbench.new', 'template.workbench.edit', 'template.workbench.delete',
  'template.workbench.code', 'template.workbench.name', 'template.workbench.type',
  'template.workbench.description', 'template.workbench.body', 'template.workbench.parameters',
  'template.workbench.save', 'template.workbench.cancel', 'template.workbench.empty',
  'template.workbench.active', 'template.workbench.inactive', 'template.workbench.launch_context',
  'template.workbench.search_action', 'template.workbench.loading',
  'template.workbench.confirm_deactivate', 'template.workbench.parameters_json_error',
  'template.workbench.load_error', 'template.workbench.save_error', 'template.workbench.deactivate_error'
]

function parseObject(value) {
  if (!value) return {}
  try {
    const parsed = JSON.parse(String(value))
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed) ? parsed : {}
  } catch {
    return {}
  }
}

async function loadTranslations() {
  const pairs = await Promise.all(
    translationKeys.map(async key => [key, await translate(key, language.value)])
  )
  translations.value = Object.fromEntries(pairs)
}

function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : fallback
}

async function loadAccess() {
  const response = await axios.get('/template/access')
  access.value = response.data || access.value
}

async function loadRecords() {
  loading.value = true
  error.value = ''
  try {
    const response = await axios.get('/template/records', {
      params: {
        search: search.value.trim(),
        template_id: effectiveTemplateId.value || undefined,
        template_type: effectiveTemplateType.value || undefined
      }
    })
    records.value = Array.isArray(response.data) ? response.data : []
  } catch (err) {
    error.value = err?.response?.data?.detail || t('template.workbench.load_error', 'Unable to load template records.')
    records.value = []
  } finally {
    loading.value = false
  }
}

function resetForm() {
  editingId.value = null
  Object.assign(form, {
    template_code: '', template_name: '', template_type: 'DOCUMENT',
    description: '', template_body: '', parametersText: '{}', is_active: true
  })
}

function openCreate() {
  resetForm()
  dialogOpen.value = true
}

function openEdit(record) {
  editingId.value = record.template_id
  Object.assign(form, {
    template_code: record.template_code,
    template_name: record.template_name,
    template_type: record.template_type,
    description: record.description || '',
    template_body: record.template_body || '',
    parametersText: JSON.stringify(record.parameters || {}, null, 2),
    is_active: Boolean(record.is_active)
  })
  dialogOpen.value = true
}

async function saveRecord() {
  saving.value = true
  error.value = ''
  try {
    const parameters = JSON.parse(form.parametersText || '{}')
    if (!parameters || typeof parameters !== 'object' || Array.isArray(parameters)) {
      throw new Error(t('template.workbench.parameters_json_error', 'Parameters must be a JSON object.'))
    }
    const payload = {
      template_name: form.template_name.trim(),
      template_type: form.template_type.trim(),
      description: form.description || null,
      template_body: form.template_body || null,
      parameters,
      is_active: form.is_active
    }
    if (editingId.value) {
      await axios.put('/template/records/' + editingId.value, payload)
    } else {
      await axios.post('/template/records', {
        ...payload,
        template_code: form.template_code.trim().toUpperCase()
      })
    }
    dialogOpen.value = false
    await loadRecords()
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || t('template.workbench.save_error', 'Unable to save template.')
  } finally {
    saving.value = false
  }
}

async function deactivateRecord(record) {
  if (!window.confirm(t('template.workbench.confirm_deactivate', 'Deactivate this template?') + ' ' + record.template_name)) return
  error.value = ''
  try {
    await axios.delete('/template/records/' + record.template_id)
    await loadRecords()
  } catch (err) {
    error.value = err?.response?.data?.detail || t('template.workbench.deactivate_error', 'Unable to deactivate template.')
  }
}

watch(language, loadTranslations)
watch(launchParameters, value => {
  if (typeof value.search === 'string') search.value = value.search
}, { immediate: true, deep: true })
watch([effectiveTemplateId, effectiveTemplateType], loadRecords)
onMounted(async () => {
  registerPage('page_template_workbench', window.history.state?.position)
  await loadTranslations()
  try {
    await loadAccess()
    await loadRecords()
  } catch (err) {
    error.value = err?.response?.data?.detail || t('template.workbench.load_error', 'Template Workbench access denied.')
  }
})
onUnmounted(() => resetNavigation())
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen" :dir="isRtl ? 'rtl' : 'ltr'">
    <TopControls pageTitleKey="page_template_workbench" />
    <main class="mx-auto w-full max-w-[1500px] px-3 pb-8 pt-20 sm:px-5">
      <section class="pulsar-surface mb-4 p-4 sm:p-5">
        <div class="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h1 class="text-xl font-bold text-label">{{ t('page_template_workbench', 'Template Workbench') }}</h1>
            <p class="mt-1 text-sm text-muted">{{ t('template.workbench.subtitle', 'A dedicated coded page with its own API and data layer.') }}</p>
          </div>
          <button v-if="access.insert" type="button" class="rounded-lg bg-primary px-4 py-2 text-sm font-semibold text-white" @click="openCreate">
            {{ t('template.workbench.new', 'New template') }}
          </button>
        </div>
        <div v-if="Object.keys(launchContext).length || Object.keys(selectedRecord).length || Object.keys(launchParameters).length" class="mt-4 rounded-xl border border-primary/20 bg-primary/5 p-3">
          <div class="text-xs font-semibold text-primary">{{ t('template.workbench.launch_context', 'Launch context') }}</div>
          <div class="mt-1 break-words text-xs text-muted">{{ JSON.stringify({ parameters: launchParameters, selected_record: selectedRecord, context: launchContext }) }}</div>
        </div>
      </section>

      <section class="pulsar-surface p-4 sm:p-5">
        <div class="mb-4 flex flex-wrap items-center gap-3">
          <input v-model="search" type="search" class="min-w-[220px] flex-1 rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label outline-none focus:border-primary" :placeholder="t('template.workbench.search', 'Search templates...')" @keyup.enter="loadRecords" />
          <button type="button" class="rounded-lg border border-border px-3 py-2 text-sm text-label hover:bg-hover" @click="loadRecords">{{ t('template.workbench.search_action', 'Search') }}</button>
        </div>
        <div v-if="error" class="mb-3 rounded-lg border border-rose-300/50 bg-rose-500/5 px-3 py-2 text-sm text-rose-600" role="alert">{{ error }}</div>
        <div v-if="loading" class="py-10 text-center text-sm text-muted">{{ t('template.workbench.loading', 'Loading...') }}</div>
        <div v-else-if="!records.length" class="py-10 text-center text-sm text-muted">{{ t('template.workbench.empty', 'No templates found.') }}</div>
        <div v-else class="grid grid-cols-1 gap-3 lg:grid-cols-2">
          <article v-for="record in records" :key="record.template_id" class="rounded-xl border border-border bg-panel p-4 shadow-sm">
            <div class="flex items-start justify-between gap-3">
              <div class="min-w-0">
                <div class="truncate text-sm font-bold text-label">{{ record.template_name }}</div>
                <div class="mt-1 text-[11px] text-muted">{{ record.template_code }} · {{ record.template_type }}</div>
              </div>
              <span class="rounded-full px-2 py-1 text-[10px]" :class="record.is_active ? 'bg-emerald-500/10 text-emerald-600' : 'bg-slate-500/10 text-muted'">{{ record.is_active ? t('template.workbench.active', 'Active') : t('template.workbench.inactive', 'Inactive') }}</span>
            </div>
            <p class="mt-3 line-clamp-2 text-xs leading-5 text-muted">{{ record.description || '—' }}</p>
            <div class="mt-3 flex flex-wrap gap-2">
              <button v-if="access.update" type="button" class="rounded-lg border border-border px-3 py-1.5 text-xs font-semibold text-label hover:border-primary hover:text-primary" @click="openEdit(record)">{{ t('template.workbench.edit', 'Edit') }}</button>
              <button v-if="access.delete" type="button" class="rounded-lg border border-rose-300/50 px-3 py-1.5 text-xs font-semibold text-rose-600 hover:bg-rose-500/5" @click="deactivateRecord(record)">{{ t('template.workbench.delete', 'Deactivate') }}</button>
            </div>
          </article>
        </div>
      </section>
    </main>

    <Teleport to="body">
      <div v-if="dialogOpen" class="fixed inset-0 z-[120] flex items-center justify-center bg-slate-950/55 p-3 backdrop-blur-sm">
        <form class="max-h-[92vh] w-full max-w-2xl overflow-y-auto rounded-2xl border border-border bg-panel p-5 shadow-2xl" @submit.prevent="saveRecord">
          <h2 class="mb-4 text-base font-bold text-label">{{ editingId ? t('template.workbench.edit', 'Edit') : t('template.workbench.new', 'New template') }}</h2>
          <div class="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <label class="space-y-1 text-xs font-semibold text-label"><span>{{ t('template.workbench.code', 'Code') }}</span><input v-model="form.template_code" :disabled="Boolean(editingId)" required maxlength="80" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm disabled:opacity-60" /></label>
            <label class="space-y-1 text-xs font-semibold text-label"><span>{{ t('template.workbench.name', 'Name') }}</span><input v-model="form.template_name" required maxlength="200" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm" /></label>
            <label class="space-y-1 text-xs font-semibold text-label"><span>{{ t('template.workbench.type', 'Type') }}</span><input v-model="form.template_type" required maxlength="80" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm" /></label>
            <label class="flex items-center gap-2 pt-5 text-xs font-semibold text-label"><input v-model="form.is_active" type="checkbox" /> {{ t('template.workbench.active', 'Active') }}</label>
          </div>
          <label class="mt-3 block space-y-1 text-xs font-semibold text-label"><span>{{ t('template.workbench.description', 'Description') }}</span><textarea v-model="form.description" rows="2" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm" /></label>
          <label class="mt-3 block space-y-1 text-xs font-semibold text-label"><span>{{ t('template.workbench.body', 'Template body') }}</span><textarea v-model="form.template_body" rows="4" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm" /></label>
          <label class="mt-3 block space-y-1 text-xs font-semibold text-label"><span>{{ t('template.workbench.parameters', 'Parameters (JSON)') }}</span><textarea v-model="form.parametersText" rows="5" spellcheck="false" class="w-full rounded-lg border border-border bg-panel px-3 py-2 font-mono text-xs" /></label>
          <div class="mt-5 flex justify-end gap-2">
            <button type="button" class="rounded-lg border border-border px-4 py-2 text-sm text-label" @click="dialogOpen = false">{{ t('template.workbench.cancel', 'Cancel') }}</button>
            <button type="submit" :disabled="saving" class="rounded-lg bg-primary px-4 py-2 text-sm font-semibold text-white disabled:opacity-50">{{ t('template.workbench.save', 'Save') }}</button>
          </div>
        </form>
      </div>
    </Teleport>
  </div>
</template>
