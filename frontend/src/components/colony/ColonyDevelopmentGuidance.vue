<!--
 File: Pulsar/frontend/src/components/colony/ColonyDevelopmentGuidance.vue
 Description: Developer-facing view of authoritative Colony guidance and PB selection
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
 Last Modified: 2026-12-02 (Asia/Baku)
-->
<template>
  <section
    class="mb-3 shrink-0 rounded-xl border border-border bg-panel p-3"
    :dir="isRtl ? 'rtl' : 'ltr'"
    aria-labelledby="colony-guidance-title"
  >
    <header class="mb-3 flex flex-wrap items-center justify-between gap-2">
      <div>
        <h2 id="colony-guidance-title" class="text-sm font-semibold">
          {{ labels.title }}
        </h2>
        <p class="mt-1 text-xs text-muted">
          {{ labels.subtitle }}
        </p>
      </div>
      <button
        type="button"
        class="rounded-md border border-border px-3 py-1.5 text-xs hover:bg-slate-100 disabled:opacity-50 dark:hover:bg-slate-800"
        :disabled="loading"
        @click="loadGuidance()"
      >
        {{ labels.refresh }}
      </button>
    </header>

    <p v-if="loading" class="text-sm text-muted" role="status">
      {{ labels.loading }}
    </p>
    <p v-else-if="error" class="rounded-lg border border-red-200 px-3 py-2 text-sm text-red-600" role="alert">
      {{ error }}
    </p>

    <template v-else-if="guidance">
      <div class="mb-3 flex flex-wrap gap-2 text-xs">
        <span class="rounded-md bg-slate-100 px-2 py-1 dark:bg-slate-800">
          {{ labels.mode }}: {{ guidance.mode || '-' }}
        </span>
        <span class="rounded-md bg-slate-100 px-2 py-1 dark:bg-slate-800">
          {{ labels.pbCount }}: {{ guidance.backlog_summary?.item_count ?? 0 }}
        </span>
        <span class="rounded-md bg-slate-100 px-2 py-1 dark:bg-slate-800">
          {{ labels.source }}: {{ guidance.guidance_source }}
        </span>
      </div>

      <ul v-if="Array.isArray(guidance.guidance)" class="mb-3 list-disc space-y-1 ps-5 text-sm">
        <li v-for="(line, index) in guidance.guidance" :key="index">{{ line }}</li>
      </ul>

      <div v-if="guidance.backlog_items?.length" class="space-y-2">
        <h3 class="text-xs font-semibold">{{ labels.selectPb }}</h3>
        <button
          v-for="item in guidance.backlog_items"
          :key="item.c_pb_id"
          type="button"
          class="flex w-full items-center justify-between gap-3 rounded-lg border px-3 py-2 text-start text-sm hover:border-primary"
          :class="selectedPbId === item.c_pb_id ? 'border-primary bg-primary/5' : 'border-border'"
          :disabled="loading"
          @click="selectPb(item.c_pb_id)"
        >
          <span class="min-w-0">
            <span class="block truncate font-medium">{{ item.c_pb_title || item.c_pb_code }}</span>
            <span class="mt-0.5 block text-xs text-muted">{{ item.c_pb_code }} · {{ item.c_pb_status }}</span>
          </span>
          <span class="shrink-0 text-xs">{{ selectedPbId === item.c_pb_id ? labels.selected : labels.review }}</span>
        </button>
      </div>

      <div v-if="selectedGuidance" class="mt-3 rounded-lg border border-border p-3">
        <h3 class="mb-2 text-xs font-semibold">{{ labels.recommendedOptions }}</h3>
        <ul v-if="selectedGuidance.recommended_actions?.length" class="space-y-2">
          <li v-for="action in selectedGuidance.recommended_actions" :key="action.action_code">
            <button
              type="button"
              class="w-full rounded-lg border px-3 py-2 text-start text-sm"
              :class="selectedActionCode === action.action_code ? 'border-primary bg-primary/5' : 'border-border'"
              @click="selectedActionCode = action.action_code"
            >
              <span class="block font-medium">{{ action.label || action.action_code }}</span>
              <span class="mt-1 block text-xs text-muted">
                {{ labels.ruleRow }}: {{ action.rule_row_no ?? '-' }}
                <span v-if="action.work_product"> · {{ action.work_product }}</span>
              </span>
            </button>
          </li>
        </ul>
        <p v-else class="text-sm text-muted">{{ labels.noOptions }}</p>
        <p class="mt-3 rounded-md bg-amber-50 px-3 py-2 text-xs text-amber-900 dark:bg-amber-950/30 dark:text-amber-200">
          {{ labels.readOnlyNotice }}
        </p>
      </div>

      <p v-if="guidance.warnings?.length" class="mt-3 text-xs text-amber-700 dark:text-amber-300">
        {{ guidance.warnings.join(' ') }}
      </p>
    </template>
  </section>
</template>

<script setup>
import { onMounted, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'
import { languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  projectId: { type: [Number, String], required: true }
})

const { translate } = useTranslation()
const labels = ref({})
const guidance = ref(null)
const selectedGuidance = ref(null)
const selectedPbId = ref(null)
const selectedActionCode = ref(null)
const loading = ref(false)
const error = ref(null)
const isRtl = languageMeta?.is_rtl === true

const LABEL_KEYS = {
  title: 'colony_development_guidance',
  subtitle: 'colony_guidance_authoritative_subtitle',
  refresh: 'refresh',
  loading: 'loading',
  mode: 'mode',
  pbCount: 'product_backlog_count',
  source: 'source',
  selectPb: 'select_product_backlog_item',
  selected: 'selected',
  review: 'review',
  recommendedOptions: 'recommended_actions',
  ruleRow: 'table_1_row',
  noOptions: 'no_recommended_actions',
  readOnlyNotice: 'colony_guidance_read_only_notice'
}

async function loadLabels() {
  const entries = await Promise.all(
    Object.entries(LABEL_KEYS).map(async ([key, itemCode]) => [
      key,
      await translate(itemCode)
    ])
  )
  labels.value = Object.fromEntries(entries)
}

async function requestGuidance(pbId = null) {
  const response = await axios.get(
    `/colony/projects/${encodeURIComponent(props.projectId)}/development-options`,
    { params: pbId ? { pb_id: pbId } : {} }
  )
  return response.data
}

async function loadGuidance() {
  if (!props.projectId || loading.value) return
  loading.value = true
  error.value = null
  selectedGuidance.value = null
  selectedPbId.value = null
  selectedActionCode.value = null

  try {
    guidance.value = await requestGuidance()
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Colony guidance request failed.'
  } finally {
    loading.value = false
  }
}

async function selectPb(pbId) {
  if (loading.value || !pbId) return
  loading.value = true
  error.value = null
  selectedPbId.value = pbId
  selectedActionCode.value = null

  try {
    selectedGuidance.value = await requestGuidance(pbId)
  } catch (err) {
    selectedGuidance.value = null
    error.value = err?.response?.data?.detail || err?.message || 'Selected item guidance failed.'
  } finally {
    loading.value = false
  }
}

watch(() => props.projectId, loadGuidance)
onMounted(async () => {
  await loadLabels()
  await loadGuidance()
})
</script>
