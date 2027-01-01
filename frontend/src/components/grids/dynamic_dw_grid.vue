
<!-- ===============================================
File: frontend/src/components/grids/dynamic_dw_grid.vue
Description: Metadata-driven dynamic data grid with bounded column sizing, user personalization, and universal field expansion
Last Modified: 2026-12-12 (Asia/Baku)
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
=============================================== -->

<script setup>
import { marked } from 'marked'
import DOMPurify from 'dompurify'

import {
  ref,
  computed,
  watch,
  effectScope,
  onBeforeUnmount
} from 'vue'

import {
  useTranslation
} from '@/composables/useTranslation'
import {
  useFieldMetadataInspector
} from '@/composables/useFieldMetadataInspector'

import axios from '@/utils/axiosInstance'

import {
  useDomainOptions
} from '@/composables/useDomainOptions'

import {
  useDateFormat
} from '@/composables/useDateFormat'

import {
  darkMode,
  language,
  languageMeta
} from '@/stores/uiStore'

import dynamic_dw_search from './dynamic_dw_search.vue'
import field_expander from '@/components/field_expander.vue'


// --------------------------------------------------
// Props
// --------------------------------------------------
const props = defineProps({
  config: {
    type: Object,
    required: true
  },

  baseConfig: {
    type: Object,
    default: () => ({})
  },

  items: {
    type: Array,
    required: true
  },

  mode: {
    type: String,
    default: 'view'
  },

  reportMode: {
    type: Boolean,
    default: false
  },

  reportColumns: {
    type: Array,
    default: () => []
  },

  reportAggregates: {
    type: Object,
    default: () => ({})
  },

  selectedRowIdentities: {
    type: Array,
    default: () => []
  },

  externalSelectedRows: {
    type: Array,
    default: () => []
  },

  pageKey: {
    type: String,
    default: null
  },

  autoRetrieve: {
    type: Boolean,
    default: true
  },

  hasRetrieved: {
    type: Boolean,
    default: true
  },
  canInlineEdit: {
    type: Boolean,
    default: false
  },
  canBulkDelete: {
    type: Boolean,
    default: false
  },
  scopeParams: {
    type: Object,
    default: () => ({})
  }
})


// --------------------------------------------------
// Emits
// --------------------------------------------------
const emit = defineEmits([
  'row-selected',
  'open-activity-designer',
  'open-condition-table',
  'selection-change',
  'report-columns-change',
  'filters-change',
  'search',
  'auto-retrieve-ready',
  'update:auto-retrieve',
  'bulk-deleted'
])


// --------------------------------------------------
// State
// --------------------------------------------------
const filters = ref({})
const translations = ref({})
const componentGuidanceExpanded = ref(false)
const domainOptionsMap = ref({})
const domainOptionRefs = ref({})
const selectedRowLocal = ref(null)
const selectedIdentities = ref([])
const inlineEdit = ref({ identity: null, field: null, value: null, original: null })
const quickEditMode = ref(false)
const pendingGridChanges = ref({})
const activeQuickCell = ref(null)
const shortcutHelpOpen = ref(false)
const gridRoot = ref(null)
const bulkUpdating = ref(false)
const quickEditLabels = ref({
  quick: 'Quick edit',
  save: 'Save changes',
  discard: 'Discard changes',
  apply: 'Apply to selected rows',
  help: 'Keyboard shortcuts',
  pending: 'Unsaved',
  shortcutPrefix: 'Shortcut prefix: Ctrl/⌘ + Alt + G',
  refresh: 'Refresh',
  moveColumn: 'Move in column',
  nextRow: 'Next row',
  discardKey: 'Discard drafts'
})
const inlineSaving = ref(false)
const inlineError = ref('')
const bulkDeleting = ref(false)
const bulkDeleteLabel = ref('Delete selected')
const bulkDeleteConfirm = ref('Delete the selected records? This action cannot be undone.')
const inlineSaveLabel = ref('Save cell')
const inlineEditLabel = ref('Edit cell')
const inlineCancelLabel = ref('Cancel')
const selectionAnchor = ref(null)
const sortSpec = ref([])
const sortPreferenceReady = ref(false)
const gridPreferenceReady = ref(false)
const canSaveLayout = ref(false)
const canManageSharedLayout = ref(false)
const sharedLayoutPolicy = ref('DEFAULT')
const sharedLayoutExists = ref(false)
const sharedLayoutActive = ref(false)
const sharedLayoutData = ref({})
const searchPanelOpen = ref(true)
const layoutPanelOpen = ref(false)
const sharedLayoutPanelOpen = ref(false)
const columnOrder = ref([])
const columnWidths = ref({})
const hiddenColumns = ref([])
const headerHeightPx = ref(44)
const sharedColumnOrder = ref([])
const sharedColumnWidths = ref({})
const sharedHiddenColumns = ref([])
const sharedHeaderHeightPx = ref(44)
const draggedGridField = ref(null)
const activeGridResize = ref(null)
const sortLabels = ref({
  none: 'No sorting',
  asc: 'Sort ascending',
  desc: 'Sort descending',
  forced: 'Forced sorting'
})
const footerLabels = ref({
  selectedTotal: 'Selected total',
  allTotal: 'All records total'
})

const expandedField = ref({
  open: false,
  field: null,
  label: '',
  value: '',
  contentFormat: 'TEXT',
  isRtl: false
})

const lang = computed(
  () => language.value
)

const isRtl = computed(() => {
  return languageMeta.value?.is_rtl === true
})

const {
  translate
} = useTranslation()

const {
  canInspectFieldMetadata,
  isFieldMetadataInspectorEnabled,
  toggleFieldMetadataInspector,
  getDatabaseFieldName
} = useFieldMetadataInspector()

const {
  formatDate
} = useDateFormat()


const componentName = computed(() => {
  return props.config?.component_name ||
    props.baseConfig?.component_name ||
    ''
})

// --------------------------------------------------
// Component Guidance
// --------------------------------------------------
const componentGuidanceContent = ref(
  typeof props.config?.component_guidance === 'string'
    ? props.config.component_guidance
    : null
)
let componentGuidanceLoadSequence = 0

const hasComponentGuidance = computed(() =>
  typeof componentGuidanceContent.value === 'string' &&
  componentGuidanceContent.value.trim().length > 0
)

async function loadComponentGuidance() {
  const request = ++componentGuidanceLoadSequence
  const currentLanguage = lang.value
  const component = componentName.value
  const fieldMode = String(props.config?.field_mode || 'list').toLowerCase()
  const pageKey = props.pageKey

  if (!currentLanguage || !component || !pageKey) {
    componentGuidanceContent.value = null
    return
  }

  try {
    const response = await axios.get('/config/component_config', {
      params: {
        component_name: component,
        field_mode: fieldMode,
        language_code: currentLanguage,
        page_key: pageKey
      }
    })

    if (
      request !== componentGuidanceLoadSequence ||
      currentLanguage !== lang.value ||
      component !== componentName.value ||
      pageKey !== props.pageKey
    ) return

    const configs = Array.isArray(response.data) ? response.data : []
    componentGuidanceContent.value =
      configs.find(item => typeof item?.component_guidance === 'string')
        ?.component_guidance || null
  } catch (err) {
    if (request === componentGuidanceLoadSequence) {
      componentGuidanceContent.value = null
    }
    console.error('dynamic_dw_grid: failed to load localized component guidance', err)
  }
}

watch(
  [lang, componentName, () => props.config?.field_mode, () => props.pageKey],
  loadComponentGuidance,
  { immediate: true }
)

function renderComponentGuidance(content) {
  if (typeof content !== 'string' || !content.trim()) return ''
  const html = marked.parse(content, { async: false, gfm: true, breaks: true })
  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'iframe', 'object', 'embed'],
    FORBID_ATTR: ['style']
  })
}

// --------------------------------------------------
// Row Selection
// --------------------------------------------------
function getRowIdentity(item) {
  return item?._pulsar_identity == null
    ? null
    : String(item._pulsar_identity)
}

function isRowSelected(item) {
  const identity = getRowIdentity(item)
  return identity !== null && selectedIdentities.value.includes(identity)
}

function emitSelectionChange(options = {}) {
  const selected = props.items.filter(item =>
    selectedIdentities.value.includes(getRowIdentity(item))
  )
  emit('selection-change', selected, options)
}

function selectRow(item, event) {
  selectedRowLocal.value = item || null
  const identity = getRowIdentity(item)

  if (identity === null) {
    selectedIdentities.value = []
    selectionAnchor.value = null
    emit('selection-change', item ? [item] : [], { replace: true })
    emit('row-selected', item || null)
    return
  }

  const visibleRows = sortedItems.value
  const clickedIndex = visibleRows.findIndex(
    row => getRowIdentity(row) === identity
  )
  const anchorIndex = visibleRows.findIndex(
    row => getRowIdentity(row) === selectionAnchor.value
  )
  const additive = Boolean(event?.ctrlKey || event?.metaKey)

  if (event?.shiftKey && clickedIndex >= 0 && anchorIndex >= 0) {
    const start = Math.min(anchorIndex, clickedIndex)
    const end = Math.max(anchorIndex, clickedIndex)
    const range = visibleRows
      .slice(start, end + 1)
      .map(getRowIdentity)
      .filter(Boolean)
    selectedIdentities.value = additive
      ? [...new Set([...selectedIdentities.value, ...range])]
      : range
  } else if (additive) {
    const selected = new Set(selectedIdentities.value)
    if (selected.has(identity)) {
      selected.delete(identity)
    } else {
      selected.add(identity)
    }
    selectedIdentities.value = [...selected]
    selectionAnchor.value = identity
  } else {
    selectedIdentities.value = [identity]
    selectionAnchor.value = identity
  }

  emitSelectionChange({ replace: !additive })
  emit('row-selected', item || null)
}



// --------------------------------------------------
// Inline Grid Editing
// --------------------------------------------------
function canEditColumn(col) {
  const meta = props.config?.fields?.[col.field] || {}
  return props.canInlineEdit === true &&
    meta.grid_editable === true &&
    meta.is_readonly !== true &&
    meta.aggregate_enabled !== true
}

function isEditingCell(item, col) {
  return inlineEdit.value.identity === getRowIdentity(item) &&
    inlineEdit.value.field === col.field
}

function startInlineEdit(item, col) {
  if (!canEditColumn(col)) return
  inlineError.value = ''
  inlineEdit.value = {
    identity: getRowIdentity(item),
    field: col.field,
    value: item?.[col.field] ?? '',
    original: item?.[col.field] ?? ''
  }
}

function pendingKey(identity, field) {
  return JSON.stringify([String(identity), String(field)])
}

function getQuickCellValue(item, col) {
  const identity = getRowIdentity(item)
  const pending = pendingGridChanges.value[pendingKey(identity, col.field)]
  return pending ? pending.value : (item?.[col.field] ?? '')
}

function setQuickCellValue(item, col, value) {
  if (!canEditColumn(col)) return
  const identity = getRowIdentity(item)
  if (!identity) return
  const key = pendingKey(identity, col.field)
  const original = item?.[col.field] ?? null
  const next = { ...pendingGridChanges.value }
  if (String(value ?? '') === String(original ?? '')) {
    delete next[key]
  } else {
    next[key] = { identity, field: col.field, value, original }
  }
  pendingGridChanges.value = next
  activeQuickCell.value = { identity, field: col.field }
}

function isQuickCellPending(item, col) {
  return Boolean(pendingGridChanges.value[pendingKey(getRowIdentity(item), col.field)])
}

function focusQuickCell(rowIndex, colIndex) {
  const target = gridRoot.value?.querySelector(
    `[data-grid-row-index="${rowIndex}"][data-grid-col-index="${colIndex}"]`
  )
  target?.focus()
}

