
<!-- ===============================================
File: frontend/src/components/forms/dynamic_dw_form.vue
Description: Metadata-driven dynamic data form with language, calendar, and file support
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
Modified: 2026-11-16 Asia/Baku
=============================================== -->

<template>
  <div
    :dir="effectiveFormIsRtl ? 'rtl' : 'ltr'"
    class="pulsar-surface mx-auto w-full max-w-5xl p-4 sm:p-5"
  >
    <div class="mb-1 flex items-center justify-between gap-3">
      <div>
        <div class="pulsar-section-title">
          {{ translations.record || 'Record' }}
          {{ translations[mode] || mode }}
        </div>
      </div>

      <div class="flex items-center gap-2">
        <button
          v-if="canInspectFieldMetadata"
          type="button"
          class="flex h-8 w-8 items-center justify-center rounded-lg border transition-colors focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
          :class="isFieldMetadataInspectorEnabled
            ? 'border-primary bg-primary/15 text-primary ring-1 ring-primary/30'
            : 'border-border text-muted hover:bg-hover hover:text-primary'"
          :title="translations.fieldMetadataInspector || 'Show database field names'"
          :aria-label="translations.fieldMetadataInspector || 'Show database field names'"
          :aria-pressed="isFieldMetadataInspectorEnabled"
          @click="toggleFieldMetadataInspector"
        >
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" class="h-4 w-4" aria-hidden="true">
            <ellipse cx="12" cy="4.5" rx="10" ry="3" />
            <path d="M2 4.5v15c0 1.66 4.48 3 10 3s10-1.34 10-3v-15M2 12c0 1.66 4.48 3 10 3s10-1.34 10-3" />
          </svg>
        </button>
        <button
          type="button"
          class="flex h-8 w-8 items-center justify-center rounded-lg border border-border text-muted transition-colors hover:bg-hover hover:text-primary focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
          :title="formDirectionToggleTitle"
          :aria-label="formDirectionToggleTitle"
          :aria-pressed="formDirectionOverride !== null"
          @click="toggleFormDirection"
        >
          <svg
            v-if="effectiveFormIsRtl"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linecap="round"
            stroke-linejoin="round"
            class="h-4 w-4"
            aria-hidden="true"
          >
            <path d="M4 6h16M4 10h11M4 14h16M4 18h11" />
          </svg>
          <svg
            v-else
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linecap="round"
            stroke-linejoin="round"
            class="h-4 w-4"
            aria-hidden="true"
          >
            <path d="M4 6h16M9 10h11M4 14h16M9 18h11" />
          </svg>
        </button>

        <button
          v-if="hasComponentGuidance"
          type="button"
          class="inline-flex h-8 w-8 items-center justify-center rounded-full border border-primary/40 bg-primary/5 text-sm font-semibold text-primary shadow-sm transition hover:bg-primary/15 focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
          :title="componentGuidanceExpanded ? 'Hide form guidance' : 'Show form guidance'"
          :aria-label="componentGuidanceExpanded ? 'Hide form guidance' : 'Show form guidance'"
          :aria-expanded="componentGuidanceExpanded"
          @click="componentGuidanceExpanded = !componentGuidanceExpanded"
        >{{ componentGuidanceExpanded ? '−' : '+' }}</button>
        <span class="pulsar-status">
          {{ fieldOrder.length }}
          {{
            fieldOrder.length === 1
              ? (translations.field || 'field')
              : (translations.fields || 'fields')
          }}
        </span>
      </div>
    </div>

    <section
      v-if="hasComponentGuidance && componentGuidanceExpanded"
      class="mb-3 rounded-xl border border-primary/25 bg-gradient-to-br from-primary/8 via-primary/5 to-transparent p-4 shadow-sm"
      :dir="effectiveFormIsRtl ? 'rtl' : 'ltr'"
      aria-live="polite"
    >
      <div class="mb-2 flex items-center gap-2 text-xs font-bold tracking-wide text-primary">
        <span class="inline-flex h-6 w-6 items-center justify-center rounded-full bg-primary/15">ⓘ</span>
        <span>{{ translations.componentGuidance || 'Form Guidance' }}</span>
      </div>
      <div class="field-guidance-content component-guidance-content text-sm leading-6 text-label" v-html="renderFieldGuidance(props.config?.component_guidance)"></div>
    </section>

    <dw_form_toolbar
      :mode="mode"
      :isSaving="loading"
      @save="onSave"
      @delete="onDeleteClick"
      @cancel="onCancel"
    />

    <div
      v-if="showStateControl"
      class="mb-4 flex justify-end"
    >
      <button
        type="button"
        class="state-control"
        :title="
          translations.change_record_state ||
          'Change Record State'
        "
      >
        <span class="state-icon">⇄</span>

        <span class="state-content">
          <span class="state-label">
            {{ translations.record_state || 'Record State' }}
          </span>

          <span class="state-value">
            {{ form.c_state ?? '—' }}
          </span>
        </span>

        <span class="state-arrow">›</span>
      </button>
    </div>

    <form
      class="grid grid-cols-1 gap-4"
      @submit.prevent
    >
      <template
        v-for="field in fieldOrder"
        :key="field"
      >
        <div
          v-if="!hiddenFields.includes(field)"
          class="form-field-card rounded-xl border border-border p-3"
          :dir="getFieldDirection(field)"
          :class="isFieldReadonly(field) ? 'field-card-readonly' : 'field-card-editable'"
          @dblclick.stop="openExpandedField(field)"
        >
          <div class="mb-1.5 flex items-center gap-2">
            <label
              class="text-xs font-semibold text-label"
              :title="isFieldMetadataInspectorEnabled
                ? getDatabaseFieldName(field, fieldMeta[field])
                : undefined"
            >
              {{ translations[field] || field }}

              <span
                v-if="
                  fieldMeta[field]?.required === true &&
                  ['insert', 'update', 'edit'].includes(
                    String(mode).toLowerCase()
                  )
                "
                class="ml-1 inline-block text-red-500"
                :aria-label="translations.required_field || 'Required field'"
                :title="translations.required_field || 'Required field'"
              >*</span>
            </label>

            <button
              v-if="hasFieldGuidance(field)"
              type="button"
              class="inline-flex h-6 w-6 shrink-0 items-center justify-center rounded-full border border-primary/40 text-sm font-semibold text-primary transition-colors hover:bg-primary/10 focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
              :aria-label="guidanceExpanded(field) ? 'Hide field guidance' : 'Show field guidance'"
              :aria-expanded="guidanceExpanded(field)"
              @click.stop="toggleFieldGuidance(field)"
            >{{ guidanceExpanded(field) ? '−' : '+' }}</button>
          </div>

          <section
            v-if="hasFieldGuidance(field) && guidanceExpanded(field)"
            class="mb-3 rounded-lg border border-primary/20 bg-primary/5 p-3 text-sm text-label"
            :dir="getFieldDirection(field)"
            aria-live="polite"
          >
            <div class="mb-2 flex items-center gap-2 text-xs font-semibold text-primary">
              <span aria-hidden="true">ⓘ</span>
              <span>{{ translations.fieldGuidance || 'Field Guidance' }}</span>
            </div>
            <div class="field-guidance-content" v-html="renderFieldGuidance(fieldMeta[field]?.guidance)"></div>
          </section>

          <input
            v-if="fieldTypes[field] === 'date'"
            v-model="form[field]"
            :type="getDateInputType()"
            :placeholder="getDatePlaceholder()"
            :readonly="isFieldReadonly(field)"
            :dir="getFieldDirection(field)"
            :class="getFieldControlClass(field)"
          />

          <input
            v-else-if="fieldTypes[field] === 'url'"
            v-model="form[field]"
            type="url"
            :readonly="isFieldReadonly(field)"
            :dir="getFieldDirection(field)"
            :class="getFieldControlClass(field)"
          />

          <select
            v-else-if="fieldTypes[field] === 'DDLB'"
            v-model="form[field]"
            :disabled="isFieldReadonly(field)"
            :dir="getFieldDirection(field)"
            :class="getFieldControlClass(field)"
          >
            <option value=""></option>

            <option
              v-for="opt in getDomainOptions(field)"
              :key="String(opt.value)"
              :value="opt.value"
            >
              {{ opt.label }}
            </option>
          </select>

          <input
            v-else-if="fieldTypes[field] === 'checkbox'"
            v-model="form[field]"
            type="checkbox"
            :disabled="isFieldReadonly(field)"
            :class="getCheckboxClass(field)"
          />

          <textarea
            v-else-if="fieldTypes[field] === 'textarea'"
            v-model="form[field]"
            :readonly="isFieldReadonly(field)"
            :dir="getFieldDirection(field)"
            :class="getFieldControlClass(field)"
            rows="3"
          ></textarea>

          <div
            v-else-if="fieldTypes[field] === 'file'"
            class="space-y-2"
          >
            <input
              :key="`${field}-${fileInputVersion}`"
              type="file"
              :accept="getFileAccept(field)"
              :disabled="isFieldReadonly(field)"
              :class="['input', 'file-input', getFieldControlClass(field)]"
              @change="onFileChange(field, $event)"
            />

            <div
              v-if="selectedFiles[field]"
              class="file-status"
            >
              <span class="file-indicator"></span>

              <span class="min-w-0 flex-1 truncate">
                {{ selectedFiles[field].name }}
              </span>

              <span class="file-size">
                {{ formatFileSize(selectedFiles[field].size) }}
              </span>
            </div>

            <div
              v-else-if="isFileAvailable(field)"
              class="file-status"
            >
              <span class="file-indicator existing"></span>

              <span class="min-w-0 flex-1">
                {{ translations.existing_file || 'File available' }}
              </span>

              <span
                v-if="getExistingFileSize(field) > 0"
                class="file-size"
              >
                {{ formatFileSize(getExistingFileSize(field)) }}
              </span>

              <button
                type="button"
                class="file-download"
                @click.stop="requestFileDownload(field)"
              >
                {{ translations.download_file || 'Download' }}
              </button>
            </div>

            <p
              v-if="fileErrors[field]"
              class="text-xs text-red-500"
            >
              {{ fileErrors[field] }}
            </p>
          </div>

          <input
            v-else
            v-model="form[field]"
            type="text"
            :readonly="isFieldReadonly(field)"
            :dir="getFieldDirection(field)"
            :class="getFieldControlClass(field)"
          />

          <p
            v-if="validationErrors[field]"
            class="mt-1.5 text-xs text-red-500"
          >
            {{ validationErrors[field] }}
          </p>
        </div>
      </template>
    </form>

    <field_expander
      :open="expandedField.open"
      :model-value="expandedField.value"
      :label="expandedField.label"
      :mode="expandedField.mode"
      :is-rtl="expandedField.isRtl"
      @update:open="expandedField.open = $event"
      @update:model-value="onExpandedInput"
      @save="onExpandedSave"
      @close="closeExpandedField"
    />
  </div>
