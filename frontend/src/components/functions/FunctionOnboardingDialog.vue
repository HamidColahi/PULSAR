<!--
 File: Pulsar/frontend/src/components/functions/FunctionOnboardingDialog.vue
 Description: Read-only Function Onboarding validation report
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
 Last Modified: 2026-12-04 (Asia/Baku)
-->
<template>
  <Teleport to="body">
    <div
      v-if="open"
      class="fixed inset-0 z-[130] flex items-center justify-center bg-slate-950/55 p-3 backdrop-blur-[2px]"
      :dir="languageMeta?.is_rtl === true ? 'rtl' : 'ltr'"
      role="presentation"
      @click.self="close"
    >
      <section
        class="flex max-h-[92vh] w-full max-w-4xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
        role="dialog"
        aria-modal="true"
        :aria-label="labels.title"
      >
        <header class="flex items-center justify-between gap-3 border-b border-border px-4 py-3">
          <div class="min-w-0">
            <h2 class="truncate text-sm font-bold text-label">{{ labels.title }}</h2>
            <p class="mt-1 truncate text-xs text-muted">{{ functionName }}</p>
          </div>
          <button
            type="button"
            class="rounded-lg border border-border px-3 py-1.5 text-xs text-label hover:border-primary"
            @click="close"
          >
            {{ labels.close }}
          </button>
        </header>

        <div class="min-h-0 flex-1 space-y-3 overflow-y-auto p-4">
          <div v-if="loading" class="rounded-lg border border-border px-3 py-5 text-center text-sm text-muted" role="status">
            {{ labels.loading }}
          </div>

          <div v-else-if="error" class="rounded-lg border border-red-300 bg-red-50 px-3 py-3 text-sm text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300" role="alert">
            {{ error }}
          </div>

          <template v-else-if="report">
            <div class="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-border px-3 py-2">
              <div class="text-xs text-muted">
                {{ report.function?.schema_name }}.{{ report.function?.function_name }}
                <span v-if="report.function?.c_pb_id"> · PB {{ report.function.c_pb_id }}</span>
              </div>
              <span
                class="rounded-full border px-2.5 py-1 text-[10px] font-bold"
                :class="statusClass(report.status)"
              >
                {{ report.status }}
              </span>
            </div>

            <section class="space-y-2">
              <h3 class="text-xs font-bold text-label">{{ labels.checks }}</h3>
              <article
                v-for="check in report.checks || []"
                :key="check.code"
                class="rounded-lg border border-border p-3"
              >
                <div class="flex flex-wrap items-center justify-between gap-2">
                  <span class="text-xs font-semibold text-label">{{ check.code }}</span>
                  <span class="text-[10px] font-bold" :class="statusTextClass(check.status)">
                    {{ check.status }}
                  </span>
                </div>
                <p class="mt-1 text-xs leading-5 text-muted">{{ check.message }}</p>
                <pre
                  v-if="check.details || check.expected || check.actual"
                  class="mt-2 overflow-x-auto rounded-md bg-surface-secondary p-2 text-[10px] leading-4 text-muted"
                >{{ JSON.stringify(check.details || { expected: check.expected, actual: check.actual }, null, 2) }}</pre>
              </article>
            </section>

            <section v-if="report.developer_questions?.length" class="space-y-2">
              <h3 class="text-xs font-bold text-label">{{ labels.developerInput }}</h3>
              <article
                v-for="question in report.developer_questions"
                :key="question.code"
                class="rounded-lg border border-amber-300/70 bg-amber-50/50 p-3 dark:border-amber-900/60 dark:bg-amber-950/10"
              >
                <div class="text-xs font-semibold text-label">{{ question.code }}</div>
                <p class="mt-1 text-xs leading-5 text-muted">{{ question.question }}</p>
              </article>
            </section>

            <div class="rounded-lg border border-border bg-surface-secondary px-3 py-2 text-xs leading-5 text-muted">
              {{ report.next_step }}
            </div>

            <div class="flex flex-wrap gap-2 text-[10px] text-muted">
              <span>{{ labels.noExecution }}: {{ report.execution_performed ? labels.yes : labels.no }}</span>
              <span>·</span>
              <span>{{ labels.noMutation }}: {{ report.database_mutations_performed ? labels.yes : labels.no }}</span>
            </div>
          </template>
        </div>

        <footer class="flex justify-between gap-2 border-t border-border px-4 py-3">
          <button
            type="button"
            class="rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary"
            :disabled="loading"
            @click="validate"
          >
            {{ labels.validate }}
          </button>
          <button
            type="button"
            class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white hover:opacity-90"
            @click="close"
          >
            {{ labels.close }}
          </button>
        </footer>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