function handleQuickCellKeydown(event, rowIndex, colIndex) {
  if (event.key === 'Tab') {
    const editableCells = []
    sortedItems.value.forEach((item, row) => {
      fields.value.forEach((col, column) => {
        if (canEditColumn(col)) editableCells.push({ row, column })
      })
    })
    const currentIndex = editableCells.findIndex(cell =>
      cell.row === rowIndex && cell.column === colIndex
    )
    const nextIndex = currentIndex + (event.shiftKey ? -1 : 1)
    if (currentIndex >= 0 && nextIndex >= 0 && nextIndex < editableCells.length) {
      event.preventDefault()
      const target = editableCells[nextIndex]
      focusQuickCell(target.row, target.column)
    }
    return
  }
  if (event.key === 'ArrowUp' || event.key === 'ArrowDown') {
    if (event.target.tagName === 'SELECT') return
    if (event.target instanceof HTMLInputElement && event.target.type === 'checkbox') return
    event.preventDefault()
    const delta = event.key === 'ArrowUp' ? -1 : 1
    const nextIndex = Math.max(0, Math.min(sortedItems.value.length - 1, rowIndex + delta))
    focusQuickCell(nextIndex, colIndex)
  } else if (event.key === 'Enter' && event.target.tagName !== 'SELECT') {
    event.preventDefault()
    focusQuickCell(Math.min(sortedItems.value.length - 1, rowIndex + 1), colIndex)
  } else if (event.key === 'Escape') {
    event.preventDefault()
    const item = sortedItems.value[rowIndex]
    const col = fields.value[colIndex]
    if (item && col) {
      const key = pendingKey(getRowIdentity(item), col.field)
      if (pendingGridChanges.value[key]) {
        const next = { ...pendingGridChanges.value }
        delete next[key]
        pendingGridChanges.value = next
      }
    }
  }
}

function discardGridChanges() {
  pendingGridChanges.value = {}
  activeQuickCell.value = null
}

async function saveGridChanges() {
  const changes = Object.values(pendingGridChanges.value)
  if (!changes.length || bulkUpdating.value || !props.pageKey || !componentName.value) return
  bulkUpdating.value = true
  inlineError.value = ''
  try {
    await axios.post(
      `/dw/${encodeURIComponent(componentName.value)}/grid/bulk-update`,
      { changes: changes.map(({ identity, field, value, original }) => ({ identity, field, value, original })) },
      { params: { ...(props.scopeParams || {}), page_key: props.pageKey } }
    )
    for (const change of changes) {
      const row = props.items.find(item => getRowIdentity(item) === change.identity)
      if (row) row[change.field] = change.value
    }
    discardGridChanges()
  } catch (err) {
    inlineError.value = err?.response?.data?.detail?.message ||
      err?.response?.data?.detail ||
      err?.message ||
      'Grid changes could not be saved'
  } finally {
    bulkUpdating.value = false
  }
}

function applyActiveValueToSelectedRows() {
  if (!activeQuickCell.value || selectedIdentities.value.length === 0) return
  const active = activeQuickCell.value
  const activeRow = sortedItems.value.find(item => getRowIdentity(item) === active.identity)
  const col = fields.value.find(item => item.field === active.field)
  if (!activeRow || !col || !canEditColumn(col)) return
  const value = getQuickCellValue(activeRow, col)
  for (const item of sortedItems.value) {
    if (selectedIdentities.value.includes(getRowIdentity(item))) {
      setQuickCellValue(item, col, value)
    }
  }
}

function refreshGrid() {
  if (Object.keys(pendingGridChanges.value).length) {
    const confirmed = window.confirm('Discard unsaved Grid changes and refresh?')
    if (!confirmed) return
    discardGridChanges()
  }
  onSearch()
}

function updateInlineValue(value) {
  inlineEdit.value = { ...inlineEdit.value, value }
}

function cancelInlineEdit() {
  inlineEdit.value = { identity: null, field: null, value: null, original: null }
  inlineError.value = ''
}

async function saveInlineEdit(item, col) {
  if (!canEditColumn(col) || inlineSaving.value || !isEditingCell(item, col)) return
  if (String(inlineEdit.value.value ?? '') === String(inlineEdit.value.original ?? '')) {
    cancelInlineEdit()
    return
  }

  const identity = getRowIdentity(item)
  const name = componentName.value
  if (!identity || !name || !props.pageKey) return

  inlineSaving.value = true
  inlineError.value = ''
  try {
    const response = await axios.put(
      `/dw/${encodeURIComponent(name)}/grid/inline-update/${encodeURIComponent(identity)}`,
      { field: col.field, value: inlineEdit.value.value },
      { params: { ...(props.scopeParams || {}), page_key: props.pageKey } }
    )
    Object.assign(item, response.data || {})
    cancelInlineEdit()
  } catch (err) {
    inlineError.value = err?.response?.data?.detail?.message ||
      err?.response?.data?.detail ||
      err?.message ||
      'Cell update failed'
  } finally {
    inlineSaving.value = false
  }
}

// --------------------------------------------------
// Grid Bulk Delete
// --------------------------------------------------
async function deleteSelectedRows() {
  if (
    props.canBulkDelete !== true ||
    selectedIdentities.value.length === 0 ||
    bulkDeleting.value ||
    !props.pageKey ||
    !componentName.value
  ) return

  if (!window.confirm(bulkDeleteConfirm.value)) return

  bulkDeleting.value = true
  inlineError.value = ''
  try {
    const response = await axios.post(
      `/dw/${encodeURIComponent(componentName.value)}/grid/bulk-delete`,
      { identities: [...selectedIdentities.value] },
      { params: { ...(props.scopeParams || {}), page_key: props.pageKey } }
    )
    selectedIdentities.value = []
    selectedRowLocal.value = null
    selectionAnchor.value = null
    emit('selection-change', [], { replace: true })
    emit('bulk-deleted', response.data || {})
  } catch (err) {
    inlineError.value = err?.response?.data?.detail?.message ||
      err?.response?.data?.detail?.message_key ||
      err?.response?.data?.detail ||
      err?.message ||
      'Bulk deletion failed'
  } finally {
    bulkDeleting.value = false
  }
}

// --------------------------------------------------
// Expanded Field
// --------------------------------------------------
function openExpandedField(item, col) {
  expandedField.value = {
    open: true,
    field: col.field,
    label:
      translations.value[col.field] ||
      col.field,
    value: formatValue(
      item,
      col
    ),
    contentFormat: String(
      props.config?.fields?.[col.field]?.content_format || col.content_format || 'TEXT'
    ).toUpperCase(),
    isRtl: props.config?.fields?.[col.field]?.is_rtl === true
  }
}

function closeExpandedField() {
  expandedField.value = {
    open: false,
    field: null,
    label: '',
    value: '',
    contentFormat: 'TEXT',
    isRtl: false
  }
}


// --------------------------------------------------
// DDLB Metadata
// --------------------------------------------------
function isDDLB(meta) {
  if (!meta) {
    return false
  }

  const controlType = String(
    meta.control_type || meta.type || ''
  ).trim().toUpperCase()

  const domainControlType = String(
    meta.domain_control_type || ''
  ).trim().toUpperCase()

  return controlType === 'DDLB' || domainControlType === 'DDLB'
}

const ddlistboxFields = computed(() => {

  const fieldMetadata =
    props.config?.fields || {}

  return Object.entries(
    fieldMetadata
  )
    .filter(
      ([, meta]) => isDDLB(meta)
    )
    .map(
      ([field]) => field
    )
})


// --------------------------------------------------
// Domain Option Scopes
// --------------------------------------------------
const domainOptionScopes = new Map()

function stopDomainOptionScopes() {

  for (const scope of domainOptionScopes.values()) {
    scope.stop()
  }

  domainOptionScopes.clear()
}


// --------------------------------------------------
// Domain Identity
// --------------------------------------------------
function getDomainIdentity(field) {

  const meta =
    props.config?.fields?.[field] || {}

  const base =
    props.baseConfig || {}

  return {
    schemaName:
      meta.schema_name ||
      meta.schm_name ||
      base.schema_name ||
      base.schm_name ||
      null,

    tableName:
      meta.table_name ||
      meta.tbl_name ||
      base.table_name ||
      base.tbl_name ||
      null,

    fieldName:
      meta.field_name ||
      field
  }
}


// --------------------------------------------------
// Load Domain Options
// --------------------------------------------------
function loadDomainOptions(fieldsToLoad) {

  stopDomainOptionScopes()

  const refs = {}

  domainOptionsMap.value = {}

  for (const field of fieldsToLoad) {

    const scope = effectScope()

    let optionsRef = null

    scope.run(() => {

      const domainConfig = computed(() => {
        return getDomainIdentity(field)
      })

      optionsRef = useDomainOptions(
        domainConfig
      )

      watch(
        optionsRef,
        value => {
          domainOptionsMap.value = {
            ...domainOptionsMap.value,
            [field]: Array.isArray(value)
              ? value
              : []
          }
        },
        {
          immediate: true,
          deep: true
        }
      )
    })

    if (optionsRef) {
      refs[field] = optionsRef
      domainOptionScopes.set(
        field,
        scope
      )
    } else {
      scope.stop()
    }
  }

  domainOptionRefs.value = refs
}

watch(
  ddlistboxFields,
  fieldsToLoad => {
    loadDomainOptions(
      fieldsToLoad
    )
  },
  {
    immediate: true
  }
)


// --------------------------------------------------
// Domain Label
// --------------------------------------------------
function getLabel(field, value) {

  const options =
    domainOptionsMap.value[field] || []

  const option = options.find(
    item =>
      String(item.value) ===
      String(value)
  )

  return option?.label ?? value
}


// --------------------------------------------------
// Filtering
// --------------------------------------------------
const filteredItems = computed(() => {
  // Search filters are executed by the Backend; the Grid only renders returned rows.
  return props.items
})


// --------------------------------------------------
// Supervisor and User Multi-Column Sorting
// --------------------------------------------------
const forcedSortSpec = ref([])

function getSortMode(field) {
  return Number(props.config?.fields?.[field]?.field_sort ?? 0)
}

function isSortEnabled(field) {
  return [1, 2, 3].includes(getSortMode(field))
}

function isForcedSort(field) {
  return [2, 3].includes(getSortMode(field))
}

function getSortDirection(field) {
  const forced = forcedSortSpec.value.find(
    item => item.field === field
  )

  if (forced) {
    return forced.direction
  }

  return sortSpec.value.find(
    item => item.field === field
  )?.direction || 'none'
}

function getSortPriority(field) {
  const forcedIndex = forcedSortSpec.value.findIndex(
    item => item.field === field
  )

  if (forcedIndex >= 0) {
    return forcedIndex + 1
  }

  const userTerm = sortSpec.value.find(
    item => item.field === field
  )

  return userTerm
    ? forcedSortSpec.value.length + userTerm.field_sort_order
    : 0
}

function getSortLabel(field) {
  const direction = getSortDirection(field)
  const label = sortLabels.value[direction] || sortLabels.value.none
  const priority = getSortPriority(field)

  if (isForcedSort(field)) {
    return `${label}, ${sortLabels.value.forced}, priority ${priority}`
  }

  return priority > 0
    ? `${label}, priority ${priority}`
    : label
}

async function loadSortPreference() {
  const name = componentName.value

  sortPreferenceReady.value = false

  if (props.reportMode) {
    forcedSortSpec.value = []
    sortSpec.value = []
    sortPreferenceReady.value = true
    return
  }

  if (!name) {
    forcedSortSpec.value = []
    sortSpec.value = []
    sortPreferenceReady.value = true
    return
  }

  try {
    const response = await axios.get('/config/grid_sort', {
      params: {
        component_name: name,
        field_mode: props.config?.field_mode || 'list'
      }
    })

    const fieldMetadata = props.config?.fields || {}
    const allowedUserFields = new Set(
      Object.entries(fieldMetadata)
        .filter(([, meta]) => Number(meta?.field_sort ?? 0) === 1)
        .map(([field]) => field)
    )

    const allowedForcedFields = new Set(
      Object.entries(fieldMetadata)
        .filter(([, meta]) => [2, 3].includes(Number(meta?.field_sort ?? 0)))
        .map(([field]) => field)
    )

    forcedSortSpec.value = (
      Array.isArray(response.data?.forced_sort_spec)
        ? response.data.forced_sort_spec
        : []
    )
      .filter(item =>
        allowedForcedFields.has(item?.field) &&
        ['asc', 'desc'].includes(item?.direction)
      )
      .sort((a, b) =>
        Number(a.field_sort_order) - Number(b.field_sort_order)
      )

    sortSpec.value = (
      Array.isArray(response.data?.user_sort_spec)
        ? response.data.user_sort_spec
        : []
    )
      .filter(item =>
        allowedUserFields.has(item?.field) &&
        ['asc', 'desc'].includes(item?.direction) &&
        Number.isInteger(Number(item?.field_sort_order)) &&
        Number(item.field_sort_order) > 0
      )
      .map(item => ({
        field: item.field,
        direction: item.direction,
        field_sort_order: Number(item.field_sort_order)
      }))
      .sort((a, b) =>
        a.field_sort_order - b.field_sort_order
      )
  } catch (err) {
    forcedSortSpec.value = []
    sortSpec.value = []
    console.error('dynamic_dw_grid: failed to load sort preference', err)
  } finally {
    sortPreferenceReady.value = true
  }
}