</template>

<script setup>
import {
  ref,
  reactive,
  watch,
  computed
} from 'vue'

import { marked } from 'marked'
import DOMPurify from 'dompurify'

import {
  language,
  languageMeta
} from '@/stores/uiStore'

import {
  useTranslation
} from '@/composables/useTranslation'
import {
  useFieldMetadataInspector
} from '@/composables/useFieldMetadataInspector'

import {
  useDomainOptionsMap
} from '@/composables/useDomainOptions'

import dw_form_toolbar from '@/components/forms/dw_form_toolbar.vue'
import field_expander from '@/components/field_expander.vue'

// --------------------------------------------------
// Component Properties
// --------------------------------------------------

const props = defineProps({
  config: {
    type: Object,
    required: true
  },
  modelValue: {
    type: Object,
    default: () => ({})
  },
  mode: {
    type: String,
    default: 'view'
  },
  componentName: {
    type: String,
    default: null
  }
})

const emit = defineEmits([
  'save',
  'delete',
  'cancel',
  'download-file'
])

// --------------------------------------------------
// Form State
// --------------------------------------------------

const form = reactive({})
const loading = ref(false)
const validationErrors = reactive({})
const fileErrors = reactive({})
const selectedFiles = reactive({})
const translations = ref({})
const fileInputVersion = ref(0)
const expandedGuidanceFields = ref(new Set())
const componentGuidanceExpanded = ref(false)

