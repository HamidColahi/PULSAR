<!--
 File: frontend/src/components/colony/ColonyGuidancePanel.vue
 Description: Unified Colony development workspace for guidance, PB execution, and Pali analysis
 Last Modified: 2026-12-11 (Asia/Baku)
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <Teleport to="body">
    <div class="fixed inset-0 z-[105] flex items-center justify-center bg-slate-950/55 p-3 backdrop-blur-[2px]" @click.self="$emit('close')">
      <section
        class="flex max-h-[94vh] w-full max-w-7xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
        :dir="isRtl ? 'rtl' : 'ltr'"
        role="dialog"
        aria-modal="true"
        aria-labelledby="colony-guidance-title"
      >
      <header class="flex shrink-0 items-start justify-between gap-3 border-b border-border px-4 py-3">
        <div class="min-w-0">
          <h2 id="colony-guidance-title" class="text-sm font-semibold">
            {{ labels.title }}
          </h2>
          <p class="mt-1 text-xs text-muted">
            {{ labels.subtitle }}
          </p>
          <p v-if="contextSummary" class="mt-1 truncate text-xs font-medium text-primary">
            {{ contextSummary }}
          </p>
        </div>
        <div class="flex shrink-0 items-center gap-2">
          <button
            type="button"
            class="rounded-lg border border-border px-2.5 py-1.5 text-xs hover:bg-slate-100 disabled:opacity-50 dark:hover:bg-slate-800"
            :disabled="loading || executing"
            :title="labels.refresh"
            @click="loadGuidance"
          >
            {{ labels.refresh }}
          </button>
          <button
            type="button"
            class="flex h-8 w-8 items-center justify-center rounded-lg border border-border text-lg hover:bg-slate-100 dark:hover:bg-slate-800"
            :aria-label="labels.close"
            :title="labels.close"
            @click="$emit('close')"
          >
            ×
          </button>
        </div>
      </header>

      <nav class="flex shrink-0 gap-2 border-b border-border px-4 py-2" aria-label="Colony workspace sections">
        <button type="button" class="rounded-lg px-3 py-2 text-xs font-semibold transition" :class="activeTab === 'guidance' ? 'bg-primary/10 text-primary' : 'text-muted hover:bg-hover'" :aria-pressed="activeTab === 'guidance'" @click="activeTab = 'guidance'">
          {{ labels.workspaceGuidance || 'Development Guidance' }}
        </button>
        <button type="button" class="rounded-lg px-3 py-2 text-xs font-semibold transition" :class="activeTab === 'analysis' ? 'bg-primary/10 text-primary' : 'text-muted hover:bg-hover'" :aria-pressed="activeTab === 'analysis'" @click="activeTab = 'analysis'">
          {{ labels.workspaceAnalysis || 'PB Analysis & Pali' }}
        </button>
      </nav>

      <div v-if="activeTab === 'guidance'" class="min-h-0 flex-1 space-y-3 overflow-y-auto p-4">
        <div v-if="loading" class="rounded-lg border border-border px-3 py-4 text-sm text-muted" role="status">
          {{ labels.loading }}
        </div>

        <div v-else-if="error" class="rounded-lg border border-red-200 bg-red-50 px-3 py-3 text-sm text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300" role="alert">
          {{ error }}
        </div>

        <template v-else-if="guidance">
          <div v-if="guidance.scope_note" class="rounded-lg border border-amber-300 bg-amber-50 px-3 py-2 text-xs text-amber-900 dark:border-amber-800 dark:bg-amber-950/20 dark:text-amber-200">
            {{ guidance.scope_note }}
          </div>

          <section class="space-y-2">
            <h3 class="text-xs font-semibold">{{ labels.assessment }}</h3>
            <p
              v-for="(line, index) in guidance.guidance || []"
              :key="index"
              class="text-sm leading-6 text-label"
            >
              {{ line }}
            </p>
          </section>

          <section v-if="guidance.backlog_summary" class="rounded-lg border border-border p-3">
            <h3 class="mb-2 text-xs font-semibold">{{ labels.summary }}</h3>
            <div class="grid grid-cols-2 gap-2 text-xs">
              <div>
                <span class="text-muted">{{ labels.itemCount }}</span>
                <strong class="ms-1">{{ guidance.backlog_summary.item_count ?? 0 }}</strong>
              </div>
              <div>
                <span class="text-muted">{{ labels.mapping }}</span>
                <strong class="ms-1">{{ guidance.mapping_status || labels.notApplicable }}</strong>
              </div>
            </div>
          </section>

          <section v-if="guidance.backlog_items?.length" class="space-y-2">
            <h3 class="text-xs font-semibold">{{ labels.selectPb }}</h3>
            <button
              v-for="item in guidance.backlog_items"
              :key="item.c_pb_id"
              type="button"
              class="flex w-full items-center justify-between gap-3 rounded-lg border px-3 py-2 text-start text-sm hover:border-primary"
              :class="selectedPbId === item.c_pb_id ? 'border-primary bg-primary/5' : 'border-border'"
              :disabled="loading || executing || functionLoading"
              @click="selectPb(item.c_pb_id)"
            >
              <span class="min-w-0">
                <span class="block truncate font-medium">{{ item.c_pb_title || item.c_pb_code }}</span>
                <span class="mt-0.5 block text-xs text-muted">{{ item.c_pb_code }} · {{ item.c_pb_status }}</span>
              </span>
              <span class="shrink-0 text-xs">{{ selectedPbId === item.c_pb_id ? labels.selected : labels.review }}</span>
            </button>
          </section>

          <section v-if="activeGuidance?.recommended_actions?.length" class="space-y-2">
            <h3 class="text-xs font-semibold">{{ labels.actions }}</h3>
            <article
              v-for="action in activeGuidance.recommended_actions"
              :key="action.action_code"
              class="rounded-lg border border-border p-3"
            >
              <div class="text-sm font-medium">{{ action.label || action.action_code }}</div>
              <p class="mt-1 text-xs text-muted">
                {{ labels.ruleRow }} {{ action.rule_row_no }}
                <span v-if="action.work_product"> · {{ action.work_product }}</span>
              </p>
              <button
                v-if="['RUN_COLONY_INCEPTION', 'CREATE_PRIMARY_USECASE'].includes(action.action_code)"
                type="button"
                class="mt-3 rounded-md bg-primary px-3 py-2 text-sm text-white disabled:opacity-50"
                :disabled="executing"
                @click="selectAction(action)"
              >
                {{ executing ? labels.processing : labels.selectExecute }}
              </button>
              <span v-else class="mt-3 inline-block rounded-md border border-border px-3 py-2 text-xs text-muted">
                {{ labels.reviewOnly }}
              </span>
            </article>
          </section>

          <section v-if="guidance.warnings?.length" class="rounded-lg border border-amber-300 p-3 dark:border-amber-800">
            <h3 class="mb-2 text-xs font-semibold">{{ labels.warnings }}</h3>
            <p v-for="(warning, index) in guidance.warnings" :key="index" class="text-xs leading-5 text-muted">
              {{ warning }}
            </p>
          </section>

          <p v-if="result" class="rounded-lg border border-border p-3 text-sm" role="status">
            {{ result.result?.message || result.result?.status || result.status }}
          </p>

          <p v-if="guidance.mutation_performed" class="text-xs text-muted">
            {{ labels.readOnlyNotice }}
          </p>
        </template>

        <div v-else class="text-sm text-muted">{{ labels.empty }}</div>
      </div>

      <div v-else class="min-h-0 flex-1 space-y-3 overflow-y-auto p-4">
        <section class="rounded-xl border border-border p-4">
          <div class="flex flex-wrap items-start justify-between gap-3">
            <div class="min-w-0">
              <h3 class="text-sm font-semibold">{{ labels.workspaceAnalysis || 'PB Analysis & Pali Analyst' }}</h3>
              <p class="mt-1 text-xs leading-5 text-muted">{{ labels.analysisDescription || 'Run the registered Colony guidance Panel Function for the selected Product Backlog. Its configured output and Pali Analyst are displayed below.' }}</p>
              <p class="mt-2 text-xs font-medium text-primary">{{ selectedPbId ? 'PB #' + selectedPbId : (labels.noPbSelected || 'Select a Product Backlog first.') }}</p>
            </div>
            <button v-if="functionInputs.length === 0" type="button" class="shrink-0 rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white transition hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50" :disabled="!selectedPbId || !canRunFunction || functionLoading" @click="$emit('run-function', selectedPbId)">
              {{ functionLoading ? (labels.processing || 'Processing...') : (labels.runFunction || 'Run Colony Guidance Function') }}
            </button>
          </div>
          <form v-if="functionInputs.length" class="mt-4 space-y-3" @submit.prevent="$emit('submit-function-inputs')">
            <div v-for="parameter in functionInputs" :key="parameter.name" class="space-y-1">
              <label :for="'colony-function-' + parameter.name" class="block text-xs font-semibold text-label">
                {{ functionInputLabels[parameter.name] || parameter.name }}
                <span v-if="parameter.required" class="text-red-500">*</span>
              </label>
              <input
                :id="'colony-function-' + parameter.name"
                :type="inputType(parameter)"
                :checked="inputType(parameter) === 'checkbox' ? functionInputValues[parameter.name] === true : undefined"
                :value="inputType(parameter) === 'checkbox' ? undefined : functionInputValues[parameter.name]"
                :required="parameter.required && inputType(parameter) !== 'checkbox'"
                class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label outline-none focus:border-primary"
                @input="updateInput(parameter, $event)"
                @change="updateInput(parameter, $event)"
              />
            </div>
            <div class="flex justify-end">
              <button type="submit" class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white disabled:opacity-50" :disabled="functionLoading">
                {{ functionLoading ? (labels.processing || 'Processing...') : (labels.runFunction || 'Run Colony Guidance Function') }}
              </button>
            </div>
          </form>
          <p v-if="!hasSelectedRecord" class="mt-3 text-xs text-muted">{{ labels.selectGridRecord || 'Select a Grid record to execute this Panel Function.' }}</p>
          <p v-else-if="!canRunFunction" class="mt-3 text-xs text-muted">{{ labels.functionUnavailable || 'The registered Colony Guidance Panel Function is not available for this Cartable or user.' }}</p>
          <p v-if="functionError" class="mt-3 rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-xs text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300" role="alert">{{ functionError }}</p>
        </section>

        <div v-if="functionLoading && !functionResult" class="rounded-lg border border-border px-4 py-6 text-sm text-muted" role="status" aria-live="polite">{{ labels.processing || 'Executing Colony guidance...' }}</div>
        <FunctionResultViewer
          v-else-if="functionResult"
          :result="functionResult?.result ?? null"
          :display="functionResult?.display ?? null"
          :loading="functionLoading"
          :error="functionError || null"
          :title="functionResult?.display?.title || labels.workspaceAnalysis || 'Colony PB Analysis'"
          :auto-open-pali-analyst="true"
        />
        <div v-else-if="!functionError" class="rounded-lg border border-dashed border-border px-4 py-8 text-center text-sm text-muted">{{ labels.analysisEmpty || 'Run the Colony Guidance Function to load its structured report and Pali Analyst.' }}</div>
      </div>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'
import { languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import FunctionResultViewer from '@/components/common/function_result_viewer.vue'

const props = defineProps({
  context: { type: Object, required: true },
  functionResult: { type: Object, default: null },
  functionLoading: { type: Boolean, default: false },
  functionError: { type: String, default: null },
  functionInputs: { type: Array, default: () => [] },
  functionInputValues: { type: Object, default: () => ({}) },
  functionInputLabels: { type: Object, default: () => ({}) },
  canRunFunction: { type: Boolean, default: false },
  hasSelectedRecord: { type: Boolean, default: false },
  initialTab: { type: String, default: 'guidance' }
})

const emit = defineEmits(['close', 'completed', 'run-function', 'submit-function-inputs', 'update-function-input', 'pb-selected'])
const { translate, currentLanguage } = useTranslation()
const labels = ref({})
const activeTab = ref(props.initialTab === 'analysis' ? 'analysis' : 'guidance')
const guidance = ref(null)
const selectedGuidance = ref(null)
const selectedPbId = ref(null)
const loading = ref(false)
const executing = ref(false)
const error = ref(null)
const result = ref(null)
let requestSequence = 0

const isRtl = computed(() => languageMeta.value?.is_rtl === true)
const activeGuidance = computed(() => selectedGuidance.value || guidance.value)

function inputType(parameter) {
  const control = String(parameter.control || '').toLowerCase()
  if (control === 'checkbox' || control === 'boolean') return 'checkbox'
  if (control === 'date') return 'date'
  if (control === 'number') return 'number'
  const type = String(parameter.type || '').toLowerCase()
  if (/^(smallint|integer|bigint|numeric|decimal|real|double precision)/.test(type)) return 'number'
  if (type === 'date') return 'date'
  if (type === 'boolean') return 'checkbox'
  return 'text'
}

function updateInput(parameter, event) {
  const value = inputType(parameter) === 'checkbox'
    ? event.target.checked
    : event.target.value
  emit('update-function-input', { name: parameter.name, value })
}

const contextSummary = computed(() => {
  const context = props.context || {}
  return context.context_type === 'SB'
    ? [context.context_label, context.sb_code || context.sb_id].filter(Boolean).join(' · ')
    : context.context_type === 'PB'
      ? [context.context_label, context.pb_code || context.pb_id].filter(Boolean).join(' · ')
      : context.project_name || context.project_code || ''
})

const LABEL_CODES = {
  title: 'pulsar.colony.guidance.title',
  subtitle: 'pulsar.colony.guidance.subtitle',
  refresh: 'pulsar.colony.guidance.refresh',
  close: 'pulsar.colony.guidance.close',
  loading: 'pulsar.colony.guidance.loading',
  assessment: 'pulsar.colony.guidance.assessment',
  summary: 'pulsar.colony.guidance.summary',
  itemCount: 'pulsar.colony.guidance.item_count',
  mapping: 'pulsar.colony.guidance.mapping',
  notApplicable: 'pulsar.colony.guidance.not_applicable',
  selectPb: 'pulsar.colony.guidance.select_pb',
  selected: 'pulsar.colony.guidance.selected',
  review: 'pulsar.colony.guidance.review',
  ruleRow: 'pulsar.colony.guidance.rule_row',
  actions: 'pulsar.colony.guidance.actions',
  processing: 'pulsar.colony.guidance.processing',
  selectExecute: 'pulsar.colony.guidance.select_execute',
  reviewOnly: 'pulsar.colony.guidance.review_only',
  warnings: 'pulsar.colony.guidance.warnings',
  readOnlyNotice: 'pulsar.colony.guidance.read_only_notice',
  empty: 'pulsar.colony.guidance.empty',
  confirm: 'pulsar.colony.guidance.confirm',
  workspaceGuidance: 'pulsar.colony.workspace.guidance',
  workspaceAnalysis: 'pulsar.colony.workspace.analysis',
  analysisDescription: 'pulsar.colony.workspace.analysis_description',
  runFunction: 'pulsar.colony.workspace.run_function',
  noPbSelected: 'pulsar.colony.workspace.no_pb_selected',
  selectGridRecord: 'pulsar.colony.workspace.select_grid_record',
  functionUnavailable: 'pulsar.colony.workspace.function_unavailable',
  analysisEmpty: 'pulsar.colony.workspace.analysis_empty'
}

async function loadLabels() {
  const entries = await Promise.all(
    Object.entries(LABEL_CODES).map(async ([key, code]) => [
      key,
      await translate(code, currentLanguage.value)
    ])
  )
  labels.value = Object.fromEntries(entries)
}

function requestParams(pbId = null) {
  return {
    pb_id: pbId || props.context.pb_id || undefined,
    sb_id: props.context.sb_id || undefined,
    context_type: props.context.context_type === 'SB'
      ? 'SB'
      : (pbId || props.context.pb_id) ? 'PB' : props.context.context_type,
    page_key: props.context.page_key
  }
}

async function loadGuidance() {
  const projectId = Number(props.context?.project_id)
  if (!Number.isInteger(projectId) || projectId < 1) {
    error.value = 'A valid Colony project context is required.'
    return
  }

  const sequence = ++requestSequence
  loading.value = true
  error.value = null
  result.value = null
  selectedGuidance.value = null
  selectedPbId.value = props.context.pb_id || null

  try {
    const response = await axios.get(
      `/colony/projects/${projectId}/development-options`,
      { params: requestParams() }
    )
    if (sequence === requestSequence) guidance.value = response.data
  } catch (err) {
    if (sequence === requestSequence) {
      error.value = err?.response?.data?.detail?.message ||
        err?.response?.data?.detail ||
        err?.message ||
        'Colony guidance request failed.'
    }
  } finally {
    if (sequence === requestSequence) loading.value = false
  }
}

async function selectPb(pbId) {
  if (loading.value || executing.value || props.functionLoading || !pbId) return
  emit('pb-selected', pbId)
  const sequence = ++requestSequence
  loading.value = true
  error.value = null
  selectedPbId.value = pbId
  selectedGuidance.value = null
  try {
    const response = await axios.get(
      `/colony/projects/${Number(props.context.project_id)}/development-options`,
      { params: requestParams(pbId) }
    )
    if (sequence === requestSequence) selectedGuidance.value = response.data
  } catch (err) {
    if (sequence === requestSequence) {
      error.value = err?.response?.data?.detail?.message ||
        err?.response?.data?.detail ||
        err?.message ||
        'Selected PB guidance request failed.'
    }
  } finally {
    if (sequence === requestSequence) loading.value = false
  }
}

async function selectAction(action) {
  if (!action?.action_code || executing.value) return
  const confirmed = window.confirm(
    `${labels.value.confirm || 'Execute the selected Colony action:'} ${action.label || action.action_code}?`
  )
  if (!confirmed) return

  executing.value = true
  error.value = null
  result.value = null
  try {
    const response = await axios.post(
      `/colony/projects/${Number(props.context.project_id)}/development-options/select`,
      {
        action_code: action.action_code,
        pb_id: selectedPbId.value,
        sb_id: props.context.sb_id || null,
        context_type: props.context.context_type === 'SB'
          ? 'SB'
          : selectedPbId.value ? 'PB' : props.context.context_type,
        page_key: props.context.page_key
      }
    )
    await loadGuidance()
    result.value = response.data
    emit('completed', response.data)
  } catch (err) {
    error.value = err?.response?.data?.detail?.message ||
      err?.response?.data?.detail ||
      err?.message ||
      'Colony action failed.'
  } finally {
    executing.value = false
  }
}

watch(() => props.context, loadGuidance, { deep: true })
watch(() => props.initialTab, value => {
  activeTab.value = value === 'analysis' ? 'analysis' : 'guidance'
})
watch(currentLanguage, loadLabels)
onMounted(async () => {
  await loadLabels()
  await loadGuidance()
})
</script>
