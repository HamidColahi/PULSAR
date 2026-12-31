<!--
 File: frontend/src/pages/translation_dictionary_manager_page.vue
 Description: Authorized multilingual dictionary management workspace
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <main class="mx-auto w-full max-w-7xl space-y-4 p-4 sm:p-6" :dir="isRtl ? 'rtl' : 'ltr'">
    <header class="flex flex-wrap items-end justify-between gap-3">
      <div>
        <p class="text-[10px] font-bold uppercase tracking-[0.2em] text-primary">PULSAR · LCMS</p>
        <h1 class="mt-1 text-xl font-bold text-label">{{ labels.title }}</h1>
        <p class="mt-1 text-xs text-muted">{{ labels.subtitle }}</p>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <button type="button" class="inline-flex items-center gap-2 rounded-lg border border-primary/40 px-3 py-2 text-xs font-semibold text-primary hover:bg-primary/5 disabled:opacity-50" :disabled="syncingLabels" :title="labels.syncIndependentLabels" :aria-label="labels.syncIndependentLabels" @click="syncIndependentLabels">
          <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <path d="M4 7V4h3M20 17v3h-3M5.6 14.5A7 7 0 0 0 18.4 17M18.4 9.5A7 7 0 0 0 5.6 7"/>
            <path d="M8 10h8M8 13h5"/>
          </svg>
          <span>{{ syncingLabels ? labels.scanningLabels : labels.syncIndependentLabels }}</span>
        </button>
        <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:border-primary" @click="router.push('/dashboard')">← {{ labels.dashboard }}</button>
        <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:border-primary" :disabled="loading" @click="loadEntries">{{ labels.refresh }}</button>
      </div>
    </header>

    <div v-if="error" class="rounded-xl border border-rose-500/30 bg-rose-500/5 px-3 py-2 text-xs text-rose-600" role="alert">{{ error }}</div>
    <div v-if="notice" class="rounded-xl border border-emerald-500/30 bg-emerald-500/5 px-3 py-2 text-xs text-emerald-700" role="status">{{ notice }}</div>

    <section v-if="syncReport" class="space-y-3 rounded-xl border border-primary/20 bg-primary/5 p-4" aria-live="polite">
      <div class="flex items-center justify-between gap-3">
        <div class="flex min-w-0 items-center gap-3">
          <h2 class="text-sm font-semibold text-label">{{ labels.syncReport }}</h2>
          <span class="text-[10px] text-muted">{{ syncReport.scanned_files }} {{ labels.sourceFilesScanned }}</span>
        </div>
        <button type="button" class="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-muted hover:bg-panel hover:text-label focus:outline-none focus:ring-2 focus:ring-primary" title="Close scan report" aria-label="Close scan report" @click="syncReport = null">×</button>
      </div>
      <div class="grid grid-cols-2 gap-2 sm:grid-cols-4">
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-label">{{ syncReport.discovered_labels }}</div><div class="text-[10px] text-muted">{{ labels.discoveredLabels }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-emerald-600">{{ syncReport.inserted }}</div><div class="text-[10px] text-muted">{{ labels.insertedLabels }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-label">{{ syncReport.already_registered }}</div><div class="text-[10px] text-muted">{{ labels.alreadyRegistered }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-amber-600">{{ syncReport.conflicts.length }}</div><div class="text-[10px] text-muted">{{ labels.conflictingLabels }}</div></div>
      </div>
      <div v-if="syncReport.conflicts.length" class="space-y-2">
        <p class="text-xs font-semibold text-amber-700">{{ labels.conflictDetails }}</p>
        <div v-for="conflict in syncReport.conflicts" :key="conflict.item_code" class="rounded-lg border border-amber-500/20 bg-panel p-3 text-xs">
          <div class="font-semibold text-label">{{ conflict.item_code }}</div>
          <div v-for="value in conflict.english_values" :key="value" class="mt-1 text-muted">{{ value }}</div>
        </div>
      </div>
      <p class="text-[10px] text-muted">{{ labels.syncPolicy }}</p>
    </section>

    <section class="grid gap-3 rounded-2xl border border-border bg-panel p-4 md:grid-cols-[minmax(0,1fr)_180px_180px_auto]">
      <input v-model="search" type="search" class="rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label" :placeholder="labels.search" @keydown.enter="loadEntries" />
      <select v-model="languageFilter" class="rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label">
        <option value="">{{ labels.allLanguages }}</option>
        <option v-for="code in languages" :key="code" :value="code">{{ code }}</option>
      </select>
      <select v-model="contextFilter" class="rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label">
        <option value="">{{ labels.allContexts }}</option>
        <option v-for="value in contexts" :key="value" :value="value">{{ value }}</option>
      </select>
      <button class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white hover:opacity-90" @click="loadEntries">{{ labels.searchAction }}</button>
    </section>

    <section class="grid gap-4 xl:grid-cols-[minmax(0,1.3fr)_minmax(320px,.7fr)]">
      <div class="overflow-hidden rounded-2xl border border-border bg-panel">
        <div class="flex items-center justify-between border-b border-border px-4 py-3">
          <h2 class="text-sm font-semibold text-label">{{ labels.entries }}</h2>
          <span class="text-[10px] text-muted">{{ entries.length }} {{ labels.loaded }}</span>
        </div>
        <div v-if="loading" class="p-8 text-center text-xs text-muted">{{ labels.loading }}</div>
        <div v-else-if="!entries.length" class="p-8 text-center text-xs text-muted">{{ labels.empty }}</div>
        <div v-else class="max-h-[65vh] overflow-auto">
          <table class="w-full text-start text-xs">
            <thead class="sticky top-0 bg-panel text-muted"><tr><th class="p-3 text-start">{{ labels.key }}</th><th class="p-3 text-start">{{ labels.language }}</th><th class="p-3 text-start">{{ labels.context }}</th><th class="p-3 text-start">{{ labels.actions }}</th></tr></thead>
            <tbody>
              <tr v-for="entry in entries" :key="entry.id" class="border-t border-border hover:bg-primary/5">
                <td class="max-w-[260px] p-3"><div class="truncate font-semibold text-label" :title="entry.item_code">{{ entry.item_code }}</div><div class="mt-1 max-w-[300px] truncate text-muted">{{ entry.translated_text }}</div></td>
                <td class="p-3 text-label">{{ entry.language_code }}</td>
                <td class="p-3 text-muted">{{ entry.context_type || '—' }}</td>
                <td class="whitespace-nowrap p-3"><button class="text-primary hover:underline" @click="editEntry(entry)">{{ labels.edit }}</button><button class="ms-3 text-rose-600 hover:underline" @click="removeEntry(entry)">{{ labels.delete }}</button></td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <form class="space-y-3 rounded-2xl border border-border bg-panel p-4" @submit.prevent="saveEntry">
        <div class="flex items-center justify-between"><h2 class="text-sm font-semibold text-label">{{ editingId ? labels.editEntry : labels.newEntry }}</h2><button v-if="editingId" type="button" class="text-xs text-primary" @click="resetForm">{{ labels.newEntry }}</button></div>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.key }}</span><input v-model.trim="form.item_code" required maxlength="255" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.language }}</span><select v-model="form.language_code" required class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"><option value="">{{ labels.selectLanguage }}</option><option v-for="code in languages" :key="code" :value="code">{{ code }}</option></select></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.context }}</span><input v-model.trim="form.context_type" maxlength="50" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" placeholder="UI_LABEL / FIELD_GUIDANCE / MESSAGE" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.owner }}</span><input v-model.trim="form.owner_column_table" maxlength="50" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.form }}</span><input v-model.trim="form.form_name" maxlength="100" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.content }}</span><textarea v-model="form.translated_text" required maxlength="100000" rows="11" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <button type="submit" class="w-full rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white disabled:opacity-50" :disabled="saving">{{ saving ? labels.saving : labels.save }}</button>
      </form>
    </section>
    <p class="text-[10px] text-muted">{{ labels.note }}</p>
  </main>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import axios from '@/utils/axiosInstance'
