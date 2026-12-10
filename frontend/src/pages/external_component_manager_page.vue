<!--
File: frontend/src/pages/external_component_manager_page.vue
Description: Metadata-driven external Web Component placement manager
Modified: 2026-12-10 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const router = useRouter()
const { translate } = useTranslation()
const pages = ref([])
const components = ref([])
const selectedPageKey = ref('')
const placements = ref([])
const revision = ref('')
const canEdit = ref(false)
const loading = ref(true)
const saving = ref(false)
const errorMessage = ref('')
const successMessage = ref('')
const editorOpen = ref(false)
const editingIndex = ref(-1)

const pageQuery = ref('')
const componentQuery = ref('')
const placementQuery = ref('')

const isPersian = computed(() => String(language.value || '').toLowerCase().startsWith('fa'))
const fallbackLabels = computed(() => isPersian.value ? {
  title: 'مدیریت کامپاننت‌های خارجی',
  subtitle: 'تعریف محل نمایش کامپاننت‌های ثبت‌شده در صفحات، پنل زمینه و داشبورد.',
  back: 'بازگشت به داشبورد',
  page: 'صفحه مقصد',
  searchPages: 'جستجوی صفحه یا کلید صفحه...',
  noPageMatches: 'صفحه‌ای با این عبارت یافت نشد.',
  noComponentMatches: 'کامپاننت فعالی با این عبارت یافت نشد.',
  searchComponents: 'جستجوی کامپاننت...',
  searchPlacements: 'جستجوی کامپاننت، Slot یا نوع Placement...',
  add: 'افزودن Placement',
  reload: 'بارگذاری مجدد',
  component: 'کامپاننت',
  placement: 'محل نمایش',
  pageContent: 'محتوای صفحه',
  panel: 'پنل زمینه',
  dashboard: 'داشبورد',
  slot: 'شناسه محل (Slot)',
  order: 'ترتیب نمایش',
  enabled: 'فعال',
  attributes: 'HTML Attributes (JSON)',
  properties: 'JavaScript Properties (JSON)',
  events: 'رویدادها (با کاما جدا شوند)',
  height: 'ارتفاع',
  minHeight: 'حداقل ارتفاع',
  save: 'ذخیره',
  cancel: 'انصراف',
  edit: 'ویرایش',
  remove: 'حذف',
  noPlacements: 'برای این صفحه Placementای تعریف نشده است.',
  noPlacementMatches: 'Placementای با این عبارت جستجو یافت نشد.',
  loading: 'در حال بارگذاری...',
  saving: 'در حال ذخیره...',
  saved: 'تنظیمات با موفقیت ذخیره شد.',
  active: 'فعال',
  inactive: 'غیرفعال',
  registry: 'رجیستری',
  placements: 'محل‌های استقرار',
  newPlacement: 'Placement جدید',
  invalidJson: 'ساختار JSON در Attributes یا Properties معتبر نیست.',
  chooseComponent: 'یک کامپاننت فعال انتخاب کنید.',
  slotRequired: 'شناسه Slot الزامی است.',
  orderHint: 'عدد کوچک‌تر زودتر نمایش داده می‌شود.',
  accessDenied: 'دسترسی به مدیریت کامپاننت‌های خارجی مجاز نیست.'
} : {
  title: 'External Component Manager',
  subtitle: 'Configure registered components on pages, the Context Panel, and the workspace dashboard.',
  back: 'Back to Dashboard',
  page: 'Target page',
  searchPages: 'Search page or page key...',
  noPageMatches: 'No pages match this search.',
  noComponentMatches: 'No active components match this search.',
  searchComponents: 'Search components...',
  searchPlacements: 'Search component, slot or placement...',
  add: 'Add Placement',
  reload: 'Reload',
  component: 'Component',
  placement: 'Placement',
  pageContent: 'Page content',
  panel: 'Context Panel',
  dashboard: 'Dashboard',
  slot: 'Slot identity',
  order: 'Display order',
  enabled: 'Enabled',
  attributes: 'HTML Attributes (JSON)',
  properties: 'JavaScript Properties (JSON)',
  events: 'Events (comma-separated)',
  height: 'Height',
  minHeight: 'Minimum height',
  save: 'Save',
  cancel: 'Cancel',
  edit: 'Edit',
  remove: 'Remove',
  noPlacements: 'No placements are configured for this page.',
  noPlacementMatches: 'No placements match this search.',
  loading: 'Loading...',
  saving: 'Saving...',
  saved: 'Placement metadata saved successfully.',
  active: 'Active',
  inactive: 'Inactive',
  registry: 'Registry',
  placements: 'Placements',
  newPlacement: 'New placement',
  invalidJson: 'Attributes or Properties contains invalid JSON.',
  chooseComponent: 'Choose an active component.',
  slotRequired: 'Slot identity is required.',
  orderHint: 'Lower numbers are rendered first.',
  accessDenied: 'You do not have access to manage external components.'
})
const translatedLabels = ref({})
const labels = computed(() => ({ ...fallbackLabels.value, ...translatedLabels.value }))

