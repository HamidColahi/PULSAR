<!--
 File: frontend/src/components/colony/ColonyGuidancePanel.vue
 Description: Context-aware floating Colony guidance workspace
 Last Modified: 2026-12-03 (Asia/Baku)
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <Teleport to="body">
    <aside
      class="fixed end-4 top-20 z-[85] flex max-h-[calc(100vh-6rem)] w-[min(38rem,calc(100vw-2rem))] flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
      :dir="isRtl ? 'rtl' : 'ltr'"
      role="dialog"
      aria-modal="false"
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

      <div class="min-h-0 flex-1 space-y-3 overflow-y-auto p-4">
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
              :disabled="loading || executing"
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
    </aside>
  </Teleport>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'
import { languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  context: { type: Object, required: true }
})

const emit = defineEmits(['close', 'completed'])
const { translate, currentLanguage } = useTranslation()
const labels = ref({})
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
  confirm: 'pulsar.colony.guidance.confirm'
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
  if (loading.value || executing.value || !pbId) return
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
watch(currentLanguage, loadLabels)
onMounted(async () => {
  await loadLabels()
  await loadGuidance()
})
</script>
