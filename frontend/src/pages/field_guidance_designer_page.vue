<!-- File: frontend/src/pages/field_guidance_designer_page.vue
     Author: MHKolahi@gmail.com
     In collaboration with GPT4 Chat Assistant: Bahram -->
<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { marked } from 'marked'
import DOMPurify from 'dompurify'
import axios from '@/utils/axiosInstance'
import { language, languageMeta, languages } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const router = useRouter()
const { translate } = useTranslation()
const pages = ref([])
const pageSearch = ref('')
const selectedPageKey = ref('')
const components = ref([])
const fields = ref([])
const componentName = ref('')
const fieldMode = ref('insert')
const languageCode = ref(language.value || 'en')
const fieldName = ref('')
const guidanceScope = ref('field')
const componentGuidance = ref('')
const componentGuidanceKey = ref('')
const markdown = ref('')
const labels = ref({})
const loading = ref(false)
const saving = ref(false)
const deleting = ref(false)
const errorMessage = ref('')
const successMessage = ref('')
const previewVisible = ref(true)
let fieldRequest = 0
let componentRequest = 0
let labelRequest = 0

const fallback = {
  title: 'Field Guidance Designer',
  subtitle: 'Create localized, metadata-bound guidance for dynamic Forms, Grids, and fields.',
  back: 'Back to Dashboard',
  page: 'Dashboard page',
  searchPages: 'Search pages by title or key...',
  choosePage: 'Select a dashboard page',
  noPages: 'No pages with registered components were found.',
  component: 'Grid / Form Component',
  discardConfirm: 'You have unsaved changes. Discard them?',
  mode: 'Field mode',
  language: 'Language',
  field: 'Field',
  chooseComponent: 'Select a registered component',
  chooseField: 'Select a configured field',
  key: 'Guidance key',
  editor: 'Markdown editor',
  preview: 'Preview',
  previewEmpty: 'Nothing to preview yet.',
  placeholder: 'Write guidance in Markdown...',
  save: 'Save guidance',
  delete: 'Delete guidance',
  saved: 'Guidance saved successfully.',
  deleted: 'Guidance deleted successfully.',
  deleteConfirm: 'Delete this guidance for the selected target and language?',
  denied: 'You do not have permission to manage field guidance.',
  noComponents: 'No registered components with configured fields were found.',
  noFields: 'No fields are configured for this component and mode.',
  selectHint: 'Select a field to create or edit its guidance.',
  loading: 'Loading metadata...',
  unsaved: 'Unsaved changes',
  savedState: 'Saved',
  notSaved: 'No guidance is saved for this language.',
  insert: 'Insert',
  update: 'Update',
  view: 'View',
  deleteMode: 'Delete',
  list: 'List',
  target: 'Guidance target',
  fieldTarget: 'Field',
  componentTarget: 'Form / Grid'
}
const t = key => labels.value[key] && labels.value[key] !== 'field_guidance.designer.' + key
  ? labels.value[key]
  : (fallback[key] || key)

const activeLanguages = computed(() => (languages.value || []).filter(x => x.is_active === true))
const isRtl = computed(() => languageMeta.value?.is_rtl === true)
const contentIsRtl = computed(() => activeLanguages.value.find(x => x.language_code === languageCode.value)?.is_rtl === true)
const componentMeta = computed(() => components.value.find(x => x.component_name === componentName.value))
const filteredPages = computed(() => {
  const query = pageSearch.value.trim().toLocaleLowerCase()
  return query ? pages.value.filter(x => (x.page_title + ' ' + x.page_key).toLocaleLowerCase().includes(query)) : pages.value
})
const modes = computed(() => componentMeta.value?.field_modes || [])
const selectedField = computed(() => fields.value.find(x => x.field_name === fieldName.value))
const currentGuidance = computed(() => guidanceScope.value === 'component'
  ? componentGuidance.value
  : (selectedField.value?.guidance || ''))
const hasSavedGuidance = computed(() => Boolean(currentGuidance.value?.trim()))
const dirty = computed(() => markdown.value !== currentGuidance.value)
const previewHtml = computed(() => {
  if (!markdown.value.trim()) return ''
  const html = marked.parse(markdown.value, { async: false, gfm: true, breaks: true })
  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'iframe', 'object', 'embed'],
    FORBID_ATTR: ['style']
  })
})

