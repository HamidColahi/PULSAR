<!--
 File: Pulsar/frontend/src/components/functions/FunctionOnboardingDialog.vue
 Description: Function Onboarding validation and automatic metadata provisioning
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
 Last Modified: 2026-12-09 (Asia/Baku)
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

            <section v-if="bindingTargets.length" class="space-y-3 rounded-lg border border-border p-3">
              <div>
                <h3 class="text-xs font-bold text-label">{{ labels.parameterBindings }}</h3>
                <p class="mt-1 text-xs leading-5 text-muted">{{ labels.bindingHelp }}</p>
              </div>

              <label class="block space-y-1">
                <span class="text-xs font-semibold text-label">{{ labels.targetCartable }}</span>
                <select
                  v-model="selectedCartableKey"
                  class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"
                  @change="initializeBindingDrafts"
                >
                  <option value="">{{ labels.selectTarget }}</option>
                  <option
                    v-for="target in bindingTargets"
                    :key="target.cartable_key"
                    :value="target.cartable_key"
                    :disabled="target.panel_type !== 'FUNCTION' || target.panel_state !== 'active'"
                  >
                    {{ target.cartable_key }} ({{ target.panel_type }} / {{ target.panel_state }})
                  </option>
                </select>
              </label>

              <template v-if="selectedBindingTarget">
                <p
                  v-if="selectedBindingTarget.panel_type !== 'FUNCTION' || selectedBindingTarget.panel_state !== 'active'"
                  class="text-xs text-amber-700 dark:text-amber-400"
                >
                  {{ labels.panelMustBeActive }}
                </p>
                <p
                  v-else-if="!selectedBindingTarget.missing_required_parameters?.length"
                  class="text-xs text-emerald-700 dark:text-emerald-400"
                >
                  {{ labels.allRequiredBound }}
                </p>

                <article
                  v-for="parameter in bindingParameters"
                  :key="parameter.name"
                  class="space-y-2 rounded-lg border border-border p-3"
                >
                  <div class="flex items-center justify-between gap-2">
                    <div class="text-xs font-semibold text-label">
                      {{ parameter.name }} · {{ parameter.type }}
                      <span v-if="parameter.required">· {{ labels.required }}</span>
                      <span v-else>· {{ labels.optional }}</span>
                    </div>
                    <label v-if="!parameter.required" class="flex items-center gap-1 text-[11px] text-muted">
                      <input v-model="bindingDrafts[parameter.name].enabled" type="checkbox" />
                      {{ labels.configureOptional }}
                    </label>
                  </div>
                  <template v-if="parameter.required || bindingDrafts[parameter.name].enabled">
                  <label class="block space-y-1">
                    <span class="text-[11px] text-muted">{{ labels.sourceType }}</span>
                    <select
                      v-model="bindingDrafts[parameter.name].source_type"
                      class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"
                    >
                      <option value="" disabled>{{ labels.selectSourceType }}</option>
                      <option value="SELECTED_RECORD">SELECTED_RECORD</option>
                      <option value="PARENT_RECORD">PARENT_RECORD</option>
                      <option value="RUNTIME_CONTEXT">RUNTIME_CONTEXT</option>
                      <option value="PROFILE">PROFILE</option>
                      <option value="STATIC">STATIC</option>
                      <option value="USER_INPUT">USER_INPUT</option>
                    </select>
                  </label>
                  <label
                    v-if="!['STATIC', 'USER_INPUT'].includes(bindingDrafts[parameter.name].source_type)"
                    class="block space-y-1"
                  >
                    <span class="text-[11px] text-muted">{{ labels.sourcePath }}</span>
                    <input
                      v-model="bindingDrafts[parameter.name].source_path"
                      type="text"
                      :placeholder="'field_name'"
                      class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"
                    />
                  </label>
                  <label
                    v-if="bindingDrafts[parameter.name].source_type === 'STATIC'"
                    class="block space-y-1"
                  >
                    <span class="text-[11px] text-muted">{{ labels.staticJsonValue }}</span>
                    <input
                      v-model="bindingDrafts[parameter.name].static_value"
                      type="text"
                      placeholder='e.g. 123 or "value"'
                      class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"
                    />
                  </label>
                  </template>
                </article>

                <div v-if="bindingApplyError" class="rounded-lg border border-red-300 px-3 py-2 text-xs text-red-700 dark:border-red-900 dark:text-red-300" role="alert">
                  {{ bindingApplyError }}
                </div>
                <div v-if="bindingApplyMessage" class="rounded-lg border border-emerald-300 px-3 py-2 text-xs text-emerald-700 dark:border-emerald-900 dark:text-emerald-300" role="status">
                  {{ bindingApplyMessage }}
                </div>

                <button
                  v-if="bindingParameters.length"
                  type="button"
                  class="rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white hover:opacity-90 disabled:opacity-50"
                  :disabled="!canApplyBindings || bindingApplying"
                  @click="applyBindings"
                >
                  {{ bindingApplying ? labels.applyingBindings : labels.applyBindings }}
                </button>
              </template>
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

            <section v-if="developerRequest" class="space-y-2 rounded-lg border border-border p-3">
              <div class="flex flex-wrap items-center justify-between gap-2">
                <span class="text-xs font-semibold text-label">{{ labels.requestSent }} #{{ developerRequest.request_no || '—' }}</span>
                <span class="text-[10px] font-bold text-muted">{{ labels.requestStatus }}: {{ developerRequest.request_status }}</span>
              </div>
              <div v-if="developerRequest.response_text" class="rounded-md bg-surface-secondary p-3">
                <div class="text-xs font-semibold text-label">{{ labels.developerResponse }}</div>
                <p class="mt-2 whitespace-pre-wrap text-xs leading-5 text-muted">{{ developerRequest.response_text }}</p>
              </div>
            </section>

            <div v-if="developerRequestError" class="rounded-lg border border-amber-300 px-3 py-2 text-xs text-amber-800 dark:border-amber-900 dark:text-amber-300">
              {{ developerRequestError }}
            </div>

            <div v-if="provisionMessage" class="rounded-lg border border-emerald-300 px-3 py-2 text-xs text-emerald-700 dark:border-emerald-900 dark:text-emerald-300" role="status">
              {{ provisionMessage }}
            </div>
            <div v-if="provisionError" class="rounded-lg border border-amber-300 px-3 py-2 text-xs text-amber-800 dark:border-amber-900 dark:text-amber-300" role="alert">
              {{ provisionError }}
            </div>
            <section v-if="provisionDetails.length" class="space-y-2 rounded-lg border border-amber-300/70 p-3 dark:border-amber-900/60">
              <h3 class="text-xs font-bold text-label">{{ labels.provisionUnresolvedDetails }}</h3>
              <article v-for="(item, index) in provisionDetails" :key="index" class="rounded-md bg-surface-secondary p-2 text-xs leading-5 text-muted">
                <div class="font-semibold text-label">{{ item.category }} · {{ item.code || item.cartable_key }} <span v-if="item.parameter_name">· {{ item.parameter_name }}</span></div>
                <p>{{ item.reason }}</p>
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
          <div class="flex flex-wrap gap-2">
            <button
              v-if="report"
              type="button"
              class="rounded-lg border border-primary px-3 py-2 text-xs font-semibold text-primary hover:bg-primary/5 disabled:opacity-50"
              :disabled="loading || provisioning || requestSending"
              @click="provisionAutomaticSetup"
            >
              {{ provisioning ? labels.provisioning : labels.provisionAutomatic }}
            </button>
            <button
              type="button"
              class="rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary"
              :disabled="loading || provisioning || requestSending"
              @click="validate"
            >
              {{ labels.validate }}
            </button>
            <button
              v-if="canSendDeveloperRequest"
              type="button"
              class="rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white hover:opacity-90 disabled:opacity-50"
              :disabled="requestSending"
              @click="sendDeveloperRequest"
            >
              {{ requestSending ? labels.sending : labels.sendRequest }}
            </button>
          </div>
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
import { ref, computed, watch, onMounted } from 'vue'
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
const developerRequest = ref(null)
const developerRequestError = ref(null)
const requestSending = ref(false)
const selectedCartableKey = ref('')
const bindingDrafts = ref({})
const bindingApplying = ref(false)
const bindingApplyError = ref(null)
const bindingApplyMessage = ref(null)
const provisioning = ref(false)
const provisionError = ref(null)
const provisionMessage = ref(null)
const provisionDetails = ref([])
const bindingTargets = computed(() => report.value?.binding_targets || [])
const selectedBindingTarget = computed(() =>
  bindingTargets.value.find(item => item.cartable_key === selectedCartableKey.value) || null
)
const bindingParameters = computed(() => {
  const target = selectedBindingTarget.value
  return [
    ...(target?.missing_required_parameters || []),
    ...(target?.optional_unbound_parameters || [])
  ]
})
const canApplyBindings = computed(() => {
  const target = selectedBindingTarget.value
  if (!target || target.panel_type !== 'FUNCTION' || target.panel_state !== 'active') return false
  const configured = bindingParameters.value.filter(parameter =>
    parameter.required || bindingDrafts.value[parameter.name]?.enabled
  )
  if (!configured.length) return false
  return configured.every(parameter => {
    const draft = bindingDrafts.value[parameter.name]
    if (!draft || !['SELECTED_RECORD', 'PARENT_RECORD', 'RUNTIME_CONTEXT', 'PROFILE', 'STATIC', 'USER_INPUT'].includes(draft.source_type)) return false
    if (['STATIC', 'USER_INPUT'].includes(draft.source_type)) {
      if (draft.source_type === 'USER_INPUT') return true
      try {
        return draft.static_value.trim() !== '' && JSON.parse(draft.static_value) !== null
      } catch {
        return false
      }
    }
    return Boolean(draft.source_path?.trim())
  })
})
const canSendDeveloperRequest = computed(() => {
  const status = developerRequest.value?.request_status
  return Boolean(
    report.value?.developer_questions?.length &&
    !requestSending.value &&
    !['OPEN', 'IN_PROGRESS', 'ANSWERED'].includes(status)
  )
})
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
  failed: 'Function Onboarding validation failed.',
  sendRequest: 'Send to development team',
  sending: 'Sending...',
  requestSent: 'Developer request submitted',
  requestStatus: 'Developer request status',
  developerResponse: 'Developer response',
  requestLoadFailed: 'The existing developer request could not be loaded.',
  requestSendFailed: 'The developer request could not be submitted.',
  parameterBindings: 'Automatic Parameter Binding',
  bindingHelp: 'Configure missing required parameters and any optional parameters you need. Existing bindings are never overwritten automatically.',
  targetCartable: 'Target Cartable Panel',
  selectTarget: 'Select a Cartable',
  panelMustBeActive: 'Only an active FUNCTION Panel can receive bindings.',
  allRequiredBound: 'All required parameters are bound. Optional parameters may also be configured.',
  required: 'Required',
  optional: 'Optional',
  configureOptional: 'Configure',
  sourceType: 'Source Type',
  selectSourceType: 'Select a source type',
  sourcePath: 'Source Path',
  staticJsonValue: 'Static JSON Value',
  applyBindings: 'Review and Insert Bindings',
  applyingBindings: 'Applying...',
  bindingApplyFailed: 'Parameter bindings could not be saved.',
  bindingApplySucceeded: 'Parameter bindings were inserted successfully.',
  provisionAutomatic: 'Apply automatic setup',
  provisioning: 'Applying automatic setup...',
  provisionComplete: 'Automatic setup completed.',
  provisionOutputs: 'Output Configurations',
  provisionBindings: 'Panel Bindings',
  created: 'created',
  unchanged: 'unchanged',
  unresolved: 'unresolved',
  provisionUnresolvedDetails: 'Unresolved provisioning items'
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
    failed: ['pulsar.function.onboarding.failed', 'Function Onboarding validation failed.'],
    sendRequest: ['pulsar.function.onboarding.send_request', 'Send to development team'],
    sending: ['pulsar.function.onboarding.sending', 'Sending...'],
    requestSent: ['pulsar.function.onboarding.request_sent', 'Developer request submitted'],
    requestStatus: ['pulsar.function.onboarding.request_status', 'Developer request status'],
    developerResponse: ['pulsar.function.onboarding.developer_response', 'Developer response'],
    requestLoadFailed: ['pulsar.function.onboarding.request_load_failed', 'The existing developer request could not be loaded.'],
    requestSendFailed: ['pulsar.function.onboarding.request_send_failed', 'The developer request could not be submitted.'],
    parameterBindings: ['pulsar.function.onboarding.parameter_bindings', 'Automatic Parameter Binding'],
    bindingHelp: ['pulsar.function.onboarding.binding_help', 'Configure missing required parameters and any optional parameters you need. Existing bindings are never overwritten automatically.'],
    targetCartable: ['pulsar.function.onboarding.target_cartable', 'Target Cartable Panel'],
    selectTarget: ['pulsar.function.onboarding.select_target', 'Select a Cartable'],
    panelMustBeActive: ['pulsar.function.onboarding.panel_must_be_active', 'Only an active FUNCTION Panel can receive bindings.'],
    allRequiredBound: ['pulsar.function.onboarding.all_required_bound', 'All required parameters are bound. Optional parameters may also be configured.'],
    required: ['pulsar.function.onboarding.required', 'Required'],
    optional: ['pulsar.function.onboarding.optional', 'Optional'],
    configureOptional: ['pulsar.function.onboarding.configure_optional', 'Configure'],
    sourceType: ['pulsar.function.onboarding.source_type', 'Source Type'],
    selectSourceType: ['pulsar.function.onboarding.select_source_type', 'Select a source type'],
    sourcePath: ['pulsar.function.onboarding.source_path', 'Source Path'],
    staticJsonValue: ['pulsar.function.onboarding.static_json_value', 'Static JSON Value'],
    applyBindings: ['pulsar.function.onboarding.apply_bindings', 'Review and Insert Bindings'],
    applyingBindings: ['pulsar.function.onboarding.applying_bindings', 'Applying...'],
    bindingApplyFailed: ['pulsar.function.onboarding.binding_apply_failed', 'Parameter bindings could not be saved.'],
    bindingApplySucceeded: ['pulsar.function.onboarding.binding_apply_succeeded', 'Parameter bindings were inserted successfully.'],
    provisionAutomatic: ['pulsar.function.onboarding.provision_automatic', 'Apply automatic setup'],
    provisioning: ['pulsar.function.onboarding.provisioning', 'Applying automatic setup...'],
    provisionComplete: ['pulsar.function.onboarding.provision_complete', 'Automatic setup completed.'],
    provisionOutputs: ['pulsar.function.onboarding.provision_outputs', 'Output Configurations'],
    provisionBindings: ['pulsar.function.onboarding.provision_bindings', 'Panel Bindings'],
    created: ['pulsar.function.onboarding.created', 'created'],
    unchanged: ['pulsar.function.onboarding.unchanged', 'unchanged'],
    unresolved: ['pulsar.function.onboarding.unresolved', 'unresolved'],
    provisionUnresolvedDetails: ['pulsar.function.onboarding.provision_unresolved_details', 'Unresolved provisioning items']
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