import { ref, watch, onMounted } from 'vue'
import axios from '@/utils/axiosInstance'
import { language, languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  open: { type: Boolean, default: false },
  functionName: { type: String, default: null },
  pageKey: { type: String, default: null },
  selectedPbId: { type: [Number, String], default: null }
})

const emit = defineEmits(['close'])
const { translate } = useTranslation()

const loading = ref(false)
const error = ref(null)
const report = ref(null)
const labels = ref({
  title: 'Function Onboarding Manager',
  close: 'Close',
  loading: 'Validating Function metadata...',
  checks: 'Validation Checks',
  developerInput: 'Developer Input Required',
  noExecution: 'Function execution performed',
  noMutation: 'Database mutations performed',
  validate: 'Validate Function',
  yes: 'Yes',
  no: 'No',
  contextRequired: 'Function identity and source page context are required.',
  failed: 'Function Onboarding validation failed.'
})

async function loadLabels() {
  const definitions = {
    title: ['pulsar.function.onboarding.title', 'Function Onboarding Manager'],
    close: ['pulsar.function.onboarding.close', 'Close'],
    loading: ['pulsar.function.onboarding.loading', 'Validating Function metadata...'],
    checks: ['pulsar.function.onboarding.checks', 'Validation Checks'],
    developerInput: ['pulsar.function.onboarding.developer_input', 'Developer Input Required'],
    noExecution: ['pulsar.function.onboarding.execution_performed', 'Function execution performed'],
    noMutation: ['pulsar.function.onboarding.mutations_performed', 'Database mutations performed'],
    validate: ['pulsar.function.onboarding.validate', 'Validate Function'],
    yes: ['pulsar.function.onboarding.yes', 'Yes'],
    no: ['pulsar.function.onboarding.no', 'No'],
    contextRequired: ['pulsar.function.onboarding.context_required', 'Function identity and source page context are required.'],
    failed: ['pulsar.function.onboarding.failed', 'Function Onboarding validation failed.']
  }
  for (const [name, [key, fallback]] of Object.entries(definitions)) {
    const value = await translate(key, language.value)
    labels.value[name] = value && value !== key ? value : fallback
  }
}

function close() {
  emit('close')
}

function statusClass(status) {
  if (status === 'INVALID') return 'border-red-300 bg-red-50 text-red-700 dark:border-red-900 dark:bg-red-950/30 dark:text-red-300'
  if (status === 'NEEDS_DEVELOPER_INPUT') return 'border-amber-300 bg-amber-50 text-amber-800 dark:border-amber-900 dark:bg-amber-950/30 dark:text-amber-300'
  return 'border-emerald-300 bg-emerald-50 text-emerald-700 dark:border-emerald-900 dark:bg-emerald-950/30 dark:text-emerald-300'
}

function statusTextClass(status) {
  if (status === 'BLOCKED') return 'text-red-600 dark:text-red-400'
  if (status === 'NEEDS_DEVELOPER_INPUT') return 'text-amber-700 dark:text-amber-400'
  if (status === 'WARNING') return 'text-amber-700 dark:text-amber-400'
  return 'text-emerald-700 dark:text-emerald-400'
}

async function validate() {
  if (loading.value) return
  if (!props.functionName || !props.pageKey) {
    error.value = labels.value.contextRequired
    return
  }

  loading.value = true
  error.value = null
  report.value = null

  try {
    const response = await axios.post('/functions/onboarding/validate', {
      function_name: props.functionName,
      page_key: props.pageKey,
      selected_pb_id: props.selectedPbId ? Number(props.selectedPbId) : null
    })
    report.value = response.data
  } catch (err) {
    const detail = err?.response?.data?.detail
    error.value = typeof detail === 'string'
      ? detail
      : detail?.message || (detail ? JSON.stringify(detail) : null) ||
        err?.message || labels.value.failed
  } finally {
    loading.value = false
  }
}

watch(
  () => [props.open, props.functionName, props.pageKey, props.selectedPbId],
  async ([isOpen]) => {
    if (isOpen) await validate()
  }
)

watch(language, loadLabels)
onMounted(loadLabels)
</script>