let sortSaveQueue = Promise.resolve()

async function persistSortPreference() {
  if (!sortPreferenceReady.value || !componentName.value) {
    return
  }

  const payload = {
    component_name: componentName.value,
    field_mode: props.config?.field_mode || 'list',
    sort_spec: sortSpec.value.map(item => ({ ...item }))
  }

  sortSaveQueue = sortSaveQueue
    .catch(() => undefined)
    .then(() => axios.put('/config/grid_sort', payload))

  try {
    await sortSaveQueue
  } catch (err) {
    console.error('dynamic_dw_grid: failed to save sort preference', err)
  }
}

function normalizeUserSortOrder(items) {
  return items.map((item, index) => ({
    ...item,
    field_sort_order: index + 1
  }))
}

function cycleSort(field) {
  if (getSortMode(field) !== 1) {
    return
  }

  const nextDirection = {
    none: 'asc',
    asc: 'desc',
    desc: 'none'
  }[getSortDirection(field)]

  const current = sortSpec.value.find(
    item => item.field === field
  )

  if (nextDirection === 'none') {
    sortSpec.value = normalizeUserSortOrder(
      sortSpec.value.filter(item => item.field !== field)
    )
  } else if (current) {
    sortSpec.value = sortSpec.value.map(item =>
      item.field === field
        ? { ...item, direction: nextDirection }
        : item
    )
  } else {
    sortSpec.value = [
      ...sortSpec.value,
      {
        field,
        direction: nextDirection,
        field_sort_order: sortSpec.value.length + 1
      }
    ]
  }

  persistSortPreference()
}

function compareSortValues(left, right, field, direction) {
  const meta = props.config?.fields?.[field] || {}
  const type = String(meta.control_type || meta.type || '').toLowerCase()

  let a = left?.[field]
  let b = right?.[field]

  if (a === null || a === undefined || a === '') {
    return b === null || b === undefined || b === '' ? 0 : 1
  }

  if (b === null || b === undefined || b === '') {
    return -1
  }

  let result = 0

  if (['number', 'numeric', 'integer', 'decimal', 'float'].includes(type)) {
    const numberA = Number(a)
    const numberB = Number(b)
    result = Number.isNaN(numberA) || Number.isNaN(numberB)
      ? String(a).localeCompare(String(b), lang.value, { numeric: true })
      : numberA - numberB
  } else if (type === 'date' || type === 'datetime' || type === 'timestamp') {
    const dateA = new Date(a).getTime()
    const dateB = new Date(b).getTime()
    result = Number.isNaN(dateA) || Number.isNaN(dateB)
      ? String(a).localeCompare(String(b), lang.value, { numeric: true })
      : dateA - dateB
  } else if (typeof a === 'boolean' && typeof b === 'boolean') {
    result = Number(a) - Number(b)
  } else {
    const valueA = isDDLB(meta) ? getLabel(field, a) : a
    const valueB = isDDLB(meta) ? getLabel(field, b) : b
    result = String(valueA).localeCompare(
      String(valueB),
      lang.value,
      { numeric: true, sensitivity: 'base' }
    )
  }

  return direction === 'desc' ? -result : result
}

const effectiveSortSpec = computed(() => [
  ...forcedSortSpec.value,
  ...sortSpec.value
])

const sortedItems = computed(() => {
  if (props.reportMode) {
    return props.items
  }

  const source = [...filteredItems.value]
  const effectiveSpec = effectiveSortSpec.value

  if (!effectiveSpec.length) {
    return source
  }

  return source
    .map((item, index) => ({ item, index }))
    .sort((left, right) => {
      for (const term of effectiveSpec) {
        const result = compareSortValues(
          left.item,
          right.item,
          term.field,
          term.direction
        )

        if (result !== 0) {
          return result
        }
      }

      return left.index - right.index
    })
    .map(entry => entry.item)
})

watch(
  () => [
    componentName.value,
    props.config?.field_mode,
    props.config?.fields
  ],
  loadSortPreference,
  {
    immediate: true,
    deep: true
  }
)



// --------------------------------------------------
// Column Sizing
// --------------------------------------------------
const DEFAULT_COLUMN_WIDTH = 180
const DEFAULT_COLUMN_MIN_WIDTH = 96
const DEFAULT_COLUMN_MAX_WIDTH = 480
const ABSOLUTE_COLUMN_MIN_WIDTH = 48
const ABSOLUTE_COLUMN_MAX_WIDTH = 2000

function getColumnSizing(field) {
  const meta = props.config?.fields?.[field] || {}
  const minCandidate = Number(meta.grid_min_width_px)
  const maxCandidate = Number(meta.grid_max_width_px)
  const minWidth = Number.isFinite(minCandidate) && minCandidate >= ABSOLUTE_COLUMN_MIN_WIDTH
    ? Math.min(minCandidate, ABSOLUTE_COLUMN_MAX_WIDTH)
    : DEFAULT_COLUMN_MIN_WIDTH
  const maxWidth = Number.isFinite(maxCandidate) && maxCandidate >= minWidth
    ? Math.min(maxCandidate, ABSOLUTE_COLUMN_MAX_WIDTH)
    : Math.max(minWidth, DEFAULT_COLUMN_MAX_WIDTH)
  const configuredWidth = Number(meta.grid_width_px)
  const defaultWidth = Number.isFinite(configuredWidth) && configuredWidth > 0
    ? configuredWidth
    : DEFAULT_COLUMN_WIDTH

  return {
    minWidth,
    maxWidth,
    defaultWidth: Math.max(minWidth, Math.min(maxWidth, defaultWidth))
  }
}

function clampColumnWidth(field, value) {
  const sizing = getColumnSizing(field)
  const width = Number(value)
  return Math.max(
    sizing.minWidth,
    Math.min(
      sizing.maxWidth,
      Number.isFinite(width) && width > 0
        ? Math.round(width)
        : sizing.defaultWidth
    )
  )
}

// --------------------------------------------------
// Grid Personalization
// --------------------------------------------------
const configuredGridFields = computed(() => {
  return (props.config?.field_order || [])
    .filter(field => props.config?.fields?.[field]?.visible_in_grid !== false)
})

const orderedGridFieldNames = computed(() => {
  const configured = configuredGridFields.value
  const preferred = columnOrder.value.filter(field => configured.includes(field))
  return [
    ...preferred,
    ...configured.filter(field => !preferred.includes(field))
  ]
})

const allGridFields = computed(() => {
  return orderedGridFieldNames.value.map(field => ({
    field,
    width_px: clampColumnWidth(
      field,
      columnWidths.value[field] ?? getColumnSizing(field).defaultWidth
    ),
    min_width_px: getColumnSizing(field).minWidth,
    max_width_px: getColumnSizing(field).maxWidth,
    label: translations.value[field] || field
  }))
})

const sharedOrderedGridFieldNames = computed(() => {
  const configured = configuredGridFields.value
  const preferred = sharedColumnOrder.value.filter(field => configured.includes(field))
  return [
    ...preferred,
    ...configured.filter(field => !preferred.includes(field))
  ]
})

const sharedAllGridFields = computed(() => {
  return sharedOrderedGridFieldNames.value.map(field => ({
    field,
    width_px: clampColumnWidth(
      field,
      sharedColumnWidths.value[field] ?? getColumnSizing(field).defaultWidth
    ),
    min_width_px: getColumnSizing(field).minWidth,
    max_width_px: getColumnSizing(field).maxWidth,
    label: translations.value[field] || field
  }))
})

async function loadGridPreferences() {
  gridPreferenceReady.value = false

  if (props.reportMode || !componentName.value) {
    gridPreferenceReady.value = true
    emit('auto-retrieve-ready', false)
    return
  }

  try {
    const response = await axios.get('/config/grid_preferences', {
      params: {
        component_name: componentName.value,
        field_mode: props.config?.field_mode || 'list',
        page_key: props.pageKey || undefined
      }
    })

    const layout = response.data?.layout || {}
    const configured = configuredGridFields.value
    canManageSharedLayout.value = response.data?.can_manage_shared_layout === true && Boolean(props.pageKey)
    sharedLayoutPolicy.value = response.data?.shared_layout_policy || 'DEFAULT'
    sharedLayoutData.value = response.data?.shared_layout || {}
    sharedLayoutExists.value = Boolean(Object.keys(sharedLayoutData.value).length)
    sharedLayoutActive.value = response.data?.shared_layout_active === true
    loadSharedLayoutDraft(sharedLayoutData.value)

    columnOrder.value = Array.isArray(layout.column_order)
      ? layout.column_order.filter(field => configured.includes(field))
      : []

    columnWidths.value = Object.fromEntries(
      Object.entries(layout.column_widths || {})
        .filter(([field, width]) =>
          configured.includes(field) &&
          Number.isFinite(Number(width)) &&
          Number(width) > 0
        )
        .map(([field, width]) => [
          field,
          clampColumnWidth(field, width)
        ])
    )

    hiddenColumns.value = Array.isArray(layout.hidden_columns)
      ? layout.hidden_columns.filter(field => configured.includes(field))
      : []

    if (configured.length && hiddenColumns.value.length >= configured.length) {
      hiddenColumns.value = []
    }

    headerHeightPx.value = Number(layout.header_height_px) || 44
    searchPanelOpen.value = response.data?.search_panel_open !== false
    filters.value = response.data?.search_filters || {}
    emit('filters-change', JSON.parse(JSON.stringify(filters.value)))
    canSaveLayout.value = response.data?.can_save_layout === true
    emit('auto-retrieve-ready', response.data?.auto_retrieve === true)
  } catch (err) {
    columnOrder.value = []
    columnWidths.value = {}
    hiddenColumns.value = []
    headerHeightPx.value = 44
    searchPanelOpen.value = true
    filters.value = {}
    canSaveLayout.value = false
    canManageSharedLayout.value = false
    sharedLayoutExists.value = false
    sharedLayoutActive.value = false
    emit('auto-retrieve-ready', false)
    console.error('dynamic_dw_grid: failed to load Grid preferences', err)
  } finally {
    gridPreferenceReady.value = true
  }
}

watch(
  () => [
    componentName.value,
    props.config?.field_mode,
    props.reportMode,
    props.config?.field_order
  ],
  loadGridPreferences,
  {
    immediate: true,
    deep: true
  }
)

let runtimeStateSaveTimer = null

function scheduleGridRuntimeStateSave() {
  if (
    !gridPreferenceReady.value ||
    props.reportMode ||
    !componentName.value
  ) {
    return
  }

  const payload = {
    component_name: componentName.value,
    field_mode: props.config?.field_mode || 'list',
    search_panel_open: searchPanelOpen.value,
    search_filters: JSON.parse(JSON.stringify(filters.value || {}))
  }

  clearTimeout(runtimeStateSaveTimer)
  runtimeStateSaveTimer = setTimeout(async () => {
    runtimeStateSaveTimer = null
    try {
      await axios.patch('/config/grid_preferences/state', payload)
    } catch (err) {
      console.error('dynamic_dw_grid: failed to auto-save Grid state', err)
    }
  }, 500)
}

function flushGridRuntimeStateSave() {
  if (
    !runtimeStateSaveTimer ||
    !gridPreferenceReady.value ||
    props.reportMode ||
    !componentName.value
  ) {
    return
  }

  clearTimeout(runtimeStateSaveTimer)
  runtimeStateSaveTimer = null

  const payload = {
    component_name: componentName.value,
    field_mode: props.config?.field_mode || 'list',
    search_panel_open: searchPanelOpen.value,
    search_filters: JSON.parse(JSON.stringify(filters.value || {}))
  }

  axios.patch('/config/grid_preferences/state', payload)
    .catch(err => {
      console.error('dynamic_dw_grid: failed to flush Grid state', err)
    })
}

watch(
  [filters, searchPanelOpen],
  scheduleGridRuntimeStateSave,
  {
    deep: true
  }
)

watch(
  filters,
  value => {
    emit('filters-change', JSON.parse(JSON.stringify(value || {})))
  },
  {
    deep: true,
    immediate: true
  }
)