const expandedField = reactive({
  open: false,
  field: null,
  value: '',
  label: '',
  mode: 'view',
  isRtl: false
})

// --------------------------------------------------
// Display Settings
// --------------------------------------------------

const isRtl = computed(
  () => languageMeta.value?.is_rtl === true
)

const formDirectionOverride = ref(null)

const effectiveFormIsRtl = computed(
  () => formDirectionOverride.value ?? isRtl.value
)

const formDirectionToggleTitle = computed(() => {
  const key = effectiveFormIsRtl.value
    ? 'switch_to_ltr'
    : 'switch_to_rtl'
  const translated = translations.value[key]

  if (translated && translated !== key) {
    return translated
  }

  if (language.value === 'fa') {
    return effectiveFormIsRtl.value
      ? 'تغییر جهت فرم به چپ‌به‌راست'
      : 'تغییر جهت فرم به راست‌به‌چپ'
  }

  return effectiveFormIsRtl.value
    ? 'Switch form direction to LTR'
    : 'Switch form direction to RTL'
})

function toggleFormDirection() {
  formDirectionOverride.value = !effectiveFormIsRtl.value
}

const calendarCode = computed(
  () => languageMeta.value?.calendar_code || 'gregorian'
)

function getDateInputType() {
  return calendarCode.value === 'gregorian'
    ? 'date'
    : 'text'
}

function getDatePlaceholder() {
  return languageMeta.value?.date_format || 'YYYY-MM-DD'
}

function getFieldDirection(field) {
  if (formDirectionOverride.value !== null) {
    return formDirectionOverride.value ? 'rtl' : 'ltr'
  }

  // Explicit RTL metadata is respected; otherwise fields follow the active UI language.
  return fieldMeta.value[field]?.is_rtl === true || isRtl.value
    ? 'rtl'
    : 'ltr'
}

// --------------------------------------------------
// Component Configuration
// --------------------------------------------------

const fieldOrder = computed(
  () => props.config?.field_order || []
)

const fieldMeta = computed(
  () => props.config?.fields || {}
)

const fieldTypes = computed(() => {
  const result = {}

  Object.entries(
    fieldMeta.value
  ).forEach(
    ([field, meta]) => {
      const rawType = String(
        meta?.control_type ||
        meta?.type ||
        'text'
      ).trim()

      const normalizedType = rawType.toUpperCase()

      result[field] = normalizedType === 'DDLB' ||
        normalizedType === 'DDDW'
        ? normalizedType
        : rawType.toLowerCase()
    }
  )

  return result
})