async function loadLabels() {
  const request = ++labelRequest
  const lang = language.value
  const entries = await Promise.all(Object.keys(fallback).map(async key => {
    const code = 'field_guidance.designer.' + key
    try { return [key, await translate(code, lang)] } catch { return [key, code] }
  }))
  if (request === labelRequest && lang === language.value) labels.value = Object.fromEntries(entries)
}

async function loadComponents() {
  if (!selectedPageKey.value) { components.value = []; return }
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await axios.get(
      '/field-guidance/catalog/pages/' + encodeURIComponent(selectedPageKey.value) + '/components',
      { params: { language_code: languageCode.value } }
    )
    components.value = Array.isArray(response.data) ? response.data : []
    if (!components.value.some(x => x.component_name === componentName.value)) {
      componentName.value = components.value[0]?.component_name || ''
    }
    const available = componentMeta.value?.field_modes || []
    if (!available.includes(fieldMode.value)) {
      fieldMode.value = available.includes('list') ? 'list' : (available[0] || '')
    }
  } catch (error) {
    components.value = []
    errorMessage.value = error?.response?.status === 403
      ? t('denied')
      : (error?.response?.data?.detail || error?.message || 'Unable to load page components.')
  } finally {
    loading.value = false
  }
}

async function loadPages() {
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await axios.get('/field-guidance/catalog/pages', {
      params: { language_code: languageCode.value }
    })
    pages.value = Array.isArray(response.data) ? response.data : []
    if (!pages.value.some(x => x.page_key === selectedPageKey.value)) {
      selectedPageKey.value = ''
      components.value = []
      componentName.value = ''
      fieldName.value = ''
      fields.value = []
      markdown.value = ''
    }
  } catch (error) {
    pages.value = []
    errorMessage.value = error?.response?.status === 403
      ? t('denied')
      : (error?.response?.data?.detail || error?.message || 'Unable to load page catalog.')
  } finally {
    loading.value = false
  }
}

async function selectPage(page) {
  if (!page || page.page_key === selectedPageKey.value) return
  if (dirty.value && !window.confirm(t('discardConfirm'))) return
  selectedPageKey.value = page.page_key
  componentName.value = ''
  fieldMode.value = ''
  fieldName.value = ''
  markdown.value = ''
  fields.value = []
  await loadComponents()
}

async function loadComponentGuidance() {
  fieldRequest += 1
  const request = ++componentRequest
  if (!selectedPageKey.value || !componentName.value || !fieldMode.value || !languageCode.value) {
    componentGuidance.value = ''
    componentGuidanceKey.value = ''
    markdown.value = ''
    loading.value = false
    return
  }
  loading.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const response = await axios.get('/field-guidance/component', {
      params: {
        page_key: selectedPageKey.value,
        component_name: componentName.value,
        field_mode: fieldMode.value,
        language_code: languageCode.value
      }
    })
    if (request !== componentRequest) return
    componentGuidance.value = response.data?.guidance || ''
    componentGuidanceKey.value = response.data?.guidance_key || ''
    markdown.value = componentGuidance.value
  } catch (error) {
    if (request !== componentRequest) return
    componentGuidance.value = ''
    componentGuidanceKey.value = ''
    markdown.value = ''
    errorMessage.value = error?.response?.status === 403
      ? t('denied')
      : (error?.response?.data?.detail || error?.message || 'Unable to load component guidance.')
  } finally {
    if (request === componentRequest) loading.value = false
  }
}

async function loadFields() {
  componentRequest += 1
  if (!componentName.value || !fieldMode.value || !languageCode.value) {
    fields.value = []
    fieldName.value = ''
    markdown.value = ''
    return
  }
  const request = ++fieldRequest
  loading.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const response = await axios.get('/field-guidance/fields', {
      params: {
        page_key: selectedPageKey.value,
        component_name: componentName.value,
        field_mode: fieldMode.value,
        language_code: languageCode.value
      }
    })
    if (request !== fieldRequest) return
    fields.value = Array.isArray(response.data) ? response.data : []
    if (!fields.value.some(x => x.field_name === fieldName.value)) {
      fieldName.value = fields.value[0]?.field_name || ''
    }
    markdown.value = selectedField.value?.guidance || ''
  } catch (error) {
    if (request !== fieldRequest) return
    fields.value = []
    fieldName.value = ''
    markdown.value = ''
    errorMessage.value = error?.response?.status === 403
      ? t('denied')
      : (error?.response?.data?.detail || error?.message || 'Unable to load configured fields.')
  } finally {
    if (request === fieldRequest) loading.value = false
  }
}

