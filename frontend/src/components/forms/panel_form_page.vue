<!-- ===============================================
File: frontend/src/components/forms/panel_form_page.vue
Description: Standalone metadata-driven Form runtime for Cartable Panels
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
=============================================== -->
<template>
  <main :dir="isRtl ? 'rtl' : 'ltr'" class="pulsar-form-page min-h-screen px-3 py-5 sm:px-6">
    <section class="pulsar-form-frame mx-auto w-full max-w-6xl rounded-2xl border border-border p-3 shadow-sm sm:p-5">
      <div class="mb-3 flex items-center justify-between gap-3 border-b border-border pb-3">
        <div class="min-w-0">
          <h1 class="truncate text-base font-semibold text-label">{{ componentName }}</h1>
          <p class="text-xs text-muted">{{ formMode.toUpperCase() }}</p>
        </div>
        <button type="button" class="rounded-lg border border-border px-3 py-1.5 text-sm hover:bg-hover" @click="closeForm">
          {{ cancelLabel }}
        </button>
      </div>
      <div v-if="loading || (!formConfig && configRefreshing)" class="p-6 text-center text-sm text-muted">Loading Form...</div>
      <div v-else-if="error" class="rounded-lg border border-red-300 bg-red-50 p-3 text-sm text-red-700 dark:border-red-900 dark:bg-red-950/30 dark:text-red-300">{{ error }}</div>
      <component v-else-if="formConfig" :is="dynamicForm" :config="activeConfig" :modelValue="record" :mode="formMode" :componentName="componentName"
        @save="saveForm" @delete="deleteForm" @download-file="downloadFile" @cancel="closeForm" />
    </section>
  </main>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { language, languageMeta } from '@/stores/uiStore.js'
import { useRoute, useRouter } from 'vue-router'
import dynamicForm from '@/components/forms/dynamic_dw_form.vue'
import { useComponentBase } from '@/composables/useComponentBase'
import { useComponentConfig } from '@/composables/useComponentConfig'
import { useComponentData } from '@/composables/useComponentData'
import { useComponentKey } from '@/composables/useComponentKey'
import { useComponentWhere } from '@/composables/useComponentWhere'

const route = useRoute()
const router = useRouter()
const componentName = String(route.params.component_name || '').trim()
const parameters = parseObject(route.query.parameters)
const sourceRecord = parseObject(route.query.selected_record)
const runtimeContext = parseObject(route.query.context)
const formMode = ref(resolveFormMode(parameters, sourceRecord))
const schemaName = String(parameters.schema || 'dw')
const fieldMode = String(parameters.field_mode || formMode.value)
const formConfig = ref(null)
const record = ref({})
const recordId = ref(null)
const loading = ref(true)
const error = ref(null)
const formPrimaryKeyFields = ref([])
const gridScopeValues = ref({})
const cancelLabel = ref('Close')
const configRefreshing = ref(false)
let configLoadSequence = 0

const isRtl = computed(() => languageMeta.value?.is_rtl === true)

const bases = {
  insert: useComponentBase(componentName, 'insert'),
  update: useComponentBase(componentName, 'update'),
  view: useComponentBase(componentName, 'view'),
  delete: useComponentBase(componentName, 'delete')
}
const configs = {
  insert: useComponentConfig(componentName, 'insert'),
  update: useComponentConfig(componentName, 'update'),
  view: useComponentConfig(componentName, 'view'),
  delete: useComponentConfig(componentName, 'delete')
}
const dataApi = useComponentData(componentName, schemaName, fieldMode)
const { getKeyFields, resolveKey } = useComponentKey()
const { resolveWhere } = useComponentWhere()

const activeConfig = computed(() => ({
  ...(formConfig.value || {}),
  primary_key_fields: [...formPrimaryKeyFields.value],
  grid_scope_values: { ...gridScopeValues.value },
  system_values: { ...runtimeContext },
  grid_scope_fields: Object.keys(gridScopeValues.value)
}))

function parseObject(value) {
  if (!value) return {}
  try {
    const parsed = JSON.parse(String(value))
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed) ? parsed : {}
  } catch {
    return {}
  }
}

function resolveFormMode(options, selectedRecord) {
  const requested = String(options.mode || '').toLowerCase()
  if (['insert', 'update', 'view', 'delete'].includes(requested)) return requested
  return Object.keys(selectedRecord).length ? 'update' : 'insert'
}