function toggleColumnVisibility(field, visible) {
  const next = new Set(hiddenColumns.value)
  if (visible) {
    next.delete(field)
  } else {
    const visibleCount = configuredGridFields.value.length - next.size
    if (visibleCount <= 1) return
    next.add(field)
  }
  hiddenColumns.value = [...next]
}

function loadSharedLayoutDraft(layout = {}) {
  const configured = configuredGridFields.value
  sharedColumnOrder.value = Array.isArray(layout.column_order)
    ? layout.column_order.filter(field => configured.includes(field))
    : []
  sharedColumnWidths.value = Object.fromEntries(
    Object.entries(layout.column_widths || {})
      .filter(([field, width]) =>
        configured.includes(field) &&
        Number.isFinite(Number(width)) &&
        Number(width) > 0
      )
      .map(([field, width]) => [field, clampColumnWidth(field, width)])
  )
  sharedHiddenColumns.value = Array.isArray(layout.hidden_columns)
    ? layout.hidden_columns.filter(field => configured.includes(field))
    : []
  if (configured.length && sharedHiddenColumns.value.length >= configured.length) {
    sharedHiddenColumns.value = []
  }
  sharedHeaderHeightPx.value = Number(layout.header_height_px) || 44
}

function openSharedLayoutPanel() {
  if (!canManageSharedLayout.value || !gridPreferenceReady.value) return
  layoutPanelOpen.value = false
  loadSharedLayoutDraft(sharedLayoutData.value)
  sharedLayoutPanelOpen.value = !sharedLayoutPanelOpen.value
}

function toggleSharedColumnVisibility(field, visible) {
  const next = new Set(sharedHiddenColumns.value)
  if (visible) {
    next.delete(field)
  } else {
    const visibleCount = configuredGridFields.value.length - next.size
    if (visibleCount <= 1) return
    next.add(field)
  }
  sharedHiddenColumns.value = [...next]
}

function setSharedColumnWidth(field, value) {
  sharedColumnWidths.value = {
    ...sharedColumnWidths.value,
    [field]: clampColumnWidth(field, value)
  }
}

function moveSharedGridColumn(field, offset) {
  const next = [...sharedOrderedGridFieldNames.value]
  const index = next.indexOf(field)
  const target = index + offset
  if (index < 0 || target < 0 || target >= next.length) return
  ;[next[index], next[target]] = [next[target], next[index]]
  sharedColumnOrder.value = next
}

function setColumnWidth(field, value) {
  columnWidths.value = {
    ...columnWidths.value,
    [field]: clampColumnWidth(field, value)
  }
}

function moveGridColumn(field, offset) {
  const next = [...orderedGridFieldNames.value]
  const index = next.indexOf(field)
  const target = index + offset
  if (index < 0 || target < 0 || target >= next.length) return
  ;[next[index], next[target]] = [next[target], next[index]]
  columnOrder.value = next
}

function startGridColumnDrag(event, column) {
  if (props.reportMode) {
    startReportColumnDrag(event, column)
    return
  }
  draggedGridField.value = column.field
  if (event.dataTransfer) {
    event.dataTransfer.effectAllowed = 'move'
    event.dataTransfer.setData('text/plain', column.field)
  }
}

function dropGridColumn(event, targetColumn) {
  if (props.reportMode) {
    dropReportColumn(event, targetColumn)
    return
  }
  const source = draggedGridField.value ||
    event.dataTransfer?.getData('text/plain')
  draggedGridField.value = null
  if (!source || source === targetColumn.field) return

  const next = [...orderedGridFieldNames.value]
  const sourceIndex = next.indexOf(source)
  const targetIndex = next.indexOf(targetColumn.field)
  if (sourceIndex < 0 || targetIndex < 0) return
  next.splice(sourceIndex, 1)
  next.splice(targetIndex, 0, source)
  columnOrder.value = next
}

function startGridColumnResize(event, column) {
  if (props.reportMode) {
    startReportColumnResize(event, column)
    return
  }
  event.preventDefault()
  activeGridResize.value = {
    field: column.field,
    startX: event.clientX,
    startWidth: Number(column.width_px) ||
      event.currentTarget.parentElement.getBoundingClientRect().width
  }
  window.addEventListener('mousemove', moveGridColumnResize)
  window.addEventListener('mouseup', stopGridColumnResize)
}

function moveGridColumnResize(event) {
  if (!activeGridResize.value) return
  const field = activeGridResize.value.field
  const width = clampColumnWidth(
    field,
    activeGridResize.value.startWidth +
    event.clientX -
    activeGridResize.value.startX
  )
  setColumnWidth(field, width)
}

function stopGridColumnResize() {
  activeGridResize.value = null
  window.removeEventListener('mousemove', moveGridColumnResize)
  window.removeEventListener('mouseup', stopGridColumnResize)
}

async function saveGridLayout() {
  if (!canSaveLayout.value || !gridPreferenceReady.value) return
  try {
    await axios.put('/config/grid_preferences/layout', {
      component_name: componentName.value,
      field_mode: props.config?.field_mode || 'list',
      layout: {
        column_order: orderedGridFieldNames.value,
        column_widths: columnWidths.value,
        hidden_columns: hiddenColumns.value,
        header_height_px: headerHeightPx.value
      }
    })
  } catch (err) {
    console.error('dynamic_dw_grid: failed to save Grid layout', err)
  }
}

async function saveSharedGridLayout() {
  if (!canManageSharedLayout.value || !gridPreferenceReady.value || !componentName.value || !props.pageKey) return
  try {
    await axios.put('/config/grid_preferences/shared_layout', {
      component_name: componentName.value,
      field_mode: props.config?.field_mode || 'list',
      page_key: props.pageKey,
      layout: {
        column_order: sharedOrderedGridFieldNames.value,
        column_widths: sharedColumnWidths.value,
        hidden_columns: sharedHiddenColumns.value,
        header_height_px: sharedHeaderHeightPx.value
      },
      policy: sharedLayoutPolicy.value
    })
    await loadGridPreferences()
    sharedLayoutPanelOpen.value = false
  } catch (err) {
    console.error('dynamic_dw_grid: failed to publish shared Grid layout', err)
  }
}

async function resetSharedGridLayout() {
  if (!canManageSharedLayout.value || !componentName.value || !props.pageKey) return
  try {
    await axios.delete('/config/grid_preferences/shared_layout', {
      params: { page_key: props.pageKey, component_name: componentName.value, field_mode: props.config?.field_mode || 'list' }
    })
    await loadGridPreferences()
    sharedLayoutPanelOpen.value = false
  } catch (err) {
    console.error('dynamic_dw_grid: failed to remove shared Grid layout', err)
  }
}

async function resetGridLayout() {
  if (!canSaveLayout.value || !componentName.value) return
  try {
    await axios.delete('/config/grid_preferences/layout', {
      params: {
        component_name: componentName.value,
        field_mode: props.config?.field_mode || 'list'
      }
    })
    columnOrder.value = []
    columnWidths.value = {}
    hiddenColumns.value = []
    headerHeightPx.value = 44
  } catch (err) {
    console.error('dynamic_dw_grid: failed to reset Grid layout', err)
  }
}



// --------------------------------------------------
// Translations
// --------------------------------------------------
async function loadTranslations() {

  if (!props.config) {
    return
  }

  const keys = [
    ...(props.config.field_order || []),
    'actions',
    'no_data_found',
    'records'
  ]

  const result = {}

  for (const key of keys) {

    result[key] = await translate(
      key,
      lang.value,
      props.config.field_labels_context ||
        'DefaultGrid'
    )
  }

  const [personalization, saveLayout, resetLayout, columnsLabel, headerHeight, showSearch, hideSearch, moveEarlier, moveLater, columnWidth, sharedLayout, sharedLayoutSave, sharedLayoutPolicyLabel, sharedLayoutEnforced, sharedLayoutDefault, sharedLayoutReset, sharedLayoutActiveLabel, sharedLayoutFallback] = await Promise.all([
    translate('pulsar.grid.personalization', lang.value, 'Default'),
    translate('pulsar.grid.saveLayout', lang.value, 'Default'),
    translate('pulsar.grid.resetLayout', lang.value, 'Default'),
    translate('pulsar.grid.columns', lang.value, 'Default'),
    translate('pulsar.grid.headerHeight', lang.value, 'Default'),
    translate('pulsar.grid.showSearch', lang.value, 'Default'),
    translate('pulsar.grid.hideSearch', lang.value, 'Default'),
    translate('pulsar.grid.moveEarlier', lang.value, 'Default'),
    translate('pulsar.grid.moveLater', lang.value, 'Default'),
    translate('pulsar.grid.columnWidth', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayout', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutSave', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutPolicy', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutEnforced', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutDefault', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutReset', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutActive', lang.value, 'Default'),
    translate('pulsar.grid.sharedLayoutFallback', lang.value, 'Default')
  ])

  const waitingForRefresh = await translate(
    'pulsar.grid.waitingForRefresh',
    lang.value,
    'Default'
  )

  Object.assign(result, {
    personalization,
    saveLayout,
    resetLayout,
    columnsLabel,
    headerHeight,
    showSearch,
    hideSearch,
    moveEarlier,
    moveLater,
    columnWidth, sharedLayout, sharedLayoutSave, sharedLayoutPolicyLabel,
    sharedLayoutEnforced, sharedLayoutDefault, sharedLayoutReset,
    sharedLayoutActiveLabel, sharedLayoutFallback,
    waitingForRefresh: waitingForRefresh && waitingForRefresh !== 'pulsar.grid.waitingForRefresh'
      ? waitingForRefresh
      : 'Set your filters and select Refresh to retrieve records.'
  })
  result.fieldMetadataInspector = await translate(
    'pulsar.developer.fieldMetadataInspector',
    lang.value,
    'Default'
  )
  const componentGuidanceLabel = await translate('component_guidance', lang.value, 'DefaultForm')
  result.componentGuidance = componentGuidanceLabel && componentGuidanceLabel !== 'component_guidance'
    ? componentGuidanceLabel
    : (lang.value === 'fa' ? 'راهنمای گرید' : 'Grid Guidance')
  translations.value = result

  const [
    none, asc, desc, forced, selectedTotalLabel, allTotalLabel,
    inlineSave, inlineEditText, inlineCancelText, bulkDelete, bulkConfirm,
    quickEdit, saveChanges, discardChanges, applySelected, shortcutsHelp,
    pendingLabel, shortcutPrefix, refreshLabel, moveColumnLabel, nextRowLabel, discardKeyLabel
  ] = await Promise.all([
    translate('pulsar.grid.sortNone', lang.value, 'Default'),
    translate('pulsar.grid.sortAscending', lang.value, 'Default'),
    translate('pulsar.grid.sortDescending', lang.value, 'Default'),
    translate('pulsar.grid.sortForced', lang.value, 'Default'),
    translate('pulsar.grid.selectedTotal', lang.value, 'Default'),
    translate('pulsar.grid.allTotal', lang.value, 'Default'),
    translate('pulsar.grid.inline_save', lang.value, 'Default'),
    translate('pulsar.grid.edit_cell', lang.value, 'Default'),
    translate('pulsar.grid.cancel_edit', lang.value, 'Default'),
    translate('pulsar.grid.bulk_delete', lang.value, 'Default'),
    translate('pulsar.grid.bulk_delete_confirm', lang.value, 'Default'),
    translate('pulsar.grid.quick_edit', lang.value, 'Default'),
    translate('pulsar.grid.save_changes', lang.value, 'Default'),
    translate('pulsar.grid.discard_changes', lang.value, 'Default'),
    translate('pulsar.grid.apply_selected', lang.value, 'Default'),
    translate('pulsar.grid.shortcuts_help', lang.value, 'Default'),
    translate('pulsar.grid.pending_changes', lang.value, 'Default'),
    translate('pulsar.grid.shortcut_prefix', lang.value, 'Default'),
    translate('pulsar.grid.refresh', lang.value, 'Default'),
    translate('pulsar.grid.move_in_column', lang.value, 'Default'),
    translate('pulsar.grid.next_row', lang.value, 'Default'),
    translate('pulsar.grid.discard_drafts', lang.value, 'Default')
  ])
  inlineSaveLabel.value = inlineSave || 'Save cell'
  inlineEditLabel.value = inlineEditText || 'Edit cell'
  inlineCancelLabel.value = inlineCancelText || 'Cancel'
  bulkDeleteLabel.value = bulkDelete || 'Delete selected'
  bulkDeleteConfirm.value = bulkConfirm || 'Delete the selected records? This action cannot be undone.'
  quickEditLabels.value = {
    quick: quickEdit && quickEdit !== 'pulsar.grid.quick_edit' ? quickEdit : 'Quick edit',
    save: saveChanges && saveChanges !== 'pulsar.grid.save_changes' ? saveChanges : 'Save changes',
    discard: discardChanges && discardChanges !== 'pulsar.grid.discard_changes' ? discardChanges : 'Discard changes',
    apply: applySelected && applySelected !== 'pulsar.grid.apply_selected' ? applySelected : 'Apply to selected rows',
    help: shortcutsHelp && shortcutsHelp !== 'pulsar.grid.shortcuts_help' ? shortcutsHelp : 'Keyboard shortcuts',
    pending: pendingLabel && pendingLabel !== 'pulsar.grid.pending_changes' ? pendingLabel : 'Unsaved',
    shortcutPrefix: shortcutPrefix && shortcutPrefix !== 'pulsar.grid.shortcut_prefix' ? shortcutPrefix : 'Shortcut prefix: Ctrl/⌘ + Alt + G',
    refresh: refreshLabel && refreshLabel !== 'pulsar.grid.refresh' ? refreshLabel : 'Refresh',
    moveColumn: moveColumnLabel && moveColumnLabel !== 'pulsar.grid.move_in_column' ? moveColumnLabel : 'Move in column',
    nextRow: nextRowLabel && nextRowLabel !== 'pulsar.grid.next_row' ? nextRowLabel : 'Next row',
    discardKey: discardKeyLabel && discardKeyLabel !== 'pulsar.grid.discard_drafts' ? discardKeyLabel : 'Discard drafts'
  }

  footerLabels.value = {
    selectedTotal: selectedTotalLabel || 'Selected total',
    allTotal: allTotalLabel || 'All records total'
  }

  sortLabels.value = {
    none: none && none !== 'pulsar.grid.sortNone' ? none : 'No sorting',
    asc: asc && asc !== 'pulsar.grid.sortAscending' ? asc : 'Sort ascending',
    desc: desc && desc !== 'pulsar.grid.sortDescending' ? desc : 'Sort descending',
    forced: forced && forced !== 'pulsar.grid.sortForced' ? forced : 'Forced sorting'
  }
}

watch(
  lang,
  loadTranslations,
  {
    immediate: true
  }
)


// --------------------------------------------------
// Fields
// --------------------------------------------------
function getGridHeaderTitle(col) {
  if (isFieldMetadataInspectorEnabled.value) {
    const meta = props.config?.fields?.[col.field] || {}
    return getDatabaseFieldName(col.field, {
      ...meta,
      schema_name: meta.schema_name || props.baseConfig?.schm_name,
      table_name: meta.table_name || props.baseConfig?.tbl_name
    })
  }

  return col.full_label || col.label
}

const fields = computed(() => {
  if (props.reportMode) {
    return [...props.reportColumns]
      .filter(column => column.is_visible !== false)
      .sort((a, b) => Number(a.display_order || 0) - Number(b.display_order || 0))
      .map(column => {
        const field = column.field_name
        const meta = props.config?.fields?.[field] || {}

        const fullLabel = translations.value[field] || field
        const labelMode = String(column.label_mode || 'FULL').toUpperCase()
        const customLabel = String(column.custom_label || '').trim()
        const labelWords = fullLabel
          .trim()
          .split(/\s+/)
          .filter(Boolean)
          .map(word => word.replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$/gu, ''))
          .filter(Boolean)
        const initials = labelWords.length > 1
          ? labelWords
            .map(word => Array.from(word)[0].toLocaleUpperCase(lang.value))
            .join('.')
          : ''

        return {
          field,
          width_px: clampColumnWidth(
            field,
            column.width_px ?? getColumnSizing(field).defaultWidth
          ),
          min_width_px: getColumnSizing(field).minWidth,
          max_width_px: getColumnSizing(field).maxWidth,
          label: labelMode === 'CUSTOM' && customLabel
            ? customLabel
            : labelMode === 'INITIALS' && initials
              ? initials + '.'
              : fullLabel,
          full_label: fullLabel,
          header_height_px: Number(column.header_height_px) || null,
          type: meta.control_type || meta.type || 'text',
          control_type: meta.control_type || meta.type || 'text',
          content_format: String(meta.content_format || 'TEXT').toUpperCase()
        }
      })
  }

  return orderedGridFieldNames.value
    .filter(field => !hiddenColumns.value.includes(field))
    .map(field => {
      const meta = props.config?.fields?.[field] || {}

      return {
        field,
        width_px: clampColumnWidth(
          field,
          columnWidths.value[field] ?? getColumnSizing(field).defaultWidth
        ),
        min_width_px: getColumnSizing(field).minWidth,
        max_width_px: getColumnSizing(field).maxWidth,
        header_height_px: headerHeightPx.value,
        type: meta.control_type || meta.type || 'text',
        control_type: meta.control_type || meta.type || 'text',
        content_format: String(meta.content_format || 'TEXT').toUpperCase()
      }
    })
})