const hiddenFields = computed(
  () => Object.entries(fieldMeta.value)
    .filter(
      ([, meta]) => meta?.visible_in_form === false
    )
    .map(
      ([field]) => field
    )
)

const readonlyFields = computed(
  () => Object.entries(fieldMeta.value)
    .filter(
      ([field, meta]) =>
        meta?.is_readonly === true ||
        /^log_/i.test(field)
    )
    .map(
      ([field]) => field
    )
)

const primaryKeyFields = computed(
  () => new Set(
    Array.isArray(props.config?.primary_key_fields)
      ? props.config.primary_key_fields
      : []
  )
)

const gridScopeFields = computed(
  () => new Set([
    ...(Array.isArray(props.config?.grid_scope_fields)
      ? props.config.grid_scope_fields
      : []),
    ...Object.keys(props.config?.grid_scope_values || {})
  ])
)

const showStateControl = computed(
  () =>
    props.mode === 'update' &&
    fieldMeta.value?.c_state !== undefined
)

const validationRules = computed(
  () => fieldMeta.value
)

// --------------------------------------------------
// Dynamic Field Guidance
// --------------------------------------------------

const hasComponentGuidance = computed(() =>
  typeof props.config?.component_guidance === 'string' &&
  props.config.component_guidance.trim().length > 0
)

function hasFieldGuidance(field) {
  return typeof fieldMeta.value[field]?.guidance === 'string' &&
    fieldMeta.value[field].guidance.trim().length > 0
}

function guidanceExpanded(field) {
  return expandedGuidanceFields.value.has(field)
}

function toggleFieldGuidance(field) {
  const next = new Set(expandedGuidanceFields.value)
  if (next.has(field)) {
    next.delete(field)
  } else {
    next.add(field)
  }
  expandedGuidanceFields.value = next
}

function renderFieldGuidance(content) {
  if (typeof content !== 'string' || !content.trim()) {
    return ''
  }

  const html = marked.parse(content, {
    async: false,
    gfm: true,
    breaks: true
  })

  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'iframe', 'object', 'embed'],
    FORBID_ATTR: ['style']
  })
}

// --------------------------------------------------
// Domain Identity Helpers
// --------------------------------------------------

function firstDefined(...values) {
  for (const value of values) {
    if (
      value !== undefined &&
      value !== null &&
      value !== ''
    ) {
      return value
    }
  }

  return undefined
}

function isObject(value) {
  return (
    value !== null &&
    typeof value === 'object' &&
    !Array.isArray(value)
  )
}

function isDDLBField(meta) {
  const controlType = String(
    meta?.control_type || meta?.type || ''
  ).trim().toUpperCase()

  const domainControlType = String(
    meta?.domain_control_type || ''
  ).trim().toUpperCase()

  return controlType === 'DDLB' || domainControlType === 'DDLB'
}

// --------------------------------------------------
// Domain Configuration
//
// Each DDLB field receives its own complete domain
// identity: schema_name, table_name, and field_name.
// --------------------------------------------------

const domainConfigs = computed(() => {
  const result = {}

  const componentConfig = props.config || {}

  const componentDomain = isObject(
    componentConfig.domain_identity
  )
    ? componentConfig.domain_identity
    : isObject(componentConfig.domain_config)
      ? componentConfig.domain_config
      : {}

  const componentSchema = firstDefined(
    componentDomain.schema_name,
    componentDomain.schemaName,
    componentDomain.schm_name,
    componentConfig.schema_name,
    componentConfig.schemaName,
    componentConfig.schm_name
  )

  const componentTable = firstDefined(
    componentDomain.table_name,
    componentDomain.tableName,
    componentDomain.tbl_name,
    componentConfig.table_name,
    componentConfig.tableName,
    componentConfig.tbl_name
  )

  for (const field of fieldOrder.value) {
    const meta = fieldMeta.value[field] || {}

    if (!isDDLBField(meta)) {
      continue
    }

    const fieldDomain = isObject(meta.domain)
      ? meta.domain
      : isObject(meta.domain_config)
        ? meta.domain_config
        : isObject(meta.field_domain_config)
          ? meta.field_domain_config
          : {}

    const schemaName = firstDefined(
      fieldDomain.schema_name,
      fieldDomain.schemaName,
      fieldDomain.schm_name,
      meta.schema_name,
      meta.schemaName,
      meta.schm_name,
      componentSchema
    )

    const tableName = firstDefined(
      fieldDomain.table_name,
      fieldDomain.tableName,
      fieldDomain.tbl_name,
      meta.table_name,
      meta.tableName,
      meta.tbl_name,
      componentTable
    )

    const fieldName = firstDefined(
      fieldDomain.field_name,
      fieldDomain.fieldName,
      meta.domain_field_name,
      meta.domainFieldName,
      typeof meta.domain === 'string'
        ? meta.domain
        : undefined,
      field
    )

    result[field] = {
      schema_name: schemaName,
      table_name: tableName,
      field_name: fieldName
    }
  }

  return result
})