function queryParams(filters = {}) {
  return Object.fromEntries(
    Object.entries(filters)
      .filter(([, value]) => value !== null && value !== undefined && value !== '')
      .map(([field, value]) => [`where_clause[${field}]`, value])
  )
}

async function resolveFilters(mode) {
  const result = await resolveWhere({
    component_name: componentName,
    field_mode: mode,
    selected_record: sourceRecord,
    runtime_context: runtimeContext
  })
  return queryParams(result?.filters || {})
}

async function resolveRecordId(target) {
  const result = await resolveKey({
    component_name: componentName,
    field_mode: formMode.value,
    record: target
  })
  return result?.identity ?? null
}

async function initialize() {
  const configRequest = ++configLoadSequence
  loading.value = true
  error.value = null
  try {
    if (!componentName) throw new Error('Form component name is required')
    const [base, config, keyMetadata] = await Promise.all([
      bases[formMode.value].fetchBase(),
      configs[formMode.value].fetchConfig(),
      getKeyFields(componentName)
    ])
    if (!base || !config) throw new Error('Form metadata is unavailable')
    if (configRequest === configLoadSequence) {
      formConfig.value = config
    }
    formPrimaryKeyFields.value = Array.isArray(keyMetadata?.fields) ? keyMetadata.fields : []
    if (formMode.value === 'insert') {
      const scope = await resolveWhere({
        component_name: componentName,
        field_mode: 'insert',
        selected_record: sourceRecord,
        runtime_context: runtimeContext
      })
      gridScopeValues.value = scope?.filters || {}
      record.value = { ...sourceRecord, ...gridScopeValues.value }
      recordId.value = null
    } else {
      if (!Object.keys(sourceRecord).length) throw new Error('A selected record is required for this Form mode')
      record.value = { ...sourceRecord }
      recordId.value = await resolveRecordId(record.value)
      if (recordId.value === null || recordId.value === undefined || recordId.value === '') {
        throw new Error('The selected record identity could not be resolved')
      }
    }
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Unable to initialize Form'
  } finally {
    loading.value = false
  }
}

watch(language, async () => {
  const request = ++configLoadSequence
  configRefreshing.value = true

  try {
    const config = await configs[formMode.value].fetchConfig()
    if (request !== configLoadSequence) return
    if (!config) throw new Error('Form metadata is unavailable')

    formConfig.value = config
    error.value = null
  } catch (err) {
    if (request !== configLoadSequence) return
    error.value = err?.response?.data?.detail ||
      err?.message ||
      'Unable to refresh Form metadata'
  } finally {
    if (request === configLoadSequence) {
      configRefreshing.value = false
    }
  }
})

async function saveForm(payload) {
  loading.value = true
  error.value = null
  try {
    const params = await resolveFilters(formMode.value)
    if (formMode.value === 'insert') {
      await dataApi.loadData({ mode: 'insert', payload, params })
    } else if (formMode.value === 'update') {
      await dataApi.loadData({ mode: 'update', id: recordId.value, payload, params })
    } else {
      return
    }
    router.back()
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Unable to save record'
  } finally {
    loading.value = false
  }
}

async function deleteForm() {
  if (formMode.value !== 'delete' || recordId.value === null) return
  loading.value = true
  error.value = null
  try {
    await dataApi.loadData({ mode: 'delete', id: recordId.value, params: await resolveFilters('delete') })
    router.back()
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Unable to delete record'
  } finally {
    loading.value = false
  }
}

async function downloadFile(fieldName) {
  try {
    const result = await dataApi.downloadFile({ id: recordId.value, fieldName, params: await resolveFilters('view') })
    const url = URL.createObjectURL(result.blob)
    const anchor = document.createElement('a')
    anchor.href = url
    anchor.download = result.filename
    anchor.click()
    URL.revokeObjectURL(url)
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Unable to download file'
  }
}

function closeForm() {
  router.back()
}

onMounted(initialize)
</script>

<style scoped>
.pulsar-form-page {
  background:
    radial-gradient(
      ellipse at top,
      color-mix(in srgb, var(--color-primary) 7%, var(--color-bg)),
      var(--color-bg) 64%
    );
}

.pulsar-form-frame {
  background:
    linear-gradient(
      145deg,
      var(--color-panel),
      color-mix(in srgb, var(--color-primary) 2.5%, var(--color-panel))
    );
  box-shadow:
    0 2px 8px color-mix(in srgb, var(--color-input-text) 5%, transparent),
    0 18px 48px color-mix(in srgb, var(--color-input-text) 7%, transparent);
}
</style>