function initializeBindingDrafts() {
  const target = selectedBindingTarget.value
  const drafts = {}
  const parameters = [
    ...(target?.missing_required_parameters || []),
    ...(target?.optional_unbound_parameters || [])
  ]
  for (const parameter of parameters) {
    drafts[parameter.name] = {
      enabled: parameter.required === true,
      source_type: '',
      source_path: '',
      static_value: ''
    }
  }
  bindingDrafts.value = drafts
  bindingApplyError.value = null
  bindingApplyMessage.value = null
}

async function applyBindings() {
  if (!canApplyBindings.value || bindingApplying.value || !report.value) return

  bindingApplying.value = true
  bindingApplyError.value = null
  bindingApplyMessage.value = null

  try {
    const target = selectedBindingTarget.value
    const bindings = bindingParameters.value
      .filter(parameter => parameter.required || bindingDrafts.value[parameter.name]?.enabled)
      .map(parameter => {
      const draft = bindingDrafts.value[parameter.name]
      const binding = {
        parameter_name: parameter.name,
        source_type: draft.source_type,
        source_path: draft.source_path?.trim() || null,
        binding_options: {}
      }
      if (draft.source_type === 'STATIC') {
        binding.static_value = JSON.parse(draft.static_value)
      }
      return binding
    })

    await axios.post('/functions/onboarding/bindings/apply', {
      function_name: report.value.function.function_name,
      page_key: props.pageKey,
      cartable_key: target.cartable_key,
      selected_pb_id: props.selectedPbId ? Number(props.selectedPbId) : null,
      bindings
    })

    bindingApplyMessage.value = labels.value.bindingApplySucceeded
    await validate()
  } catch (err) {
    const detail = err?.response?.data?.detail
    bindingApplyError.value = typeof detail === 'string'
      ? detail
      : detail?.message || (detail ? JSON.stringify(detail) : null) ||
        err?.message || labels.value.bindingApplyFailed
  } finally {
    bindingApplying.value = false
  }
}