// --------------------------------------------------
// Domain Options
//
// One composable instance manages all DDLB fields.
// --------------------------------------------------

const domainOptionsMap = useDomainOptionsMap(
  domainConfigs
)

function getDomainOptions(field) {
  return domainOptionsMap.value?.[field] || []
}

// --------------------------------------------------
// File Helpers
// --------------------------------------------------

function getFileAccept(field) {
  const meta = fieldMeta.value[field] || {}

  const acceptedTypes = firstDefined(
    meta.accepted_mime_types,
    meta.accept,
    meta.file_accept
  )

  if (Array.isArray(acceptedTypes)) {
    return acceptedTypes.join(',')
  }

  return acceptedTypes || undefined
}

function getMaxFileSize(field) {
  const value = Number(
    fieldMeta.value[field]?.max_file_size_bytes
  )

  return Number.isFinite(value) && value > 0
    ? value
    : null
}


function isFileAvailable(field) {
  const fileMetadata = form.__file_fields?.[field]

  if (typeof fileMetadata === 'boolean') {
    return fileMetadata
  }

  return fileMetadata?.available === true
}

function getExistingFileSize(field) {
  const fileMetadata = form.__file_fields?.[field]

  if (
    fileMetadata &&
    typeof fileMetadata === 'object'
  ) {
    return Number(fileMetadata.file_size_bytes) || 0
  }

  return 0
}


function formatFileSize(size) {
  if (!Number.isFinite(size) || size < 0) {
    return ''
  }

  if (size < 1024) {
    return `${size} B`
  }

  if (size < 1024 * 1024) {
    return `${(size / 1024).toFixed(1)} KB`
  }

  return `${(size / (1024 * 1024)).toFixed(1)} MB`
}

function onFileChange(field, event) {
  delete fileErrors[field]

  const file = event.target.files?.[0] || null

  if (!file) {
    delete selectedFiles[field]
    return
  }

  const maxFileSize = getMaxFileSize(field)

  if (
    maxFileSize !== null &&
    file.size > maxFileSize
  ) {
    fileErrors[field] =
      translations.value.file_too_large ||
      'The selected file exceeds the allowed size.'

    delete selectedFiles[field]
    event.target.value = ''
    return
  }

  const acceptedTypes = getFileAccept(field)

  if (
    acceptedTypes &&
    !isAcceptedFileType(file, acceptedTypes)
  ) {
    fileErrors[field] =
      translations.value.invalid_file_type ||
      'The selected file type is not allowed.'

    delete selectedFiles[field]
    event.target.value = ''
    return
  }

  selectedFiles[field] = file
}

function isAcceptedFileType(file, acceptedTypes) {
  const accepted = acceptedTypes
    .split(',')
    .map(
      item => item.trim().toLowerCase()
    )
    .filter(Boolean)

  if (!accepted.length) {
    return true
  }

  const fileName = file.name.toLowerCase()
  const mimeType = file.type.toLowerCase()

  return accepted.some(type => {
    if (type.startsWith('.')) {
      return fileName.endsWith(type)
    }

    if (type.endsWith('/*')) {
      return mimeType.startsWith(
        type.slice(0, -1)
      )
    }

    return mimeType === type
  })
}

function requestFileDownload(field) {
  if (!isFileAvailable(field)) {
    return
  }

  emit(
    'download-file',
    field
  )
}

function clearSelectedFiles() {
  Object.keys(selectedFiles).forEach(
    key => delete selectedFiles[key]
  )

  Object.keys(fileErrors).forEach(
    key => delete fileErrors[key]
  )

  fileInputVersion.value++
}

// --------------------------------------------------
// Form Synchronization
// --------------------------------------------------

function syncForm() {
  Object.keys(form).forEach(
    key => delete form[key]
  )

  Object.assign(
    form,
    props.modelValue || {}
  )

  clearSelectedFiles()
}

function applyDefaultValues() {
  const fields = fieldMeta.value || {}
  const legacyDefaults = props.config?.default_values || {}
  const gridValues = props.config?.grid_scope_values || {}
  const systemValues = props.config?.system_values || {}

  Object.entries(fields).forEach(([field, meta]) => {
    if (
      form[field] !== undefined &&
      form[field] !== null &&
      form[field] !== ''
    ) {
      return
    }

    const source = String(
      meta?.default_value_source ||
      (meta?.default_value !== undefined && meta?.default_value !== null
        ? 'CONSTANT'
        : (Object.prototype.hasOwnProperty.call(legacyDefaults, field)
            ? 'CONSTANT'
            : 'NONE'))
    ).toUpperCase()

    let value
    if (source === 'GRID') {
      value = gridValues[field]
    } else if (source === 'SYSTEM') {
      value = systemValues[field]
    } else if (source === 'CONSTANT') {
      value = meta?.default_value ?? legacyDefaults[field]
    } else {
      return
    }

    if (value === undefined || value === null || value === '') {
      return
    }

    form[field] = value === 'today'
      ? new Date().toISOString().split('T')[0]
      : value
  })
}