async function loadTranslations() {
  translatedLabels.value = {}
  const keys = Object.keys(fallbackLabels.value)
  const entries = await Promise.all(keys.map(async key => {
    const value = await translate(`external_components.manager.${key}`, language.value, 'Default')
    return [key, value]
  }))
  translatedLabels.value = Object.fromEntries(entries.filter(([key, value]) => value && value !== `external_components.manager.${key}`))
}

watch(language, loadTranslations)

const isDashboard = computed(() => selectedPageKey.value === 'dashboard_page')
const activeComponents = computed(() => components.value.filter(item => item.c_state === 'active'))
const filteredPages = computed(() => {
  const query = pageQuery.value.trim().toLocaleLowerCase()
  if (!query) return pages.value
  return pages.value.filter(item => (item.page_title + ' ' + item.page_key).toLocaleLowerCase().includes(query))
})
const filteredActiveComponents = computed(() => {
  const query = componentQuery.value.trim().toLocaleLowerCase()
  if (!query) return activeComponents.value
  return activeComponents.value.filter(item => (item.component_key + ' ' + item.tag_name + ' ' + (item.c_description || '')).toLocaleLowerCase().includes(query))
})
const filteredPlacements = computed(() => {
  const query = placementQuery.value.trim().toLocaleLowerCase()
  if (!query) return placements.value.map((item, index) => ({ ...item, _sourceIndex: index }))
  return placements.value
    .map((item, index) => ({ ...item, _sourceIndex: index }))
    .filter(item => [item.component_key, item.placement, item.slot, String(item.ordering_index), String(item.enabled)].filter(Boolean).join(' ').toLocaleLowerCase().includes(query))
})
const inactiveComponents = computed(() => components.value.length - activeComponents.value.length)

const form = ref({
  component_key: '',
  placement: 'PANEL',
  slot: 'main',
  ordering_index: 1000,
  enabled: true,
  attributesText: '{}',
  propertiesText: '{}',
  eventsText: '',
  height: '',
  min_height: ''
})

function resetForm() {
  form.value = {
    component_key: activeComponents.value[0]?.component_key || '',
    placement: isDashboard.value ? 'DASHBOARD' : 'PANEL',
    slot: 'main',
    ordering_index: 1000,
    enabled: true,
    attributesText: '{}',
    propertiesText: '{}',
    eventsText: '',
    height: '',
    min_height: ''
  }
  editingIndex.value = -1
}

function openNewPlacement() {
  resetForm()
  editorOpen.value = true
  successMessage.value = ''
  errorMessage.value = ''
}

function editPlacement(item, index) {
  form.value = {
    component_key: item.component_key || '',
    placement: item.placement || (isDashboard.value ? 'DASHBOARD' : 'PANEL'),
    slot: item.slot || 'main',
    ordering_index: Number.isInteger(item.ordering_index) ? item.ordering_index : 1000,
    enabled: item.enabled !== false,
    attributesText: JSON.stringify(item.attributes || {}, null, 2),
    propertiesText: JSON.stringify(item.properties || {}, null, 2),
    eventsText: Array.isArray(item.events) ? item.events.join(', ') : '',
    height: item.height || '',
    min_height: item.min_height || ''
  }
  editingIndex.value = index
  editorOpen.value = true
  errorMessage.value = ''
  successMessage.value = ''
}

function parseObject(value) {
  const parsed = JSON.parse(value || '{}')
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
    throw new Error('Expected a JSON object')
  }
  return parsed
}