// --------------------------------------------------
// Grid Aggregation Footer
// --------------------------------------------------
const numericFields = computed(() => {
  return fields.value.filter(col => {
    const metadata = props.config?.fields?.[col.field] || {}
    return metadata.aggregate_enabled === true
  })
})

function sumRows(rows, field) {
  return rows.reduce((total, item) => {
    const value = item?.[field]
    if (value === null || value === undefined || value === '' || typeof value === 'boolean') {
      return total
    }
    const number = Number(value)
    return Number.isFinite(number) ? total + number : total
  }, 0)
}

const selectedRows = computed(() => {
  if (props.reportMode) {
    return props.externalSelectedRows
  }

  const selected = new Set(selectedIdentities.value)
  const visible = new Set(sortedItems.value.map(getRowIdentity))
  return props.items.filter(item =>
    selected.has(getRowIdentity(item)) &&
    visible.has(getRowIdentity(item))
  )
})

watch(
  () => props.selectedRowIdentities,
  identities => {
    if (props.reportMode) {
      selectedIdentities.value = identities.map(String)
    }
  },
  { immediate: true }
)

function formatNumeric(value) {
  if (value === null || value === undefined || value === '') {
    return value
  }

  const number = Number(value)

  if (!Number.isFinite(number)) {
    return value
  }

  return new Intl.NumberFormat(lang.value || undefined, {
    maximumFractionDigits: 20
  }).format(number)
}

function formatAggregate(value) {
  return formatNumeric(Number(value) || 0)
}

function selectedTotal(field) {
  return sumRows(selectedRows.value, field)
}

function allRowsTotal(field) {
  return props.reportMode
    ? Number(props.reportAggregates?.[field] || 0)
    : sumRows(filteredItems.value, field)
}


// --------------------------------------------------
// Value Formatting
// --------------------------------------------------
function formatValue(item, col) {

  const val = item[col.field]

  const meta =
    props.config?.fields?.[col.field] || {}

  if (meta.aggregate_enabled === true) {
    return formatNumeric(val)
  }

  if (isDDLB(meta)) {
    return getLabel(
      col.field,
      val
    )
  }

  if (
    col.type === 'date' &&
    val
  ) {
    return formatDate(val)
  }

  return val
}


// --------------------------------------------------
// Search
// --------------------------------------------------
function onSearch() {
  emit('search', JSON.parse(JSON.stringify(filters.value || {})))
  return filteredItems.value
}


// --------------------------------------------------
// Configuration Changes
// --------------------------------------------------
watch(
  () => props.config,
  () => {
    loadTranslations()
  },
  {
    immediate: true
  }
)


// --------------------------------------------------
// Items Changes
// --------------------------------------------------
watch(
  () => props.items,
  items => {
    const available = new Set(items.map(getRowIdentity).filter(Boolean))
    if (!props.reportMode) {
      selectedIdentities.value = selectedIdentities.value.filter(
        identity => available.has(identity)
      )
    }

    if (!items.includes(selectedRowLocal.value)) {
      selectedRowLocal.value = null
    }

    if (
      !props.reportMode &&
      selectionAnchor.value &&
      !available.has(selectionAnchor.value)
    ) {
      selectionAnchor.value = null
    }

    emitSelectionChange()
  }
)


// --------------------------------------------------
// Lifecycle
// --------------------------------------------------
const draggedReportField = ref(null)
const activeReportResize = ref(null)

function startReportColumnDrag(event, column) {
  if (!props.reportMode) return
  draggedReportField.value = column.field
  if (event.dataTransfer) {
    event.dataTransfer.effectAllowed = 'move'
    event.dataTransfer.setData('text/plain', column.field)
  }
}

function dropReportColumn(event, targetColumn) {
  if (!props.reportMode) return
  const sourceField = draggedReportField.value ||
    event.dataTransfer?.getData('text/plain')
  const targetField = targetColumn.field
  draggedReportField.value = null

  if (!sourceField || sourceField === targetField) return

  const next = [...props.reportColumns]
    .sort((a, b) => Number(a.display_order || 0) - Number(b.display_order || 0))
  const sourceIndex = next.findIndex(item => item.field_name === sourceField)
  const targetIndex = next.findIndex(item => item.field_name === targetField)

  if (sourceIndex < 0 || targetIndex < 0) return

  const [moved] = next.splice(sourceIndex, 1)
  next.splice(targetIndex, 0, moved)

  emit(
    'report-columns-change',
    next.map((item, index) => ({
      ...item,
      display_order: index + 1
    }))
  )
}

function startReportColumnResize(event, column) {
  if (!props.reportMode) return
  event.preventDefault()

  const currentWidth = column.width_px ||
    event.currentTarget.parentElement.getBoundingClientRect().width

  activeReportResize.value = {
    field: column.field,
    startX: event.clientX,
    startWidth: currentWidth
  }

  window.addEventListener('mousemove', moveReportColumnResize)
  window.addEventListener('mouseup', stopReportColumnResize)
}

function moveReportColumnResize(event) {
  if (!activeReportResize.value) return

  const width = clampColumnWidth(
    activeReportResize.value.field,
    activeReportResize.value.startWidth +
    event.clientX -
    activeReportResize.value.startX
  )

  emit(
    'report-columns-change',
    props.reportColumns.map((item, index) => ({
      ...item,
      display_order: item.display_order || index + 1,
      width_px: item.field_name === activeReportResize.value.field
        ? width
        : item.width_px
    }))
  )
}

function stopReportColumnResize() {
  activeReportResize.value = null
  window.removeEventListener('mousemove', moveReportColumnResize)
  window.removeEventListener('mouseup', stopReportColumnResize)
}

function getRendererColumns() {
  return orderedGridFieldNames.value
    .filter(field => !hiddenColumns.value.includes(field))
    .map(field => ({
      field,
      label: translations.value[field] || field
    }))
}

defineExpose({
  getRendererColumns
})

onBeforeUnmount(() => {
  stopDomainOptionScopes()
  stopReportColumnResize()
  stopGridColumnResize()
  flushGridRuntimeStateSave()
  clearTimeout(runtimeStateSaveTimer)
})

</script>