// --------------------------------------------------
// Field Access Rules
// --------------------------------------------------

function getFieldMode(field) {
  const meta = fieldMeta.value[field] || {}

  return String(
    meta.mod ||
    props.mode ||
    'view'
  ).toLowerCase()
}

function isFieldReadonly(field) {
  const mode = getFieldMode(field)
  const fieldMode = String(props.mode || '').toLowerCase()
  const policy = String(
    fieldMeta.value?.[field]?.field_edit_policy || 'DEFAULT'
  ).toUpperCase()

  // Grid scope values are immutable in INSERT, even under FORCE_EDITABLE.
  if (fieldMode === 'insert' && gridScopeFields.value.has(field)) {
    return true
  }

  if (policy === 'FORCE_READONLY') {
    return true
  }

  if (policy === 'FORCE_EDITABLE') {
    return !['insert', 'update', 'edit'].includes(mode) ||
      /^log_/i.test(field) ||
      String(fieldMeta.value?.[field]?.default_value_source || '').toUpperCase() === 'SYSTEM'
  }

  // A primary-key field outside Grid scope may be entered by the user on INSERT.
  if (primaryKeyFields.value.has(field) && fieldMode !== 'insert') {
    return true
  }

  if (readonlyFields.value.includes(field)) {
    return true
  }

  return !['insert', 'update', 'edit'].includes(mode)
}

function getFieldControlClass(field) {
  return [
    'input',
    isFieldReadonly(field)
      ? 'input-readonly'
      : 'input-editable'
  ]
}

function getCheckboxClass(field) {
  return isFieldReadonly(field)
    ? 'checkbox-control checkbox-readonly'
    : 'checkbox-control checkbox-editable'
}

// --------------------------------------------------
// Expanded Field
// --------------------------------------------------

function normalizeExpandedValue(field, value) {
  const originalValue = form[field]

  if (
    fieldTypes.value[field] === 'checkbox' ||
    typeof originalValue === 'boolean'
  ) {
    if (
      value === true ||
      value === false
    ) {
      return value
    }

    const normalized = String(value)
      .trim()
      .toLowerCase()

    return [
      'true',
      '1',
      'yes',
      'on'
    ].includes(normalized)
  }

  if (typeof originalValue === 'number') {
    const numericValue = Number(value)

    return Number.isNaN(numericValue)
      ? originalValue
      : numericValue
  }

  return value == null
    ? ''
    : String(value)
}

function getExpandedValue(field) {
  const value = form[field]

  if (
    fieldTypes.value[field] === 'checkbox' ||
    typeof value === 'boolean'
  ) {
    return value ? 'true' : 'false'
  }

  if (
    value === null ||
    value === undefined
  ) {
    return ''
  }

  if (typeof value === 'object') {
    return JSON.stringify(
      value,
      null,
      2
    )
  }

  return String(value)
}

function openExpandedField(field) {
  if (
    !fieldOrder.value.includes(field) ||
    fieldTypes.value[field] === 'file'
  ) {
    return
  }

  expandedField.field = field
  expandedField.value = getExpandedValue(field)
  expandedField.label = translations.value[field] || field
  expandedField.mode = isFieldReadonly(field)
    ? 'view'
    : 'edit'
  expandedField.isRtl = getFieldDirection(field) === 'rtl'

  expandedField.open = true
}

function onExpandedInput(value) {
  expandedField.value = value
}

function onExpandedSave(value) {
  if (
    !expandedField.field ||
    isFieldReadonly(expandedField.field)
  ) {
    closeExpandedField()
    return
  }

  form[expandedField.field] = normalizeExpandedValue(
    expandedField.field,
    value
  )

  closeExpandedField()
}

function closeExpandedField() {
  expandedField.open = false
  expandedField.field = null
  expandedField.value = ''
  expandedField.label = ''
  expandedField.mode = 'view'
  expandedField.isRtl = false
}

// --------------------------------------------------
// Translation
// --------------------------------------------------

const {
  translate
} = useTranslation()

const {
  canInspectFieldMetadata,
  isFieldMetadataInspectorEnabled,
  toggleFieldMetadataInspector,
  getDatabaseFieldName
} = useFieldMetadataInspector()

let translationLoadSequence = 0