function buildPlacement(existing = {}) {
  if (!form.value.component_key) throw new Error(labels.value.chooseComponent)
  if (!String(form.value.slot || '').trim()) throw new Error(labels.value.slotRequired)

  let attributes
  let properties
  try {
    attributes = parseObject(form.value.attributesText)
    properties = parseObject(form.value.propertiesText)
  } catch {
    throw new Error(labels.value.invalidJson)
  }

  const item = {
    component_key: form.value.component_key,
    placement: isDashboard.value ? 'DASHBOARD' : form.value.placement,
    slot: String(form.value.slot).trim(),
    ordering_index: Number(form.value.ordering_index),
    enabled: Boolean(form.value.enabled),
    attributes,
    properties,
    events: String(form.value.eventsText || '').split(',').map(value => value.trim()).filter(Boolean)
  }
  if (form.value.height.trim()) item.height = form.value.height.trim()
  if (form.value.min_height.trim()) item.min_height = form.value.min_height.trim()
  return item
}

async function persist(nextPlacements) {
  if (!revision.value) return
  saving.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const response = await axios.put('/external-components/manager/placements', {
      page_key: selectedPageKey.value,
      expected_revision: revision.value,
      placements: nextPlacements
    })
    placements.value = response.data.placements || []
    revision.value = response.data.revision
    successMessage.value = labels.value.saved
    editorOpen.value = false
  } catch (error) {
    const status = error?.response?.status
    errorMessage.value = status === 409
      ? (isPersian.value
          ? 'اطلاعات توسط کاربر دیگری تغییر کرده است. صفحه را دوباره بارگذاری کنید.'
          : 'Placement metadata changed elsewhere. Reload the selected page before saving.')
      : (error?.response?.data?.detail?.message || error?.response?.data?.detail || error?.message || 'Save failed')
  } finally {
    saving.value = false
  }
}

async function savePlacement() {
  try {
    const item = buildPlacement()
    const next = placements.value.map(entry => ({ ...entry }))
    if (editingIndex.value >= 0) next.splice(editingIndex.value, 1, item)
    else next.push(item)
    await persist(next)
  } catch (error) {
    errorMessage.value = error.message
  }
}

async function removePlacement(index) {
  const prompt = isPersian.value
    ? 'این Placement حذف شود؟'
    : 'Remove this placement?'
  if (!window.confirm(prompt)) return
  const next = placements.value.filter((_, itemIndex) => itemIndex !== index)
  await persist(next)
}

async function loadPlacements() {
  if (!selectedPageKey.value) return
  loading.value = true
  errorMessage.value = ''
  successMessage.value = ''
  editorOpen.value = false
  try {
    const response = await axios.get('/external-components/manager/placements', {
      params: { page_key: selectedPageKey.value }
    })
    placements.value = response.data.placements || []
    revision.value = response.data.revision
  } catch (error) {
    placements.value = []
    revision.value = ''
    errorMessage.value = error?.response?.status === 403
      ? labels.value.accessDenied
      : (error?.response?.data?.detail || error?.message || 'Unable to load placements')
  } finally {
    loading.value = false
  }
}

async function loadCatalog() {
  loading.value = true
  try {
    const response = await axios.get('/external-components/manager/catalog')
    pages.value = response.data.pages || []
    components.value = response.data.components || []
    canEdit.value = response.data.can_update === true
    if (!selectedPageKey.value && pages.value.length) {
      selectedPageKey.value = pages.value.some(item => item.page_key === 'dashboard_page')
        ? 'dashboard_page'
        : pages.value[0].page_key
    }
    if (selectedPageKey.value) await loadPlacements()
  } catch (error) {
    errorMessage.value = error?.response?.status === 403
      ? labels.value.accessDenied
      : (error?.response?.data?.detail || error?.message || 'Unable to load manager catalog')
    loading.value = false
  }
}

watch(selectedPageKey, (next, previous) => {
  if (next && previous && next !== previous) loadPlacements()
})