<template>
  <div
    ref="gridRoot"
    tabindex="0"
    :class="{ dark: darkMode }"
    :dir="isRtl ? 'rtl' : 'ltr'"
    class="flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden"
  >

    <div v-if="!props.reportMode" class="shrink-0">
      <dynamic_dw_search
        v-show="searchPanelOpen"
        v-if="!props.reportMode"
        :config="props.config"
        :base-config="props.baseConfig"
        v-model:filters="filters"
        :auto-retrieve="props.autoRetrieve"
        :auto-retrieve-ready="gridPreferenceReady"
        @update:auto-retrieve="emit('update:auto-retrieve', $event)"
        @search="onSearch"
      />
    </div>

    <div
      class="pulsar-surface relative flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden"
      style="
        border-color: var(--pulsar-level-border);
        background-color: var(--pulsar-level-surface);
      "
    >

      <div
        class="flex shrink-0 items-center justify-between border-b px-3 py-2.5"
        style="border-color:var(--pulsar-level-border)"
      >

        <div class="flex items-center gap-2">

          <span
            class="h-2 w-2 rounded-full"
            style="background:var(--pulsar-level-accent)"
          ></span>

          <span
            class="text-xs font-semibold text-label"
          >
            {{
              props.config?.title ||
              'Records'
            }}
          </span>
          <button
            v-if="hasComponentGuidance"
            type="button"
            class="inline-flex h-7 w-7 items-center justify-center rounded-full border border-primary/40 bg-primary/5 text-sm font-semibold text-primary shadow-sm transition hover:bg-primary/15 focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
            :title="componentGuidanceExpanded ? (lang === 'fa' ? 'بستن راهنمای گرید' : 'Hide Grid guidance') : (translations.componentGuidance || 'Grid Guidance')"
            :aria-label="componentGuidanceExpanded ? (lang === 'fa' ? 'بستن راهنمای گرید' : 'Hide Grid guidance') : (translations.componentGuidance || 'Grid Guidance')"
            :aria-expanded="componentGuidanceExpanded"
            @click="componentGuidanceExpanded = !componentGuidanceExpanded"
          >{{ componentGuidanceExpanded ? '−' : '+' }}</button>

        </div>

        <div class="flex items-center gap-1.5">
          <button
            v-if="canInspectFieldMetadata"
            type="button"
            class="pulsar-action relative inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border p-0 transition-colors"
            :class="isFieldMetadataInspectorEnabled
              ? 'border-primary bg-primary/15 text-primary ring-1 ring-primary/30'
              : 'border-transparent text-muted hover:border-border hover:bg-hover hover:text-label'"
            :title="translations.fieldMetadataInspector || 'Show database field names'"
            :aria-label="translations.fieldMetadataInspector || 'Show database field names'"
            :aria-pressed="isFieldMetadataInspectorEnabled"
            @click="toggleFieldMetadataInspector"
          >
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" class="h-6 w-6" aria-hidden="true">
              <ellipse cx="12" cy="4.5" rx="10" ry="3" />
              <path d="M2 4.5v15c0 1.66 4.48 3 10 3s10-1.34 10-3v-15M2 12c0 1.66 4.48 3 10 3s10-1.34 10-3" />
            </svg>
          </button>
          <span class="text-[11px] text-muted">
            {{ filteredItems.length }}
            {{ translations.records || 'records' }}
          </span>
          <button
            v-if="!props.reportMode && props.canBulkDelete && selectedIdentities.length > 0"
            type="button"
            class="pulsar-action h-10 min-h-10 px-2 text-xs disabled:opacity-50"
            :disabled="bulkDeleting"
            :title="bulkDeleteLabel"
            @click="deleteSelectedRows"
          >
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-6 w-6" aria-hidden="true">
              <path d="M4 7h16M9 7V4h6v3M7 7l1 13h8l1-13M10 11v5M14 11v5" />
            </svg>
            <span>{{ bulkDeleteLabel }} ({{ selectedIdentities.length }})</span>
          </button>

          <template v-if="!props.reportMode">
            <template v-if="props.canInlineEdit">
              <button
                type="button"
                class="pulsar-action relative inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border p-0 transition-colors"
                :class="quickEditMode
                  ? 'border-primary bg-primary/15 text-primary ring-1 ring-primary/40 shadow-sm'
                  : 'border-transparent text-muted hover:border-border hover:bg-hover hover:text-label'"
                :title="quickEditLabels.quick"
                :aria-label="quickEditLabels.quick"
                :aria-pressed="quickEditMode"
                @click="quickEditMode = !quickEditMode"
              >
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-hidden="true">
                  <path d="M4 5h16M4 12h16M4 19h16M8 3v4M16 10v4M10 17v4" />
                </svg>
              </button>
              <button
                v-if="Object.keys(pendingGridChanges).length"
                type="button"
                class="pulsar-action relative inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-emerald-500/40 bg-emerald-500/10 p-0 text-emerald-600 transition-colors hover:bg-emerald-500/20 dark:text-emerald-400"
                :disabled="bulkUpdating"
                :title="quickEditLabels.save"
                :aria-label="quickEditLabels.save"
                @click="saveGridChanges"
              >
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-6 w-6" aria-hidden="true">
                  <path d="M5 3h12l4 4v14H3V3h2Z" />
                  <path d="M7 3v6h10V3M7 21v-8h10v8" />
                  <path d="m9 16 2 2 4-4" />
                </svg>
                <span class="absolute -right-1 -top-1 min-w-4 rounded-full bg-emerald-600 px-1 text-[9px] font-bold leading-4 text-white">{{ Object.keys(pendingGridChanges).length }}</span>
              </button>
              <button
                v-if="Object.keys(pendingGridChanges).length"
                type="button"
                class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-muted transition-colors hover:border-border hover:bg-hover hover:text-label"
                :title="quickEditLabels.discard"
                :aria-label="quickEditLabels.discard"
                @click="discardGridChanges"
              >
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-6 w-6" aria-hidden="true">
                  <path d="m6 6 12 12M18 6 6 18" />
                </svg>
              </button>
              <button
                v-if="selectedIdentities.length && activeQuickCell"
                type="button"
                class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-muted transition-colors hover:border-border hover:bg-hover hover:text-label"
                :title="quickEditLabels.apply"
                :aria-label="quickEditLabels.apply"
                @click="applyActiveValueToSelectedRows"
              >
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-6 w-6" aria-hidden="true">
                  <path d="M5 12h14M13 6l6 6-6 6" />
                </svg>
              </button>
            </template>
            <button
              type="button"
              class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-muted transition-colors hover:border-border hover:bg-hover hover:text-label"
              :title="quickEditLabels.help"
              :aria-label="quickEditLabels.help"
              @click="shortcutHelpOpen = !shortcutHelpOpen"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-hidden="true">
                <circle cx="12" cy="12" r="9" />
                <path d="M9.6 9a2.5 2.5 0 1 1 4.1 1.9c-1.1.9-1.7 1.3-1.7 2.6M12 17h.01" />
              </svg>
            </button>
            <button
              type="button"
              class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-muted transition-colors hover:border-border hover:bg-hover hover:text-label"
              :title="quickEditLabels.refresh"
              :aria-label="quickEditLabels.refresh"
              @click="refreshGrid"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-hidden="true">
                <path d="M20 7v5h-5M4 17v-5h5" />
                <path d="M5.5 9A7 7 0 0 1 18 6l2 6M4 12l2 6a7 7 0 0 0 12.5-3" />
              </svg>
            </button>
            <button
              type="button"
              class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-muted transition-colors hover:border-border hover:bg-hover hover:text-label"
              :title="searchPanelOpen ? translations.hideSearch : translations.showSearch"
              :aria-label="searchPanelOpen ? translations.hideSearch : translations.showSearch"
              @click="searchPanelOpen = !searchPanelOpen"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-hidden="true">
                <circle cx="10.8" cy="10.8" r="6.8" />
                <path d="m16 16 5 5" />
              </svg>
            </button>
            <button
              type="button"
              class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-muted transition-colors hover:border-border hover:bg-hover hover:text-label"
              :title="translations.personalization || translations.columnsLabel"
              :aria-label="translations.personalization || translations.columnsLabel"
              @click="layoutPanelOpen = !layoutPanelOpen; sharedLayoutPanelOpen = false"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-hidden="true">
                <path d="M4 6h16M4 12h16M4 18h16" />
                <path d="M8 4v4M15 10v4M10 16v4" />
              </svg>
            </button>
            <button
              v-if="canManageSharedLayout"
              type="button"
              class="pulsar-action inline-flex h-11 w-11 min-h-11 shrink-0 items-center justify-center rounded-lg border border-amber-400/60 bg-amber-400/10 p-0 text-amber-600 shadow-sm transition hover:bg-amber-400/20 dark:text-amber-300"
              :disabled="!gridPreferenceReady"
              :title="translations.sharedLayout"
              :aria-label="translations.sharedLayout"
              @click="openSharedLayoutPanel"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" class="h-7 w-7" aria-hidden="true">
                <path d="M12 3 19 6v5c0 4.7-2.8 8-7 10-4.2-2-7-5.3-7-10V6l7-3Z" />
                <path d="M8.5 12h7M12 8.5v7" />
              </svg>
            </button>
            <button
              v-if="canSaveLayout"
              type="button"
              class="pulsar-action inline-flex h-10 w-10 min-h-10 shrink-0 items-center justify-center rounded-md border border-transparent p-0 text-primary transition-colors hover:border-primary/30 hover:bg-primary/10"
              :disabled="!gridPreferenceReady"
              :title="translations.saveLayout"
              :aria-label="translations.saveLayout"
              @click="saveGridLayout"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-6 w-6" aria-hidden="true">
                <path d="M5 3h12l4 4v14H3V3h2Z" />
                <path d="M7 3v6h10V3M7 21v-8h10v8" />
              </svg>
            </button>
          </template>
        </div>

      </div>

      <div v-if="shortcutHelpOpen" class="absolute right-3 top-14 z-30 w-64 rounded-lg border p-3 shadow-xl" style="border-color:var(--pulsar-level-border);background:var(--pulsar-level-surface)">
        <div class="mb-2 flex items-center justify-between">
          <span class="text-xs font-semibold text-label">{{ quickEditLabels.help }}</span>
          <button type="button" class="text-muted" aria-label="Close shortcuts" @click="shortcutHelpOpen = false">×</button>
        </div>
        <p class="mb-2 text-[10px] text-muted">Shortcuts are active only while a Quick Edit cell is focused. Browser-reserved shortcuts are intentionally not overridden.</p>
        <div class="grid grid-cols-2 gap-x-3 gap-y-1 text-[10px] text-label">
          <span>↑ / ↓</span><span>{{ quickEditLabels.moveColumn }}</span>
          <span>Tab</span><span>Next editable cell</span>
          <span>Shift + Tab</span><span>Previous editable cell</span>
          <span>Enter</span><span>{{ quickEditLabels.nextRow }}</span>
          <span>Esc</span><span>Cancel current cell edit</span>
        </div>
        <p class="mt-2 text-[10px] text-muted">Save, apply to selected rows, discard all and refresh remain available through the toolbar icons.</p>
      </div>

      <div
        v-if="!props.reportMode && layoutPanelOpen"
        class="grid grid-cols-1 gap-3 border-b p-3 md:grid-cols-[minmax(0,1fr)_minmax(0,2fr)]"
        style="border-color:var(--pulsar-level-border)"
      >
        <div class="flex flex-col gap-2">
          <span class="text-xs font-semibold text-label">{{ translations.columnsLabel }}</span>
          <label class="text-xs font-semibold text-label">
            {{ translations.headerHeight }}: {{ headerHeightPx }}px
          </label>
          <input v-model.number="headerHeightPx" type="range" min="28" max="120" step="2" />
          <button
            v-if="canSaveLayout"
            type="button"
            class="pulsar-action h-8 min-h-8 px-2 text-xs"
            @click="resetGridLayout"
          >
            {{ translations.resetLayout }}
          </button>
        </div>
        <div class="grid max-h-48 grid-cols-1 gap-2 overflow-y-auto sm:grid-cols-2">
          <div
            v-for="(column, columnIndex) in allGridFields"
            :key="column.field"
            class="flex min-w-0 items-center gap-2 rounded border p-2"
            style="border-color:var(--pulsar-level-border)"
          >
            <input
              type="checkbox"
              :checked="!hiddenColumns.includes(column.field)"
              :aria-label="column.label"
              @change="toggleColumnVisibility(column.field, $event.target.checked)"
            />
            <span class="min-w-0 flex-1 truncate text-xs" :title="column.label">{{ column.label }}</span>
            <button type="button" class="text-muted disabled:opacity-30" :disabled="columnIndex === 0" @click="moveGridColumn(column.field, -1)"  :aria-label="translations.moveEarlier">↑</button>
            <button type="button" class="text-muted disabled:opacity-30" :disabled="columnIndex === allGridFields.length - 1" @click="moveGridColumn(column.field, 1)"  :aria-label="translations.moveLater">↓</button>
            <input
              type="range"
              :min="column.min_width_px"
              :max="column.max_width_px"
              step="4"
              :value="column.width_px"
              :aria-label="translations.columnWidth + ' ' + column.label"
              class="w-20"
              @input="setColumnWidth(column.field, $event.target.value)"
            />
          </div>
        </div>
      </div>


      <div
        v-if="!props.reportMode && sharedLayoutPanelOpen"
        class="grid grid-cols-1 gap-3 border-b border-amber-400/50 bg-amber-50/60 p-3 dark:bg-amber-950/20 md:grid-cols-[minmax(0,1fr)_minmax(0,2fr)]"
        style="border-color:rgba(245,158,11,.45)"
      >
        <div class="flex flex-col gap-2">
          <div class="flex items-center gap-2">
            <span class="inline-flex h-7 w-7 items-center justify-center rounded-md border border-amber-400/60 bg-amber-400/15 text-amber-700 dark:text-amber-300">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-5 w-5" aria-hidden="true">
                <path d="M12 3 19 6v5c0 4.7-2.8 8-7 10-4.2-2-7-5.3-7-10V6l7-3Z" />
                <path d="M8.5 12h7M12 8.5v7" />
              </svg>
            </span>
            <span class="text-xs font-bold text-amber-800 dark:text-amber-300">{{ translations.sharedLayout }}</span>
          </div>
          <span v-if="sharedLayoutExists" class="text-[10px] text-amber-800/80 dark:text-amber-200/80">{{ sharedLayoutActive ? translations.sharedLayoutActiveLabel : translations.sharedLayoutFallback }}</span>
          <label class="text-[11px] font-semibold text-amber-800 dark:text-amber-200">{{ translations.sharedLayoutPolicyLabel }}</label>
          <select v-model="sharedLayoutPolicy" class="h-8 w-full rounded-md border border-amber-400/50 bg-white px-2 text-xs text-amber-950 dark:bg-amber-950/40 dark:text-amber-100">
            <option value="DEFAULT">{{ translations.sharedLayoutDefault }}</option>
            <option value="ENFORCED">{{ translations.sharedLayoutEnforced }}</option>
          </select>
          <label class="text-xs font-semibold text-amber-800 dark:text-amber-200">{{ translations.headerHeight }}: {{ sharedHeaderHeightPx }}px</label>
          <input v-model.number="sharedHeaderHeightPx" type="range" min="28" max="120" step="2" class="accent-amber-600" />
          <button type="button" class="h-9 min-h-9 w-full rounded-md border border-amber-600 bg-amber-600 px-2 text-xs font-semibold text-white transition hover:bg-amber-700" @click="saveSharedGridLayout">{{ translations.sharedLayoutSave }}</button>
          <button v-if="sharedLayoutExists" type="button" class="h-8 min-h-8 w-full rounded-md border border-amber-500/50 px-2 text-xs text-amber-800 transition hover:bg-amber-100 dark:text-amber-200 dark:hover:bg-amber-900/30" @click="resetSharedGridLayout">{{ translations.sharedLayoutReset }}</button>
        </div>
        <div class="grid max-h-56 grid-cols-1 gap-2 overflow-y-auto sm:grid-cols-2">
          <div
            v-for="(column, columnIndex) in sharedAllGridFields"
            :key="'shared-' + column.field"
            class="flex min-w-0 items-center gap-2 rounded-md border border-amber-400/40 bg-white/70 p-2 dark:bg-amber-950/20"
          >
            <input
              type="checkbox"
              :checked="!sharedHiddenColumns.includes(column.field)"
              :aria-label="column.label"
              class="accent-amber-600"
              @change="toggleSharedColumnVisibility(column.field, $event.target.checked)"
            />
            <span class="min-w-0 flex-1 truncate text-xs text-amber-950 dark:text-amber-100" :title="column.label">{{ column.label }}</span>
            <button type="button" class="text-amber-700 disabled:opacity-30 dark:text-amber-300" :disabled="columnIndex === 0" @click="moveSharedGridColumn(column.field, -1)" :aria-label="translations.moveEarlier">↑</button>
            <button type="button" class="text-amber-700 disabled:opacity-30 dark:text-amber-300" :disabled="columnIndex === sharedAllGridFields.length - 1" @click="moveSharedGridColumn(column.field, 1)" :aria-label="translations.moveLater">↓</button>
            <input
              type="range"
              :min="column.min_width_px"
              :max="column.max_width_px"
              step="4"
              :value="column.width_px"
              :aria-label="translations.columnWidth + ' ' + column.label"
              class="w-20 accent-amber-600"
              @input="setSharedColumnWidth(column.field, $event.target.value)"
            />
          </div>
        </div>
      </div>

      <section
        v-if="hasComponentGuidance && componentGuidanceExpanded"
        class="shrink-0 border-b px-4 py-3"
        style="border-color:var(--pulsar-level-border);background:color-mix(in srgb,var(--pulsar-level-accent) 7%,var(--pulsar-level-surface))"
        :dir="isRtl ? 'rtl' : 'ltr'"
        aria-live="polite"
      >
        <div class="mb-2 flex items-center gap-2 text-xs font-bold tracking-wide text-primary">
          <span class="inline-flex h-6 w-6 items-center justify-center rounded-full bg-primary/15">ⓘ</span>
          <span>{{ translations.componentGuidance || 'Grid Guidance' }}</span>
        </div>
        <div class="component-guidance-content max-w-none break-words text-sm leading-6 text-label" v-html="renderComponentGuidance(componentGuidanceContent)"></div>
      </section>

      <div v-if="inlineError" class="shrink-0 border-b px-3 py-2 text-xs text-red-600" style="border-color:var(--pulsar-level-border)" role="alert">
        {{ inlineError }}
      </div>

      <div
        class="min-h-0 min-w-0 flex-1 overflow-y-auto overflow-x-auto overscroll-contain pb-2.5"
      >

        <table
          class="min-w-full w-max table-fixed border-collapse text-xs text-input"
          style="width: max-content; min-width: 100%; table-layout: fixed;"
        >
          <colgroup>
            <col style="width: 2.5rem;" />
            <col
              v-for="col in fields"
              :key="col.field"
              :style="{ width: col.width_px + 'px' }"
            />
          </colgroup>

          <thead
            class="pulsar-grid-header sticky top-0 z-10 text-label"
          >

            <tr>

              <th
                class="w-10 border-b px-3 py-2.5 text-left font-semibold"
                style="border-color:var(--pulsar-level-border)"
              >
                #
              </th>

              <th
                v-for="col in fields"
                :key="col.field"
                 :draggable="true"
                @dragstart="startGridColumnDrag($event, col)"
                @dragover.prevent
                @drop="dropGridColumn($event, col)"
                class="relative overflow-hidden whitespace-normal break-words border-b border-l px-3 py-2.5 text-left font-semibold"
                :title="getGridHeaderTitle(col)"
                :style="{
                  borderColor: 'var(--pulsar-level-border)',
                  width: col.width_px + 'px',
                  minWidth: col.min_width_px + 'px',
                  maxWidth: col.max_width_px + 'px',
                  height: col.header_height_px ? col.header_height_px + 'px' : (!props.reportMode ? headerHeightPx + 'px' : undefined),
                  minHeight: col.header_height_px ? col.header_height_px + 'px' : (!props.reportMode ? headerHeightPx + 'px' : undefined),
                  overflowWrap: 'anywhere',
                  lineHeight: '1.25'
                }"
              >
                <span class="inline-flex items-center gap-1.5">
                  <span v-if="props.reportMode" class="cursor-grab text-muted" aria-hidden="true">⠿</span>
                  <span>{{ props.reportMode ? col.label : (translations[col.field] || col.field) }}</span>
                  <button
                    v-if="!props.reportMode && isSortEnabled(col.field)"
                    type="button"
                    :disabled="!sortPreferenceReady || isForcedSort(col.field)"
                    class="inline-flex h-5 w-5 items-center justify-center rounded transition focus-visible:outline focus-visible:outline-1 disabled:cursor-not-allowed disabled:opacity-100"
                    :class="isForcedSort(col.field)
                      ? 'text-amber-500 cursor-not-allowed'
                      : getSortDirection(col.field) !== 'none'
                        ? 'text-primary hover:bg-hover'
                        : 'text-muted hover:bg-hover hover:text-primary'"
                    :aria-label="getSortLabel(col.field)"
                    :title="getSortLabel(col.field)"
                    @click.stop="cycleSort(col.field)"
                  >
                    <span
                      v-if="getSortDirection(col.field) === 'asc'"
                      class="text-sm font-bold leading-none"
                    >↑</span>
                    <span
                      v-else-if="getSortDirection(col.field) === 'desc'"
                      class="text-sm font-bold leading-none"
                    >↓</span>
                    <span
                      v-else
                      class="text-sm leading-none"
                    >↕</span>
                    <span
                      v-if="getSortPriority(col.field) > 0"
                      class="ml-0.5 text-[8px] leading-none"
                    >{{ getSortPriority(col.field) }}</span>
                  </button>
                </span>
                <span
                  class="absolute right-0 top-0 h-full w-1.5 cursor-col-resize hover:bg-primary/30"
                  @mousedown.stop="startGridColumnResize($event, col)"
                  aria-hidden="true"
                ></span>
              </th>

            </tr>

          </thead>


          <tbody>

            <tr
              v-for="(
                item, index
              ) in sortedItems"
              :key="getRowIdentity(item) || index"
              @click="selectRow(item, $event)"
              :class="
                isRowSelected(item)
                  ? 'pulsar-row-selected'
                  : 'pulsar-row'
              "
              class="group cursor-pointer border-b last:border-b-0 transition-colors"
              style="border-color:var(--pulsar-level-border)"
            >

              <td
                class="px-2 py-2.5 text-muted tabular-nums"
              >
                <div class="flex items-center justify-center gap-1">
                  <span>{{ index + 1 }}</span>
                  <button
                    v-if="String(item?.c_sb_element_type || '').toUpperCase() === 'DIAGRAM'"
                    type="button"
                    class="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-primary transition hover:bg-hover focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
                    title="Open Colony Activity Designer"
                    aria-label="Open Colony Activity Designer"
                    @click.stop="emit('open-activity-designer', item)"
                  >
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4" aria-hidden="true">
                      <rect x="3" y="3" width="7" height="7" rx="1" />
                      <rect x="14" y="14" width="7" height="7" rx="1" />
                      <path d="M14 3h7v7h-7zM10 6.5h4M17.5 10v4M7 10v7h7" />
                    </svg>
                  </button>
                  <button
                    v-if="String(item?.c_sb_element_type || '').toUpperCase() === 'DIAGRAM'"
                    type="button"
                    class="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-emerald-600 transition hover:bg-hover focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary dark:text-emerald-400"
                    title="Open Condition Table"
                    aria-label="Open Condition Table"
                    @click.stop="emit('open-condition-table', item)"
                  >
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4" aria-hidden="true">
                      <path d="M4 5.5h16M4 12h16M4 18.5h16" />
                      <circle cx="8" cy="5.5" r="1.5" fill="currentColor" />
                      <circle cx="15" cy="12" r="1.5" fill="currentColor" />
                      <circle cx="11" cy="18.5" r="1.5" fill="currentColor" />
                    </svg>
                  </button>
                </div>
              </td>

              <td
                v-for="col in fields"
                :key="col.field"
                @dblclick.stop="
                  openExpandedField(
                    item,
                    col
                  )
                "
                class="overflow-hidden border-l px-3 py-2.5"
                :style="{
                  borderColor: 'var(--pulsar-level-border)',
                  maxWidth: col.width_px + 'px'
                }"
              >
                <div v-if="quickEditMode && canEditColumn(col)" class="flex min-w-0 items-center gap-1" @click.stop>
                  <select
                    v-if="isDDLB(props.config?.fields?.[col.field])"
                    class="min-w-0 w-full border-0 border-b border-transparent bg-transparent px-0 py-0.5 text-xs focus:border-primary focus:outline-none"
                    :value="getQuickCellValue(item, col)"
                    :data-grid-row-index="index"
                    :data-grid-col-index="fields.findIndex(field => field.field === col.field)"
                    @focus="activeQuickCell = { identity: getRowIdentity(item), field: col.field }"
                    @change="setQuickCellValue(item, col, $event.target.value)"
                    @keydown="handleQuickCellKeydown($event, index, fields.findIndex(field => field.field === col.field))"
                  >
                    <option v-for="option in (domainOptionsMap[col.field] || [])" :key="String(option.value)" :value="option.value">{{ option.label }}</option>
                  </select>
                  <input
                    v-else-if="['boolean','checkbox'].includes(String(props.config?.fields?.[col.field]?.control_type || '').toLowerCase())"
                    type="checkbox"
                    class="h-3 w-3"
                    :checked="getQuickCellValue(item, col) === true"
                    :data-grid-row-index="index"
                    :data-grid-col-index="fields.findIndex(field => field.field === col.field)"
                    @focus="activeQuickCell = { identity: getRowIdentity(item), field: col.field }"
                    @change="setQuickCellValue(item, col, $event.target.checked)"
                    @keydown="handleQuickCellKeydown($event, index, fields.findIndex(field => field.field === col.field))"
                  />
                  <input
                    v-else
                    class="min-w-0 w-full border-0 border-b border-transparent bg-transparent px-0 py-0.5 text-xs focus:border-primary focus:outline-none"
                    :type="['number','numeric','integer','decimal'].includes(String(props.config?.fields?.[col.field]?.control_type || '').toLowerCase()) ? 'number' : String(props.config?.fields?.[col.field]?.control_type || '').toLowerCase() === 'date' ? 'date' : 'text'"
                    :value="getQuickCellValue(item, col)"
                    :data-grid-row-index="index"
                    :data-grid-col-index="fields.findIndex(field => field.field === col.field)"
                    @focus="activeQuickCell = { identity: getRowIdentity(item), field: col.field }"
                    @input="setQuickCellValue(item, col, $event.target.value)"
                    @keydown="handleQuickCellKeydown($event, index, fields.findIndex(field => field.field === col.field))"
                  />
                  <span v-if="isQuickCellPending(item, col)" class="h-1.5 w-1.5 shrink-0 rounded-full bg-amber-500" title="Unsaved change"></span>
                </div>
                <div v-else-if="isEditingCell(item, col)" class="flex min-w-0 items-center gap-1" @click.stop>
                  <select
                    v-if="isDDLB(props.config?.fields?.[col.field])"
                    class="min-w-0 w-full rounded border border-border bg-panel px-1.5 py-1 text-xs"
                    :value="inlineEdit.value"
                    @change="updateInlineValue($event.target.value)"
                  >
                    <option v-for="option in (domainOptionsMap[col.field] || [])" :key="String(option.value)" :value="option.value">
                      {{ option.label }}
                    </option>
                  </select>
                  <input
                    v-else-if="['boolean','checkbox'].includes(String(props.config?.fields?.[col.field]?.control_type || '').toLowerCase())"
                    type="checkbox"
                    :checked="inlineEdit.value === true"
                    @change="updateInlineValue($event.target.checked)"
                  />
                  <input
                    v-else
                    class="min-w-0 w-full rounded border border-border bg-panel px-1.5 py-1 text-xs"
                    :type="['number','numeric','integer','decimal'].includes(String(props.config?.fields?.[col.field]?.control_type || '').toLowerCase()) ? 'number' : String(props.config?.fields?.[col.field]?.control_type || '').toLowerCase() === 'date' ? 'date' : 'text'"
                    :value="inlineEdit.value"
                    @input="updateInlineValue($event.target.value)"
                    @keydown.enter.prevent="saveInlineEdit(item, col)"
                    @keydown.esc.prevent="cancelInlineEdit"
                  />
                  <button
                    type="button"
                    class="inline-flex h-6 w-6 shrink-0 items-center justify-center rounded text-primary hover:bg-hover disabled:opacity-40"
                    :disabled="inlineSaving"
                    :title="inlineSaveLabel"
                    :aria-label="inlineSaveLabel"
                    @click.stop="saveInlineEdit(item, col)"
                  >
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-4 w-4" aria-hidden="true">
                      <path d="M5 3h12l4 4v14H3V3h2Z" />
                      <path d="M7 3v6h10V3M7 21v-8h10v8" />
                    </svg>
                  </button>
                  <button type="button" class="text-muted hover:text-label" @click.stop="cancelInlineEdit" :aria-label="inlineCancelLabel" :title="inlineCancelLabel">×</button>
                </div>
                <div v-else class="flex min-w-0 items-center gap-1">
                  <span
                    class="block min-w-0 flex-1 overflow-hidden text-ellipsis whitespace-nowrap"
                    :title="String(formatValue(item, col) ?? '')"
                  >
                    {{ formatValue(item, col) }}
                  </span>
                  <button
                    v-if="canEditColumn(col)"
                    type="button"
                    class="inline-flex h-6 w-6 shrink-0 items-center justify-center rounded text-muted opacity-0 transition hover:bg-hover hover:text-primary group-hover:opacity-100 focus:opacity-100"
                    :title="inlineEditLabel"
                    :aria-label="inlineEditLabel"
                    @click.stop="startInlineEdit(item, col)"
                  >
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-3.5 w-3.5" aria-hidden="true">
                      <path d="m16 3 5 5L8 21H3v-5L16 3Z" />
                      <path d="m14 5 5 5" />
                    </svg>
                  </button>
                </div>
              </td>

            </tr>


            <tr
              v-if="filteredItems.length === 0"
            >

              <td
                :colspan="fields.length + 1"
                class="px-4 py-12 text-center text-sm text-empty"
              >
                {{
                  !props.hasRetrieved && !props.autoRetrieve
                    ? (translations.waitingForRefresh || 'Set your filters and select Refresh to retrieve records.')
                    : (translations.no_data_found || 'No data found')
                }}
              </td>

            </tr>

          </tbody>

          <tfoot class="pulsar-grid-footer sticky bottom-0 z-20 text-xs font-semibold">
            <tr class="pulsar-grid-footer-selected">
              <td class="whitespace-nowrap px-3 py-2 text-label">
                {{ footerLabels.selectedTotal }} ({{ selectedRows.length }})
              </td>
              <td
                v-for="col in fields"
                :key="'selected-' + col.field"
                class="overflow-hidden whitespace-nowrap border-l px-3 py-2 text-right tabular-nums text-label"
                style="border-color:var(--pulsar-level-border)"
              >
                {{ numericFields.some(item => item.field === col.field)
                  ? formatAggregate(selectedTotal(col.field))
                  : '' }}
              </td>
            </tr>
            <tr class="pulsar-grid-footer-all">
              <td class="whitespace-nowrap px-3 py-2 text-label">
                {{ footerLabels.allTotal }}
              </td>
              <td
                v-for="col in fields"
                :key="'all-' + col.field"
                class="overflow-hidden whitespace-nowrap border-l px-3 py-2 text-right tabular-nums text-label"
                style="border-color:var(--pulsar-level-border)"
              >
                {{ numericFields.some(item => item.field === col.field)
                  ? formatAggregate(allRowsTotal(col.field))
                  : '' }}
              </td>
            </tr>
          </tfoot>

        </table>

      </div>

    </div>


    <!-- Universal Expanded Field Viewer -->
    <field_expander
      :open="expandedField.open"
      :modelValue="expandedField.value"
      :label="expandedField.label"
      :mode="props.mode"
      :content-format="expandedField.contentFormat"
      :is-rtl="expandedField.isRtl"
      @update:open="
        value => {
          if (!value) {
            closeExpandedField()
          }
        }
      "
      @close="closeExpandedField"
    />

  </div>