async function provisionAutomaticSetup() {
  if (!report.value || provisioning.value) return

  provisioning.value = true
  provisionError.value = null
  provisionMessage.value = null
  provisionDetails.value = []

  try {
    const response = await axios.post('/functions/onboarding/provision', {
      function_name: report.value.function.function_name,
      page_key: props.pageKey,
      selected_pb_id: props.selectedPbId ? Number(props.selectedPbId) : null
    })
    const result = response.data || {}
    const output = result.output_configurations || {}
    const bindings = result.panel_bindings || {}
    provisionDetails.value = [
      ...(output.unresolved || []).map(item => ({ ...item, category: labels.value.provisionOutputs })),
      ...(bindings.unresolved || []).map(item => ({ ...item, category: labels.value.provisionBindings }))
    ]
    provisionMessage.value = [
      labels.value.provisionComplete,
      `${labels.value.provisionOutputs}: +${(output.created || []).length} ${labels.value.created}, ${(output.unchanged || []).length} ${labels.value.unchanged}, ${(output.unresolved || []).length} ${labels.value.unresolved}`,
      `${labels.value.provisionBindings}: +${(bindings.created || []).length} ${labels.value.created}, ${(bindings.unchanged || []).length} ${labels.value.unchanged}, ${(bindings.unresolved || []).length} ${labels.value.unresolved}`
    ].join(' · ')
    await validate()
  } catch (err) {
    const detail = err?.response?.data?.detail
    provisionError.value = typeof detail === 'string'
      ? detail
      : detail?.message || (detail ? JSON.stringify(detail) : null) ||
        err?.message || 'Automatic Function Onboarding provisioning failed.'
  } finally {
    provisioning.value = false
  }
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
    const activeTargets = bindingTargets.value.filter(
      item => item.panel_type === 'FUNCTION' && item.panel_state === 'active'
    )
    selectedCartableKey.value = activeTargets.length === 1
      ? activeTargets[0].cartable_key
      : ''
    initializeBindingDrafts()
    await loadDeveloperRequest()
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

async function loadDeveloperRequest() {
  developerRequest.value = null
  developerRequestError.value = null

  try {
    const response = await axios.get('/support/requests')
    const matches = (response.data || [])
      .filter(item =>
        item.page_context?.workflow === 'PULSAR_FUNCTION_ONBOARDING' &&
        item.page_context?.function?.function_name === report.value?.function?.function_name &&
        Number(item.page_context?.function?.c_pb_id) === Number(report.value?.function?.c_pb_id)
      )
      .sort((a, b) => new Date(b.created_at) - new Date(a.created_at))

    if (!matches.length) return

    const detail = await axios.get(`/support/requests/${matches[0].request_id}`)
    developerRequest.value = detail.data

    if (detail.data?.response_text) {
      await axios.post(`/support/requests/${matches[0].request_id}/seen`)
    }
  } catch (err) {
    const detail = err?.response?.data?.detail
    developerRequestError.value = typeof detail === 'string'
      ? detail
      : detail?.message || (detail ? JSON.stringify(detail) : null) ||
        err?.message || labels.value.requestLoadFailed
  }
}

async function sendDeveloperRequest() {
  if (!report.value || !canSendDeveloperRequest.value || requestSending.value) return

  requestSending.value = true
  developerRequestError.value = null

  try {
    const fn = report.value.function || {}
    const questionLines = (report.value.developer_questions || []).map(
      (item, index) => `${index + 1}. [${item.code}] ${item.question}`
    )
    const reportText = [
      'PULSAR Function Onboarding — Developer Input Required',
      `Function: ${fn.schema_name}.${fn.function_name}`,
      `Product Backlog ID: ${fn.c_pb_id}`,
      `Source Page: ${report.value.source_page_key}`,
      '',
      'Please review and answer the following questions:',
      ...questionLines
    ].join('\n')

    const pageContext = {
      workflow: report.value.workflow,
      version: report.value.version,
      function: fn,
      source_page_key: report.value.source_page_key,
      validation_status: report.value.status,
      checks: (report.value.checks || []).map(item => ({
        code: item.code,
        status: item.status,
        message: item.message
      })),
      developer_questions: report.value.developer_questions || []
    }

    const form = new FormData()
    form.append('report_text', reportText)
    form.append('page_key', props.pageKey || '')
    form.append('page_title', `Function Onboarding: ${fn.function_name || ''}`)
    form.append('page_context', JSON.stringify(pageContext))

    const response = await axios.post('/support/requests', form)
    developerRequest.value = {
      request_id: response.data.request_id,
      request_no: response.data.request_no,
      request_status: response.data.request_status,
      report_text: reportText,
      response_text: null,
      created_at: response.data.created_at
    }
  } catch (err) {
    const detail = err?.response?.data?.detail
    developerRequestError.value = typeof detail === 'string'
      ? detail
      : detail?.message || (detail ? JSON.stringify(detail) : null) ||
        err?.message || labels.value.requestSendFailed
  } finally {
    requestSending.value = false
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