async function loadTranslations() {
  if (!props.config) return

  const request = ++translationLoadSequence
  const currentLanguage = language.value
  const fieldContext = props.config.field_labels_context || 'DefaultForm'
  const uiKeys = [
    'record', 'field', 'fields', 'record_state', 'change_record_state',
    'view', 'insert', 'update', 'delete', 'required_field',
    'invalid_url_format', 'max_length', 'existing_file', 'download_file',
    'file_too_large', 'invalid_file_type', 'no_file_selected',
    'switch_to_ltr', 'switch_to_rtl', 'component_guidance'
  ]

  const fieldEntries = await Promise.all(
    fieldOrder.value.map(async key => [
      key,
      await translate(key, currentLanguage, fieldContext)
    ])
  )
  const uiEntries = await Promise.all(
    uiKeys.map(async key => [
      key,
      await translate(key, currentLanguage, 'DefaultForm')
    ])
  )
  const [fieldMetadataInspector, fieldGuidance, componentGuidance] = await Promise.all([
    translate('pulsar.developer.fieldMetadataInspector', currentLanguage, 'Default'),
    translate('field_guidance', currentLanguage, 'DefaultForm'),
    translate('component_guidance', currentLanguage, 'DefaultForm')
  ])

  // Ignore responses from an older language or metadata revision.
  if (request !== translationLoadSequence || currentLanguage !== language.value) return

  translations.value = {
    ...Object.fromEntries(fieldEntries),
    ...Object.fromEntries(uiEntries),
    fieldMetadataInspector,
    fieldGuidance,
    componentGuidance: componentGuidance && componentGuidance !== 'component_guidance'
      ? componentGuidance
      : (currentLanguage === 'fa' ? 'راهنمای فرم' : 'Form Guidance')
  }
}

// --------------------------------------------------
// Form Validation
// --------------------------------------------------

function validateForm() {
  Object.keys(validationErrors).forEach(
    key => delete validationErrors[key]
  )

  let valid = true

  for (const field in validationRules.value) {
    const rules = validationRules.value[field] || {}

    if (rules.required !== true) {
      continue
    }

    if (
      fieldTypes.value[field] === 'file'
    ) {
      const hasNewFile = Boolean(
        selectedFiles[field]
      )

      const hasExistingFile = (
        isFileAvailable(field)
      )

      if (
        !hasNewFile &&
        !hasExistingFile
      ) {
        validationErrors[field] =
          translations.value.required_field ||
          'Required field'

        valid = false
      }

      continue
    }

    const value = form[field]

    if (
      value === null ||
      value === undefined ||
      value === ''
    ) {
      validationErrors[field] =
        translations.value.required_field ||
        'Required field'

      valid = false
    }
  }

  return valid
}

// --------------------------------------------------
// FormData Construction
// --------------------------------------------------

function appendFormValue(
  formData,
  key,
  value
) {
  if (
    value === undefined ||
    value === null
  ) {
    return
  }

  if (value instanceof File) {
    formData.append(
      key,
      value,
      value.name
    )
    return
  }

  if (typeof value === 'boolean') {
    formData.append(
      key,
      String(value)
    )
    return
  }

  if (
    typeof value === 'object'
  ) {
    formData.append(
      key,
      JSON.stringify(value)
    )
    return
  }

  formData.append(
    key,
    String(value)
  )
}

function buildFormData() {
  const formData = new FormData()

  for (const field of fieldOrder.value) {
    if (
      fieldTypes.value[field] === 'file'
    ) {
      const file = selectedFiles[field]

      if (file) {
        formData.append(
          field,
          file,
          file.name
        )
      }

      continue
    }

    appendFormValue(
      formData,
      field,
      form[field]
    )
  }

  return formData
}

// --------------------------------------------------
// Form Actions
// --------------------------------------------------

async function onSave() {
  if (loading.value) {
    return
  }

  if (!validateForm()) {
    return
  }

  loading.value = true

  try {
    const payload = buildFormData()

    emit(
      'save',
      payload
    )
  } finally {
    loading.value = false
  }
}

function onDeleteClick() {
  emit('delete')
}

function onCancel() {
  clearSelectedFiles()
  emit('cancel')
}

// --------------------------------------------------
// Watchers
// --------------------------------------------------

watch(
  () => props.modelValue,
  () => {
    syncForm()
    applyDefaultValues()
  },
  {
    immediate: true,
    deep: true
  }
)

watch(
  [
    fieldOrder,
    () => props.config?.field_labels_context,
    language
  ],
  loadTranslations,
  {
    immediate: true,
    deep: true
  }
)

watch(language, () => {
  formDirectionOverride.value = null
})

watch(
  [
    () => props.mode,
    () => props.componentName
  ],
  () => {
    formDirectionOverride.value = null
  }
)

// --------------------------------------------------
// Important Learning Points
// --------------------------------------------------
//
// 1. Form fields are generated from component metadata.
// 2. Domain identity consists of schema, table, and field.
// 3. Each DDLB field receives an independent domain identity.
// 4. Domain options are loaded through useDomainOptionsMap.
// 5. Domain values are never hard-coded in the form.
// 6. Domain labels are supplied by the backend.
// 7. Language changes reload all domain options.
// 8. Metadata changes update the domain configuration map.
// 9. Readonly behavior follows field_edit_policy, Grid scope, and legacy metadata.
// 10. Default initialization follows NONE, GRID, SYSTEM, or CONSTANT metadata.
// 11. Grid scope values must be supplied explicitly by the Grid-to-Form host.
// 10. Form validation is driven by field metadata.
// 11. File controls are activated through control_type=file.
// 12. Binary file values are kept outside the regular form state.
// 13. File uploads are submitted through FormData.
// 14. Existing file availability is read from __file_fields.
// 15. File download requests are delegated to the parent component.
// 16. Primary-key semantics belong to component_key.py.
// 17. Where-clause semantics belong to component_where.py.
// 18. Primary-key fields are always read-only in INSERT, UPDATE, and VIEW forms.
// 19. Primary-key field metadata is supplied by the centralized component-key resolver.
</script>
 