</template>


<style scoped>
.component-guidance-content :deep(h1),
.component-guidance-content :deep(h2),
.component-guidance-content :deep(h3) {
  margin: 0.75rem 0 0.35rem;
  font-weight: 700;
}
.component-guidance-content :deep(p) { margin: 0.35rem 0; }
.component-guidance-content :deep(ol),
.component-guidance-content :deep(ul) {
  margin: 0.4rem 0;
  padding-inline-start: 1.5rem;
  list-style: revert;
}
.component-guidance-content :deep(table) {
  width: 100%;
  border-collapse: collapse;
  margin: 0.5rem 0;
}
.component-guidance-content :deep(th),
.component-guidance-content :deep(td) {
  border: 1px solid var(--border);
  padding: 0.35rem 0.5rem;
  text-align: start;
}
.component-guidance-content :deep(blockquote) {
  border-inline-start: 3px solid var(--primary);
  padding-inline-start: 0.75rem;
  opacity: 0.9;
}

.pulsar-grid-header {
  background:
    linear-gradient(
      to bottom,
      var(--pulsar-level-border),
      var(--pulsar-level-surface)
    );

  box-shadow:
    0 2px 5px
    color-mix(
      in srgb,
      var(--pulsar-level-border) 65%,
      transparent
    );
}