watch([componentName, fieldMode, languageCode, selectedPageKey], () => {
  if (guidanceScope.value === 'component') loadComponentGuidance()
  else loadFields()
})
watch(guidanceScope, () => {
  if (guidanceScope.value === 'component') loadComponentGuidance()
  else loadFields()
})
watch(languageCode, async () => {
  await loadPages()
  if (selectedPageKey.value) await loadComponents()
})
watch(fieldName, () => {
  if (guidanceScope.value === 'field') markdown.value = selectedField.value?.guidance || ''
})
watch(language, async code => {
  languageCode.value = code
  await loadLabels()
})

async function saveGuidance() {
  if (!markdown.value.trim()) return
  if (guidanceScope.value === 'field' && !fieldName.value) return
  if (guidanceScope.value === 'component' && (!selectedPageKey.value || !componentName.value || !fieldMode.value)) return
  saving.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    if (guidanceScope.value === 'component') {
      await axios.put('/field-guidance/component', {
        page_key: selectedPageKey.value,
        component_name: componentName.value,
        field_mode: fieldMode.value,
        language_code: languageCode.value,
        markdown: markdown.value
      })
      await loadComponentGuidance()
    } else {
      await axios.put('/field-guidance', {
        component_name: componentName.value,
        field_name: fieldName.value,
        field_mode: fieldMode.value,
        language_code: languageCode.value,
        markdown: markdown.value
      })
      await loadFields()
    }
    successMessage.value = t('saved')
  } catch (error) {
    errorMessage.value = error?.response?.status === 403
      ? t('denied')
      : (error?.response?.data?.detail || error?.message || 'Unable to save guidance.')
  } finally {
    saving.value = false
  }
}

async function deleteGuidance() {
  if (!hasSavedGuidance.value) return
  if (guidanceScope.value === 'field' && !fieldName.value) return
  if (!window.confirm(t('deleteConfirm'))) return
  deleting.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    if (guidanceScope.value === 'component') {
      await axios.delete('/field-guidance/component', {
        data: {
          page_key: selectedPageKey.value,
          component_name: componentName.value,
          field_mode: fieldMode.value,
          language_code: languageCode.value
        }
      })
      await loadComponentGuidance()
    } else {
      await axios.delete('/field-guidance', {
        data: {
          component_name: componentName.value,
          field_name: fieldName.value,
          field_mode: fieldMode.value,
          language_code: languageCode.value
        }
      })
      await loadFields()
    }
    successMessage.value = t('deleted')
  } catch (error) {
    errorMessage.value = error?.response?.status === 403
      ? t('denied')
      : (error?.response?.data?.detail || error?.message || 'Unable to delete guidance.')
  } finally {
    deleting.value = false
  }
}

function modeTitle(mode) {
  return t(mode === 'delete' ? 'deleteMode' : mode)
}

onMounted(async () => {
  await Promise.all([loadLabels(), loadPages()])
})
</script>