import { language, languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const router = useRouter()
const { translate } = useTranslation()
const isRtl = computed(() => languageMeta.value?.is_rtl === true)
const entries = ref([])
const languages = ref([])
const search = ref('')
const languageFilter = ref('')
const contextFilter = ref('')
const loading = ref(false)
const saving = ref(false)
const syncingLabels = ref(false)
const syncReport = ref(null)
const error = ref('')
const notice = ref('')
const editingId = ref(null)
const contexts = computed(() => [...new Set(entries.value.map(item => item.context_type).filter(Boolean))].sort())
const form = reactive({ item_code: '', language_code: '', translated_text: '', context_type: '', owner_column_table: '', form_name: '' })
const defaults = {
  title: 'Language & Content Dictionary', subtitle: 'Manage localized content with explicit semantic context.',
  refresh: 'Refresh', dashboard: 'Back to dashboard', search: 'Search keys, text or form...', allLanguages: 'All languages', allContexts: 'All contexts',
  searchAction: 'Search', entries: 'Dictionary entries', loaded: 'loaded', loading: 'Loading...', empty: 'No dictionary entries found.',
  key: 'Content key', language: 'Language', context: 'Content type', actions: 'Actions', edit: 'Edit', delete: 'Delete',
  editEntry: 'Edit entry', newEntry: 'New entry', selectLanguage: 'Select language', owner: 'Owner table', form: 'Form / component',
  content: 'Localized content', save: 'Save entry', saving: 'Saving...', note: 'Runtime lookup remains a direct item_code + language_code lookup. AI translation is an authoring-time operation and never runs during page rendering.',
  saved: 'Dictionary entry saved.', deleted: 'Dictionary entry deleted.', confirmDelete: 'Delete this language-specific entry?',
  syncIndependentLabels: 'Scan source labels', scanningLabels: 'Scanning source...', syncReport: 'Independent label synchronization',
  sourceFilesScanned: 'source files scanned', discoveredLabels: 'Discovered labels', insertedLabels: 'New English entries',
  alreadyRegistered: 'Already registered', conflictingLabels: 'Conflicts', conflictDetails: 'Conflicting English source text needs review.',
  syncPolicy: 'Only missing English LABEL entries are inserted. Existing translations are never overwritten.',
  syncComplete: 'Independent source labels synchronized.'
}
const labels = reactive({ ...defaults })
async function loadLabels() {
  for (const key of Object.keys(defaults)) {
    const value = await translate('dictionary.' + key, language.value)
    if (value && value !== 'dictionary.' + key) labels[key] = value
  }
}
function errorMessage(err, fallback) {
  const detail = err?.response?.data?.detail
  if (typeof detail === 'string' && detail.trim()) return detail
  if (detail && typeof detail === 'object') return detail.message || JSON.stringify(detail)
  return err?.message || fallback
}

async function loadEntries() {
  loading.value = true
  error.value = ''
  try {
    const result = await axios.get('/utils/dictionary', {
      params: {
        search: search.value,
        language_code: languageFilter.value || undefined,
        context_type: contextFilter.value || undefined,
        limit: 250
      }
    })
    entries.value = Array.isArray(result.data) ? result.data : []
  } catch (err) {
    entries.value = []
    error.value = errorMessage(err, 'Dictionary entries could not be loaded.')
  }

  // Language options are auxiliary; their failure must not hide successfully loaded entries.
  try {
    const langResult = await axios.get('/utils/dictionary/languages')
    languages.value = Array.isArray(langResult.data) ? langResult.data : []
    if (!form.language_code && languages.value.length) {
      form.language_code = languages.value.includes(language.value) ? language.value : languages.value[0]
    }
  } catch (err) {
    if (!error.value) error.value = errorMessage(err, 'Dictionary language options could not be loaded.')
  } finally {
    loading.value = false
  }
}
async function syncIndependentLabels() {
  syncingLabels.value = true
  error.value = ''
  notice.value = ''
  try {
    const result = await axios.post('/utils/dictionary/sync-independent-labels')
    syncReport.value = result.data
    notice.value = labels.syncComplete || 'Independent source labels synchronized.'
    await loadEntries()
  } catch (err) {
    error.value = errorMessage(err, 'Source labels could not be synchronized.')
  } finally {
    syncingLabels.value = false
  }
}

function editEntry(entry) {
  editingId.value = entry.id
  Object.assign(form, { item_code: entry.item_code, language_code: entry.language_code, translated_text: entry.translated_text, context_type: entry.context_type || '', owner_column_table: entry.owner_column_table || '', form_name: entry.form_name || '' })
}
function resetForm() {
  editingId.value = null
  Object.assign(form, { item_code: '', language_code: languages.value[0] || '', translated_text: '', context_type: '', owner_column_table: '', form_name: '' })
}
async function saveEntry() {
  saving.value = true; error.value = ''; notice.value = ''
  try {
    await axios.put('/utils/dictionary', { ...form })
    notice.value = labels.saved
    resetForm()
    await loadEntries()
  } catch (err) { error.value = errorMessage(err, 'Dictionary entry could not be saved.') }
  finally { saving.value = false }
}
async function removeEntry(entry) {
  if (!window.confirm(labels.confirmDelete)) return
  error.value = ''; notice.value = ''
  try {
    await axios.delete('/utils/dictionary/' + entry.id)
    notice.value = labels.deleted
    if (editingId.value === entry.id) resetForm()
    await loadEntries()
  } catch (err) { error.value = errorMessage(err, 'Dictionary entry could not be deleted.') }
}
watch(language, loadLabels)
onMounted(async () => { await loadLabels(); await loadEntries() })
</script>