<style scoped>
.field-guidance-content :deep(h1),
.field-guidance-content :deep(h2),
.field-guidance-content :deep(h3) {
  margin: 0.75rem 0 0.35rem;
  font-weight: 700;
}
.field-guidance-content :deep(p) { margin: 0.35rem 0; }
.field-guidance-content :deep(ol),
.field-guidance-content :deep(ul) {
  margin: 0.4rem 0;
  padding-inline-start: 1.5rem;
  list-style: revert;
}
.field-guidance-content :deep(table) {
  width: 100%;
  border-collapse: collapse;
  margin: 0.5rem 0;
}
.field-guidance-content :deep(th),
.field-guidance-content :deep(td) {
  border: 1px solid var(--border);
  padding: 0.35rem 0.5rem;
  text-align: start;
}
.field-guidance-content :deep(blockquote) {
  border-inline-start: 3px solid var(--primary);
  padding-inline-start: 0.75rem;
  opacity: 0.9;
}

.input {
  width: 100%;
  padding: 0.6rem 0.8rem;
  border-radius: 0.6rem;
  background-color: var(--color-input);
  border: 1px solid var(--color-border);
  min-height: 38px;
  transition:
    border-color .16s ease,
    box-shadow .16s ease,
    background-color .16s ease;
  color: var(--color-input-text);
}

.input:focus {
  border-color: var(--color-focus);
  box-shadow: 0 0 0 3px color-mix(in srgb, var(--color-focus) 17%, transparent);
  outline: none;
}

.form-field-card {
  background-color: color-mix(in srgb, var(--color-panel-alt) 92%, var(--color-primary) 8%);
  border-color: color-mix(in srgb, var(--color-border) 82%, var(--color-primary) 18%);
  transition: background-color .16s ease, border-color .16s ease, box-shadow .16s ease;
}

.form-field-card:focus-within {
  border-color: color-mix(in srgb, var(--color-primary) 58%, var(--color-border));
  box-shadow: 0 0 0 2px color-mix(in srgb, var(--color-primary) 10%, transparent);
}

.field-card-readonly {
  background-color: color-mix(in srgb, var(--color-panel-alt) 97%, var(--color-input-text) 3%);
}

.field-card-editable {
  background-color: color-mix(in srgb, var(--color-panel-alt) 94%, var(--color-primary) 6%);
}

.field-card-editable:hover {
  background-color: color-mix(in srgb, var(--color-panel-alt) 90%, var(--color-primary) 10%);
}

.input-editable,
.input-readonly {
  background-color: transparent;
  border-color: transparent;
  border-radius: .35rem;
}

.input-editable:focus {
  background-color: transparent;
}

.input-readonly {
  color: var(--color-input-text);
  cursor: default;
}

.input-readonly:disabled {
  opacity: 1;
  cursor: not-allowed;
}

.input-readonly:focus {
  border-color: transparent;
  box-shadow: none;
}

.checkbox-control {
  width: 1rem;
  height: 1rem;
  accent-color: var(--color-primary);
}

.checkbox-editable {
  cursor: pointer;
}

.checkbox-readonly {
  cursor: not-allowed;
  opacity: .75;
}

.file-input {
  padding: 0.4rem;
  cursor: pointer;
}

.file-input:disabled {
  cursor: not-allowed;
  opacity: 1;
}

.file-status {
  display: flex;
  align-items: center;
  gap: .5rem;
  min-width: 0;
  padding: .5rem .65rem;
  border: 1px solid var(--color-border);
  border-radius: .6rem;
  background-color: var(--color-input);
  color: var(--color-input-text);
  font-size: .75rem;
}

.file-indicator {
  width: .5rem;
  height: .5rem;
  flex-shrink: 0;
  border-radius: 50%;
  background-color: var(--color-primary);
}

.file-indicator.existing {
  background-color: #16a34a;
}

.file-size {
  flex-shrink: 0;
  opacity: .65;
}

.file-download {
  flex-shrink: 0;
  color: var(--color-input-text);
  text-decoration: underline;
  cursor: pointer;
}

.state-control {
  display: inline-flex;
  align-items: center;
  gap: .65rem;
  min-width: 190px;
  padding: .45rem .7rem;
  border: 1px solid var(--color-border);
  border-radius: .75rem;
  background-color: var(--color-input);
  color: var(--color-input-text);
  cursor: pointer;
}

.state-content {
  display: flex;
  flex-direction: column;
  flex: 1;
}

.state-label {
  font-size: .72rem;
  opacity: .65;
}

.state-value {
  font-size: .88rem;
  font-weight: 700;
}
</style>