<template>
  <main class="min-h-screen bg-app px-3 py-5 text-label sm:px-6" :dir="isRtl ? 'rtl' : 'ltr'">
    <div class="mx-auto w-full max-w-7xl space-y-5">
      <header class="flex flex-wrap items-center justify-between gap-3 border-b border-border pb-4">
        <div>
          <p class="mb-1 text-xs font-semibold uppercase tracking-[0.16em] text-primary">PULSAR / DEVELOPER</p>
          <h1 class="text-xl font-bold sm:text-2xl">{{ t('title') }}</h1>
          <p class="mt-1 text-sm text-muted">{{ t('subtitle') }}</p>
        </div>
        <button type="button" class="rounded-xl border border-border px-3 py-2 text-sm hover:bg-panel-alt" @click="router.push('/dashboard')">
          {{ t('back') }}
        </button>
      </header>

      <p v-if="errorMessage" class="rounded-xl border border-red-300 bg-red-50 px-4 py-3 text-sm text-red-700 dark:border-red-900 dark:bg-red-950/30 dark:text-red-300">{{ errorMessage }}</p>
      <p v-if="successMessage" class="rounded-xl border border-emerald-300 bg-emerald-50 px-4 py-3 text-sm text-emerald-700 dark:border-emerald-900 dark:bg-emerald-950/30 dark:text-emerald-300">{{ successMessage }}</p>

      <section class="rounded-2xl border border-border bg-panel p-4 shadow-sm sm:p-5">
        <div class="mb-4 grid grid-cols-1 gap-2">
          <label class="text-sm font-medium">{{ t('page') }}</label>
          <input v-model="pageSearch" type="search" class="rounded-xl border border-border bg-app px-3 py-2 text-sm" :placeholder="t('searchPages')" />
          <select :value="selectedPageKey" class="rounded-xl border border-border bg-app px-3 py-2.5 text-sm" @change="selectPage(pages.find(item => item.page_key === $event.target.value))">
            <option value="">{{ t('choosePage') }}</option>
            <option v-for="item in filteredPages" :key="item.page_key" :value="item.page_key">{{ item.page_title }} — {{ item.page_key }}</option>
          </select>
        </div>
        <div class="grid grid-cols-1 gap-4 md:grid-cols-2">
          <label class="flex min-w-0 flex-col gap-2 text-sm font-medium">
            <span>{{ t('component') }}</span>
            <select v-model="componentName" :disabled="loading || !selectedPageKey || !components.length" class="rounded-xl border border-border bg-app px-3 py-2.5 text-sm outline-none focus:border-primary">
              <option value="">{{ t('chooseComponent') }}</option>
              <option v-for="item in components" :key="item.component_name" :value="item.component_name">{{ item.component_title || item.component_name }} — {{ item.component_name }}</option>
            </select>
          </label>
          <label class="flex min-w-0 flex-col gap-2 text-sm font-medium">
            <span>{{ t('mode') }}</span>
            <select v-model="fieldMode" :disabled="!modes.length" class="rounded-xl border border-border bg-app px-3 py-2.5 text-sm outline-none focus:border-primary">
              <option v-for="mode in modes" :key="mode" :value="mode">{{ modeTitle(mode) }}</option>
            </select>
          </label>
          <label class="flex min-w-0 flex-col gap-2 text-sm font-medium">
            <span>{{ t('target') }}</span>
            <select v-model="guidanceScope" class="rounded-xl border border-border bg-app px-3 py-2.5 text-sm outline-none focus:border-primary">
              <option value="field">{{ t('fieldTarget') }}</option>
              <option value="component">{{ t('componentTarget') }}</option>
            </select>
          </label>
          <label class="flex min-w-0 flex-col gap-2 text-sm font-medium">
            <span>{{ t('language') }}</span>
            <select v-model="languageCode" class="rounded-xl border border-border bg-app px-3 py-2.5 text-sm outline-none focus:border-primary">
              <option v-for="item in activeLanguages" :key="item.language_code" :value="item.language_code">
                {{ item.language_name || item.language_name_fa || item.language_code }} ({{ item.language_code }})
              </option>
            </select>
          </label>
          <label v-if="guidanceScope === 'field'" class="flex min-w-0 flex-col gap-2 text-sm font-medium">
            <span>{{ t('field') }}</span>
            <select v-model="fieldName" :disabled="loading || !fields.length" class="rounded-xl border border-border bg-app px-3 py-2.5 text-sm outline-none focus:border-primary">
              <option value="">{{ t('chooseField') }}</option>
              <option v-for="item in fields" :key="item.field_name" :value="item.field_name">{{ item.label }} — {{ item.field_name }}</option>
            </select>
          </label>
        </div>
        <div v-if="guidanceScope === 'component' ? componentGuidanceKey : selectedField" class="mt-4 rounded-xl border border-border bg-app/60 px-3 py-2.5">
          <div class="text-[11px] font-semibold uppercase tracking-wide text-muted">{{ t('key') }}</div>
          <code class="mt-1 block break-all text-xs text-primary">{{ guidanceScope === 'component' ? componentGuidanceKey : selectedField.guidance_key }}</code>
        </div>
      </section>

      <section v-if="guidanceScope === 'component' ? Boolean(componentGuidanceKey) : Boolean(selectedField)" class="overflow-hidden rounded-2xl border border-border bg-panel shadow-sm">
        <div class="flex flex-wrap items-center justify-between gap-3 border-b border-border px-4 py-3 sm:px-5">
          <div class="min-w-0">
            <h2 class="truncate text-base font-semibold">{{ guidanceScope === 'component' ? (componentMeta?.component_title || componentName) : selectedField.label }}</h2>
            <p class="mt-0.5 text-xs text-muted">{{ guidanceScope === 'component' ? 'Form / Grid' : fieldName }} · {{ fieldMode }} · {{ languageCode }}</p>
          </div>
          <span v-if="dirty" class="rounded-full bg-amber-100 px-2.5 py-1 text-[11px] font-semibold text-amber-800 dark:bg-amber-950/40 dark:text-amber-300">{{ t('unsaved') }}</span>
          <span v-else-if="hasSavedGuidance" class="rounded-full bg-emerald-100 px-2.5 py-1 text-[11px] font-semibold text-emerald-800 dark:bg-emerald-950/40 dark:text-emerald-300">{{ t('savedState') }}</span>
        </div>

        <div class="grid grid-cols-1 lg:grid-cols-2">
          <div class="min-w-0 p-4 sm:p-5">
            <div class="mb-2 flex items-center justify-between gap-2">
              <label for="guidance-markdown" class="text-sm font-semibold">{{ t('editor') }}</label>
              <button type="button" class="text-xs font-semibold text-primary hover:underline" @click="previewVisible = !previewVisible">{{ t('preview') }} {{ previewVisible ? '✓' : '' }}</button>
            </div>
            <textarea id="guidance-markdown" v-model="markdown" :placeholder="t('placeholder')" rows="20" maxlength="50000" spellcheck="false" class="min-h-[420px] w-full resize-y rounded-xl border border-border bg-app p-3 font-mono text-sm leading-6 outline-none focus:border-primary"></textarea>
            <div class="mt-2 flex justify-between gap-2 text-[11px] text-muted">
              <span>Markdown · {{ markdown.length.toLocaleString() }} / 50,000</span>
              <span v-if="!hasSavedGuidance">{{ t('notSaved') }}</span>
            </div>
          </div>
          <div v-if="previewVisible" class="min-w-0 border-t border-border bg-app/40 p-4 sm:p-5 lg:border-s lg:border-t-0" :dir="contentIsRtl ? 'rtl' : 'ltr'">
            <h3 class="mb-3 text-sm font-semibold">{{ t('preview') }}</h3>
            <div v-if="previewHtml" class="field-guidance-preview prose prose-sm max-w-none break-words text-label" v-html="previewHtml"></div>
            <p v-else class="rounded-xl border border-dashed border-border px-4 py-10 text-center text-sm text-muted">{{ t('previewEmpty') }}</p>
          </div>
        </div>

        <div class="flex flex-wrap items-center justify-between gap-3 border-t border-border px-4 py-3 sm:px-5">
          <button type="button" class="rounded-xl border border-red-300 px-4 py-2 text-sm font-semibold text-red-600 hover:bg-red-50 disabled:opacity-40 dark:border-red-900 dark:text-red-400 dark:hover:bg-red-950/30" :disabled="!hasSavedGuidance || saving || deleting" @click="deleteGuidance">
            {{ deleting ? '…' : t('delete') }}
          </button>
          <button type="button" class="rounded-xl bg-primary px-5 py-2 text-sm font-semibold text-white hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-40" :disabled="!markdown.trim() || !dirty || saving || deleting" @click="saveGuidance">
            {{ saving ? '…' : t('save') }}
          </button>
        </div>
      </section>

      <section v-else class="rounded-2xl border border-dashed border-border bg-panel px-5 py-12 text-center">
        <p v-if="loading" class="text-sm text-muted">{{ t('loading') }}</p>
        <p v-else-if="!components.length" class="text-sm text-muted">{{ t('noComponents') }}</p>
        <p v-else-if="guidanceScope === 'field' && componentName && !fields.length" class="text-sm text-muted">{{ t('noFields') }}</p>
        <p v-else class="text-sm text-muted">{{ t('selectHint') }}</p>
      </section>
    </div>
  </main>
</template>

<style scoped>
.field-guidance-preview :deep(h1),
.field-guidance-preview :deep(h2),
.field-guidance-preview :deep(h3) { margin: 0.9rem 0 0.4rem; font-weight: 700; }
.field-guidance-preview :deep(p) { margin: 0.45rem 0; }
.field-guidance-preview :deep(ol),
.field-guidance-preview :deep(ul) { margin: 0.45rem 0; padding-inline-start: 1.5rem; list-style: revert; }
.field-guidance-preview :deep(table) { width: 100%; border-collapse: collapse; margin: 0.6rem 0; }
.field-guidance-preview :deep(th),
.field-guidance-preview :deep(td) { border: 1px solid var(--border); padding: 0.4rem 0.55rem; text-align: start; }
.field-guidance-preview :deep(blockquote) { border-inline-start: 3px solid var(--primary); padding-inline-start: 0.8rem; opacity: 0.9; }
.field-guidance-preview :deep(a) { color: var(--primary); text-decoration: underline; }
</style>