onMounted(() => {
  loadTranslations().catch(error => console.warn('ExternalComponentManager: translations unavailable', error))
  loadCatalog()
})
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen">
    <TopControls pageTitleKey="page_external_component_manager" />
    <main class="mx-auto w-full max-w-[1400px] px-3 pb-10 pt-20 sm:px-5">
      <header class="mb-5 flex flex-wrap items-start justify-between gap-3">
        <div>
          <h1 class="text-xl font-bold text-label">{{ labels.title }}</h1>
          <p class="mt-1 max-w-3xl text-sm text-muted">{{ labels.subtitle }}</p>
        </div>
        <button type="button" class="rounded-xl border border-border px-3 py-2 text-sm text-label hover:border-primary hover:text-primary" @click="router.push('/dashboard')">
          {{ labels.back }}
        </button>
      </header>

      <div v-if="errorMessage" class="mb-4 rounded-xl border border-rose-500/30 bg-rose-500/5 px-4 py-3 text-sm text-rose-500" role="alert">
        {{ typeof errorMessage === 'string' ? errorMessage : JSON.stringify(errorMessage) }}
      </div>
      <div v-if="successMessage" class="mb-4 rounded-xl border border-emerald-500/30 bg-emerald-500/5 px-4 py-3 text-sm text-emerald-600" role="status">
        {{ successMessage }}
      </div>

      <section class="pulsar-surface mb-4 p-4 sm:p-5">
        <div class="grid grid-cols-1 items-end gap-3 md:grid-cols-[minmax(0,1fr)_auto]">
          <label class="block min-w-0">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.page }}</span>
            <input v-model="pageQuery" type="search" class="mb-2 w-full rounded-xl border border-border bg-panel px-3 py-2 text-xs text-label" :placeholder="labels.searchPages" />
            <select v-model="selectedPageKey" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label outline-none focus:border-primary">
              <option v-for="page in filteredPages" :key="page.page_key" :value="page.page_key">
                {{ page.page_title }} ({{ page.page_key }})
              </option>
            </select>
            <span v-if="pageQuery && !filteredPages.length" class="mt-1 block text-[10px] text-muted">{{ labels.noPageMatches }}</span>
          </label>
          <button type="button" :disabled="loading || !canEdit || !revision || !activeComponents.length" class="rounded-xl bg-primary px-4 py-2.5 text-sm font-semibold text-white transition hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-40" @click="openNewPlacement">
            + {{ labels.add }}
          </button>
        </div>
        <p class="mt-2 text-xs text-muted">{{ labels.registry }}: {{ activeComponents.length }} {{ labels.active.toLowerCase() }} / {{ inactiveComponents }} {{ labels.inactive.toLowerCase() }}</p>
      </section>

      <section class="pulsar-surface overflow-hidden">
        <div class="flex items-center justify-between border-b border-border px-4 py-3">
          <h2 class="text-sm font-bold text-label">{{ labels.placements }}</h2>
          <div class="flex items-center gap-2">
            <span class="rounded-full bg-primary/10 px-2.5 py-1 text-xs font-semibold text-primary">{{ placements.length }}</span>
            <button type="button" :disabled="loading" class="rounded-lg border border-border px-2.5 py-1.5 text-xs text-label disabled:opacity-40" @click="loadPlacements">{{ labels.reload }}</button>
          </div>
        </div>
        <div class="border-b border-border p-3">
          <input v-model="placementQuery" type="search" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" :placeholder="labels.searchPlacements" />
        </div>
        <div v-if="loading" class="px-4 py-10 text-center text-sm text-muted">{{ labels.loading }}</div>
        <div v-else-if="!placements.length" class="px-4 py-10 text-center text-sm text-muted">{{ labels.noPlacements }}</div>
        <div v-else-if="!filteredPlacements.length" class="px-4 py-10 text-center text-sm text-muted">{{ labels.noPlacementMatches }}</div>
        <div v-else class="divide-y divide-border">
          <article v-for="item in filteredPlacements" :key="item.component_key + ':' + item.placement + ':' + item.slot" class="flex flex-wrap items-center gap-3 px-4 py-3">
            <div class="min-w-0 flex-1">
              <div class="flex flex-wrap items-center gap-2">
                <strong class="truncate text-sm text-label">{{ item.component_key }}</strong>
                <span class="rounded-md bg-primary/10 px-2 py-0.5 text-[10px] font-semibold text-primary">{{ item.placement }}</span>
                <span v-if="item.enabled === false" class="rounded-md bg-amber-500/10 px-2 py-0.5 text-[10px] text-amber-600">{{ labels.inactive }}</span>
              </div>
              <p class="mt-1 truncate text-xs text-muted">{{ item.slot || 'main' }} · {{ labels.order }}: {{ item.ordering_index ?? 1000 }}</p>
            </div>
            <div class="flex items-center gap-2">
              <button v-if="canEdit" type="button" class="rounded-lg border border-border px-3 py-1.5 text-xs text-label hover:border-primary hover:text-primary" @click="editPlacement(item, item._sourceIndex)">{{ labels.edit }}</button>
              <button v-if="canEdit" type="button" class="rounded-lg border border-rose-500/30 px-3 py-1.5 text-xs text-rose-500 hover:bg-rose-500/5" @click="removePlacement(item._sourceIndex)">{{ labels.remove }}</button>
            </div>
          </article>
        </div>
      </section>

      <section v-if="editorOpen && canEdit" class="pulsar-surface mt-4 p-4 sm:p-5">
        <div class="mb-4 flex items-center justify-between gap-2">
          <h2 class="text-base font-bold text-label">{{ editingIndex >= 0 ? labels.edit : labels.newPlacement }}</h2>
          <button type="button" class="text-sm text-muted hover:text-label" @click="editorOpen = false">{{ labels.cancel }}</button>
        </div>
        <div class="grid grid-cols-1 gap-4 md:grid-cols-2">
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.component }}</span>
            <input v-model="componentQuery" type="search" class="mb-2 w-full rounded-xl border border-border bg-panel px-3 py-2 text-xs text-label" :placeholder="labels.searchComponents" />
            <select v-model="form.component_key" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label">
              <option v-for="component in filteredActiveComponents" :key="component.component_key" :value="component.component_key">
                {{ component.component_key }} — {{ component.tag_name }}
              </option>
            </select>
            <span v-if="componentQuery && !filteredActiveComponents.length" class="mt-1 block text-[10px] text-muted">{{ labels.noComponentMatches }}</span>
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.placement }}</span>
            <select v-model="form.placement" :disabled="isDashboard" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label disabled:opacity-60">
              <option value="PAGE">{{ labels.pageContent }} (PAGE)</option>
              <option value="PANEL">{{ labels.panel }} (PANEL)</option>
              <option value="DASHBOARD">{{ labels.dashboard }} (DASHBOARD)</option>
            </select>
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.slot }}</span>
            <input v-model="form.slot" maxlength="160" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label">
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.order }}</span>
            <input v-model.number="form.ordering_index" type="number" min="-100000" max="100000" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label">
            <span class="mt-1 block text-[11px] text-muted">{{ labels.orderHint }}</span>
          </label>
          <label class="flex items-center gap-2 text-sm text-label">
            <input v-model="form.enabled" type="checkbox" class="h-4 w-4 accent-primary">
            {{ labels.enabled }}
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.height }}</span>
            <input v-model="form.height" placeholder="auto / 240px" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label">
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.minHeight }}</span>
            <input v-model="form.min_height" placeholder="180px" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label">
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.events }}</span>
            <input v-model="form.eventsText" placeholder="refresh-requested, pulsar-action" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 text-sm text-label">
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.attributes }}</span>
            <textarea v-model="form.attributesText" rows="5" spellcheck="false" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 font-mono text-xs text-label"></textarea>
          </label>
          <label class="block">
            <span class="mb-1.5 block text-xs font-semibold text-muted">{{ labels.properties }}</span>
            <textarea v-model="form.propertiesText" rows="5" spellcheck="false" class="w-full rounded-xl border border-border bg-panel px-3 py-2.5 font-mono text-xs text-label"></textarea>
          </label>
        </div>
        <div class="mt-5 flex flex-wrap justify-end gap-2">
          <button type="button" class="rounded-xl border border-border px-4 py-2 text-sm text-label" @click="editorOpen = false">{{ labels.cancel }}</button>
          <button type="button" :disabled="saving" class="rounded-xl bg-primary px-5 py-2 text-sm font-semibold text-white disabled:opacity-50" @click="savePlacement">
            {{ saving ? labels.saving : labels.save }}
          </button>
        </div>
      </section>
    </main>
  </div>
</template>