.pulsar-grid-header th {
  background:
    linear-gradient(
      to bottom,
      var(--pulsar-level-border),
      var(--pulsar-level-surface)
    );

  color: var(--pulsar-level-text);
  font-weight: 700;
  letter-spacing: 0.01em;
  border-bottom-width: 2px;
}

.pulsar-grid-header th:first-child {
  color: var(--pulsar-level-muted);
}

.pulsar-grid-header th:not(:first-child) {
  border-left-color: var(--pulsar-level-border);
}

.pulsar-row:hover {
  background-color: var(--pulsar-level-hover);
}

.pulsar-row-selected {
  background-color: var(--pulsar-level-accent-soft);
  box-shadow:
    inset 3px 0 0
    var(--pulsar-level-accent);
}

.pulsar-grid-footer td {
  border-top: 1px solid var(--pulsar-level-border);
  border-left: 1px solid var(--pulsar-level-border);
  color: var(--pulsar-level-text);
  font-weight: 700;
}

.pulsar-grid-footer td:first-child {
  border-left: 0;
  text-align: start;
}

.pulsar-grid-footer-selected td {
  background-color: color-mix(
    in srgb,
    var(--pulsar-level-accent) 9%,
    var(--pulsar-level-surface)
  );
}

.pulsar-grid-footer-all td {
  background-color: color-mix(
    in srgb,
    var(--pulsar-level-accent) 16%,
    var(--pulsar-level-surface)
  );
  border-top-width: 2px;
}

.pulsar-grid-footer-selected td:not(:first-child),
.pulsar-grid-footer-all td:not(:first-child) {
  text-align: end;
  font-variant-numeric: tabular-nums;
}

[dir='rtl'] .pulsar-row-selected {
  box-shadow:
    inset -3px 0 0
    var(--pulsar-level-accent);
}
</style>


<!--
Important Learning Points:

1. Grid direction is derived from active language metadata.
2. Date display uses the shared metadata-driven date formatter.
3. Domain options are retrieved using physical field identity.
4. DDLB fields are identified by domain_control_type.
5. Legacy is_ddlistbox remains supported for API compatibility.
6. Schema and table names are received through baseConfig.
7. field_domain_values is the source of DDLB options.
8. Translation is handled by the backend domain service.
9. Language changes automatically reload domain options.
10. Domain option watchers are isolated in effect scopes.
11. Domain option scopes are stopped when the component is unmounted.
12. No domain values are hard-coded in the grid.
13. DDDW options are not loaded by this component.
14. Search remains fixed above the grid viewport.
15. Grid header and record list remain inside the grid surface.
16. Vertical scrolling is isolated to the grid record viewport.
17. Horizontal scrolling is isolated to the grid record viewport.
18. Flex children use min-h-0 so overflow remains inside the grid.
19. Overscroll is contained to prevent page-level scroll chaining.
20. Grid exposes the complete selected record through row-selected.
21. Grid does not accept or interpret primary_key metadata.
22. Grid does not interpret where_clause metadata.
23. Grid does not create parm[n].
24. Grid does not construct record identity.
25. Primary-key semantics are centralized in component_key.py.
26. Where-clause semantics are centralized in component_where.py.
27. Selected-record state remains data-oriented and independent of PK semantics.
28. Grid visual accents are driven by PULSAR page-level CSS variables.
29. Visual theme remains independent from page_type and runtime data semantics.
30. Grid header has a distinct visual surface while remaining level-theme driven.
31. Sticky header remains visually separated from scrolling record rows.
32. Every grid field supports universal Double Click expansion.
33. Expanded field behavior requires no field-specific metadata or option.
34. Grid passes its current mode to the universal field expander.
35. Grid uses the existing formatted field value for expanded viewing.
36. Double Click stops row-selection propagation while opening the expanded viewer.
37. Personal layouts are isolated by authenticated user, component, and field mode.
38. Developer column sizing metadata defines initial width and hard minimum/maximum bounds.
39. User column widths remain independent preferences and are clamped to developer bounds.
40. Grid and Report Generator use the same bounded column-sizing contract.
41. Fixed table layout and clipped cell content prevent long values from expanding columns.
42. Double-click expansion remains the universal path for reading long cell values.
43. Column order, width, visibility, and header height are saved only by explicit user action.
39. The personal layout save action is exposed only when GRID.PERSONALIZATION.SAVE is effective.
40. Search panel visibility and search filters are automatically persisted with debounce.
41. Last user-controlled sorting continues to use the existing t_user_grid_sort contract.
42. Personal layout overrides never mutate canonical component metadata.
43. Report Generator designer mode retains its independent report-column configuration.
-->