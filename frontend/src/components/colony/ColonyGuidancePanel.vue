<!--
 File: Pulsar/frontend/src/components/colony/ColonyGuidancePanel.vue
 Description: Developer selection panel for authoritative Colony guidance
 Last Modified: 2026-12-02 (Asia/Baku)
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <section class="mb-3 rounded-xl border border-border bg-panel p-3" dir="auto">
    <header class="mb-2 flex items-center justify-between gap-2">
      <div>
        <h2 class="text-sm font-semibold">{{ labels.title }}</h2>
        <p class="mt-1 text-xs text-muted">{{ labels.subtitle }}</p>
      </div>
      <button
        type="button"
        class="rounded-md border border-border px-3 py-1.5 text-xs disabled:opacity-50"
        :disabled="loading || executing"
        @click="loadGuidance"
      >
        {{ labels.refresh }}
      </button>
    </header>

    <p v-if="loading" class="text-sm text-muted" role="status">{{ labels.loading }}</p>
    <p v-else-if="error" class="text-sm text-red-600" role="alert">{{ error }}</p>

    <template v-else-if="guidance">
      <p v-for="(line, index) in activeGuidance?.guidance || []" :key="index" class="mb-1 text-sm text-muted">
        {{ line }}
      </p>

      <div v-if="guidance.backlog_items?.length" class="mt-3 space-y-2">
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
      </div>

      <div
        v-for="action in activeGuidance?.recommended_actions || []"
        :key="action.action_code"
        class="mt-3 rounded-lg border border-border p-3"
      >
        <div class="text-sm font-medium">{{ action.label || action.action_code }}</div>
        <div class="mt-1 text-xs text-muted">
          {{ labels.ruleRow }} {{ action.rule_row_no }}
          <span v-if="action.work_product"> · {{ action.work_product }}</span>
        </div>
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
      </div>

      <p
        v-if="!(activeGuidance?.recommended_actions || []).length && !guidance.backlog_items?.length"
        class="mt-2 text-xs text-muted"
      >
        {{ labels.noAction }}
      </p>
      <p
        v-else-if="guidance.backlog_items?.length && !selectedGuidance"
        class="mt-2 text-xs text-muted"
      >
        {{ labels.selectInception }}
      </p>

      <p v-if="result" class="mt-3 rounded-lg border border-border p-3 text-sm" role="status">
        {{ result.result?.message || result.status }}
      </p>
    </template>
  </section>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  projectId: { type: [Number, String], required: true }
})

const emit = defineEmits(['completed'])
const { translate, currentLanguage } = useTranslation()
const labels = ref({})
const guidance = ref(null)
const selectedGuidance = ref(null)
const selectedPbId = ref(null)
const activeGuidance = computed(() => selectedGuidance.value || guidance.value)
const loading = ref(false)
const executing = ref(false)
const error = ref(null)
const result = ref(null)

const LABEL_CODES = {
  title: 'pulsar.colony.guidance.title',
  subtitle: 'pulsar.colony.guidance.subtitle',
  refresh: 'pulsar.colony.guidance.refresh',
  loading: 'pulsar.colony.guidance.loading',
  selectPb: 'pulsar.colony.guidance.select_pb',
  selected: 'pulsar.colony.guidance.selected',
  review: 'pulsar.colony.guidance.review',
  ruleRow: 'pulsar.colony.guidance.rule_row',
  processing: 'pulsar.colony.guidance.processing',
  selectExecute: 'pulsar.colony.guidance.select_execute',
  reviewOnly: 'pulsar.colony.guidance.review_only',
  noAction: 'pulsar.colony.guidance.no_action',
  selectInception: 'pulsar.colony.guidance.select_inception',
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

async function loadGuidance() {
  const projectId = Number(props.projectId)
  if (!Number.isInteger(projectId) || projectId < 1) return

  loading.value = true
  error.value = null
  result.value = null
  selectedGuidance.value = null
  selectedPbId.value = null
  try {
    const response = await axios.get(
      `/colony/projects/${projectId}/development-options`
    )
    guidance.value = response.data
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Colony guidance request failed.'
  } finally {
    loading.value = false
  }
}

async function selectPb(pbId) {
  if (loading.value || executing.value || !pbId) return
  loading.value = true
  error.value = null
  selectedPbId.value = pbId
  selectedGuidance.value = null
  try {
    const response = await axios.get(
      `/colony/projects/${Number(props.projectId)}/development-options`,
      { params: { pb_id: pbId } }
    )
    selectedGuidance.value = response.data
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Selected PB guidance request failed.'
  } finally {
    loading.value = false
  }
}

async function selectAction(action) {
  if (!action?.action_code || executing.value) return
  const confirmPrefix = labels.value.confirm || 'Execute the selected Colony action:'
  const confirmed = window.confirm(
    `${confirmPrefix} ${action.label || action.action_code}?`
  )
  if (!confirmed) return

  executing.value = true
  error.value = null
  result.value = null
  try {
    const response = await axios.post(
      `/colony/projects/${Number(props.projectId)}/development-options/select`,
      { action_code: action.action_code, pb_id: selectedPbId.value }
    )
    const actionResult = response.data
    await loadGuidance()
    result.value = actionResult
    emit('completed', actionResult)
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Colony action failed.'
  } finally {
    executing.value = false
  }
}

watch(() => props.projectId, loadGuidance)
watch(currentLanguage, loadLabels)
onMounted(async () => {
  await loadLabels()
  await loadGuidance()
})
</script>
