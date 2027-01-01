
<!--
 File: Pulsar/frontend/src/components/pages/generic_page.vue
 Description: Dynamic page runtime resolver with metadata-driven Panel Function and file handling
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
 Last Modified: 2026-12-12 (Asia/Baku)
-->
<template>
  <div
    class="pulsar-shell"
    :dir="languageMeta?.is_rtl === true ? 'rtl' : 'ltr'"
    :style="themeStyle"
  >
    <TopControls
      :pageTitleKey="pageTitleKey"
      :aiAvatarContextVariables="aiAvatarContextVariables"
      :style="themeStyle"
    />

    <div
      class="mx-auto flex h-screen w-full max-w-[1800px] flex-col px-3 pb-4 pt-[84px] sm:px-5"
    >
      <div
        v-if="pageLoading"
        class="pulsar-surface flex min-h-40 items-center justify-center text-sm text-muted"
      >
        Loading...
      </div>

      <div
        v-else-if="pageError"
        class="pulsar-surface border-red-200 p-5 text-sm text-red-600 dark:border-red-900/50"
      >
        {{ pageError }}
      </div>

      <template v-else>
        <div class="mb-2.5 flex items-center justify-between gap-2">
          <dw_toolbar
            :style="themeStyle"
            :disabled="gridLoading || !!gridError"
            :translations="gridConfig?.translations || {}"
            :hasSelection="hasSelection"
            :c_page_view="props.c_page_view"
            :c_page_insert="reportGeneratorEnabled ? false : props.c_page_insert"
            :c_page_update="reportGeneratorEnabled ? false : props.c_page_update"
            :c_page_delete="reportGeneratorEnabled ? false : props.c_page_delete"
            :c_page_renderer="props.c_page_renderer && rendererTypes.length > 0"
            :renderer-types="rendererTypes"
            :renderer-menu-open="rendererMenuOpen"
            :renderer-loading="rendererLoading"
            :renderer-exporting="rendererExporting"
            @insert="handleInsert"
            @update="handleUpdate"
            @view="handleView"
            @delete="handleDelete"
            @renderer="handleRenderer"
            @renderer-select="handleRendererSelect"
            @refresh="handleRefresh"
          />
          <button
            v-if="canManageFunctionOnboarding && isFunctionOnboardingSelection"
            type="button"
            class="flex h-9 shrink-0 items-center gap-2 rounded-lg border border-border bg-panel px-3 text-xs font-semibold text-label shadow-sm transition hover:border-primary hover:text-primary"
            :title="functionOnboardingTitle"
            :aria-label="functionOnboardingTitle"
            @click="functionOnboardingOpen = true"
          >
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4">
              <path d="M4 5h6v6H4zM14 5h6v6h-6zM9 14h6v6H9z" />
              <path d="M10 8h4m-2 0v6m-3 3h-2m9 0h-2" />
            </svg>
            <span class="hidden sm:inline">{{ functionOnboardingTitle }}</span>
          </button>
        </div>

        <div
          class="flex min-h-[calc(100vh-550px)] overflow-hidden rounded-[14px] border bg-panel shadow-sm"
          :style="surfaceStyle"
          dir="ltr"
        >
          <ContextPanel
            v-if="contextPanelId"
            :class="languageMeta?.is_rtl === true ? 'order-1' : 'order-2'"
            :style="themeStyle"
            :contextId="contextPanelId"
            :cartableKey="pageTitleKey"
            :sourceComponent="derivedGridName"
            :selectedRecord="selectedRecord"
            :parentRecordContext="parentRecordContext"
            :runtimeContext="props.runtimeContext"
            :externalComponents="props.externalComponents"
            @open-function="handleOpenFunction"
          />

          <main
            class="flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden p-2.5 sm:p-3"
            :class="languageMeta?.is_rtl === true ? 'order-2' : 'order-1'"
          >
            <!-- Parent Record Context -->
            <div
              v-if="parentRecordContext.length > 0"
              class="mb-2 flex shrink-0 flex-wrap items-center gap-x-2 gap-y-1 rounded-lg border border-border bg-panel px-3 py-2 text-xs"
              :dir="languageMeta?.is_rtl === true ? 'rtl' : 'ltr'"
              role="status"
            >
              <span class="font-semibold text-primary">
                {{ parentRecordTitle }}:
              </span>

              <template
                v-for="(parent, parentIndex) in parentRecordContext"
                :key="`${parent.component_name || 'parent'}-${parentIndex}`"
              >
                <span
                  v-if="parentIndex > 0"
                  class="text-muted"
                >
                  |
                </span>

                <span
                  v-for="field in parent.fields"
                  :key="`${parentIndex}-${field}`"
                  class="whitespace-nowrap"
                >
                  <span class="font-medium text-muted">
                    {{ parent.fieldLabels?.[field] || field }}
                  </span>

                  <span class="mx-1">=</span>

                  <span class="font-semibold">
                    {{ parent.values?.[field] ?? '' }}
                  </span>
                </span>
              </template>
            </div>

            <ReportGenerator
              ref="reportGeneratorRef"
              v-if="reportGeneratorEnabled && gridConfig"
              :style="themeStyle"
              :page-key="props.pageTitleKey"
              :source-component-name="derivedGridName"
              :grid-component="gridComponent"
              :config="gridRuntimeConfig"
              :page-config="reportPageConfig"
              :base-config="gridBase"
              :auto-retrieve="autoRetrieve"
              :auto-retrieve-ready="autoRetrievePreferenceReady"
              @update:auto-retrieve="handleAutoRetrieveChange"
              :items="records"
              :runtime-context="props.runtimeContext"
              :selected-record="navigationRecord"
              @row-selected="handleRowSelected"
            />

            <component
              v-else-if="gridConfig"
              ref="gridRuntimeRef"
              :is="gridComponent"
              :style="themeStyle"
              :config="gridRuntimeConfig"
              :base-config="gridBase"
              :items="records"
              :page-key="props.pageTitleKey"
              :auto-retrieve="autoRetrieve"
              :has-retrieved="gridHasRetrieved"
              :can-inline-edit="props.c_page_update && !reportGeneratorEnabled"
              :can-bulk-delete="canBulkDelete && props.c_page_delete && !reportGeneratorEnabled"
              :scope-params="gridScopeParams"
              @row-selected="handleRowSelected"
              @open-activity-designer="openColonyActivityDesigner"
              @open-condition-table="openColonyConditionTable"
              @bulk-deleted="handleBulkDeleted"
              @auto-retrieve-ready="handleAutoRetrieveReady"
              @update:auto-retrieve="handleAutoRetrieveChange"
              @filters-change="handleGridFiltersChange"
              @search="handleGridSearch"
            />
          </main>
        </div>
        <div
          v-if="rendererError"
          class="mt-2 rounded-lg border border-red-300 bg-red-50 px-3 py-2 text-xs text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300"
          role="alert"
        >
          {{ rendererError }}
        </div>
      </template>
    </div>

    <ColonyActivityDesigner
      v-if="colonyActivityDesignerOpen"
      :record="colonyActivityDesignerRecord"
      :page-key="props.pageTitleKey"
      @saved="handleActivityDesignerSaved"
      @close="closeColonyActivityDesigner"
    />

    <ColonyConditionTable
      v-if="colonyConditionTableOpen"
      :record="colonyConditionTableRecord"
      :page-key="props.pageTitleKey"
      @saved="handleConditionTableSaved"
      @close="closeColonyConditionTable"
    />

    <FunctionOnboardingDialog
      :open="functionOnboardingOpen"
      :function-name="selectedRecord?.function_name || null"
      :page-key="props.pageTitleKey"
      :selected-pb-id="selectedRecord?.c_pb_id || null"
      @close="functionOnboardingOpen = false"
    />

    <Teleport to="body">
      <div
        v-if="showForm"
        class="fixed inset-0 z-[100] flex items-center justify-center bg-slate-950/45 p-3 backdrop-blur-[2px]"
      >
        <div
          class="max-h-[92vh] w-full max-w-6xl overflow-y-auto rounded-2xl border border-border bg-panel p-2 shadow-2xl sm:p-3"
          :style="surfaceStyle"
        >
          <div
            v-if="formError"
            class="mb-2 rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-600 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-400"
            :dir="languageMeta?.is_rtl === true ? 'rtl' : 'ltr'"
          >
            {{ formError }}
          </div>

          <component
            v-if="showForm && (formMode === 'insert' || selectedRecord)"
            :is="formComponent"
            :style="themeStyle"
            :config="activeFormConfig"
            :modelValue="selectedRecord"
            :mode="formMode"
            :componentName="derivedFormName"
            @save="onFormSave"
            @delete="onFormDelete"
            @download-file="onFormDownload"
            @cancel="closeForm"
          />
        </div>
      </div>
    </Teleport>
  </div>

  <Teleport to="body">
    <div
      v-if="showPanelFunctionDialog"
      class="fixed inset-0 z-[110] flex items-center justify-center bg-slate-950/50 p-3 backdrop-blur-[2px]"
      :dir="languageMeta?.is_rtl === true ? 'rtl' : 'ltr'"
      role="presentation"
    >
      <section
        class="flex max-h-[90vh] w-full max-w-6xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
        :style="surfaceStyle"
        role="dialog"
        aria-modal="true"
        aria-label="Panel Function Result"
      >
        <header
          class="flex shrink-0 items-center justify-between gap-3 border-b border-border px-4 py-3"
        >
          <h2 class="text-sm font-semibold">
            {{ panelFunctionResult?.display?.title || 'Panel Function Result' }}
          </h2>

          <button
            type="button"
            class="rounded-md border border-border px-3 py-1.5 text-xs hover:bg-slate-100 disabled:cursor-not-allowed disabled:opacity-50 dark:hover:bg-slate-800"
            :disabled="panelFunctionLoading"
            @click="resetPanelFunction"
          >
            Close
          </button>
        </header>

        <div class="min-h-0 flex-1 overflow-auto p-4">
          <form
            v-if="panelFunctionInputs.length > 0"
            class="space-y-4"
            @submit.prevent="submitPanelFunctionInputs"
          >
            <div
              v-if="panelFunctionError"
              class="rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-xs text-red-600 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-400"
              role="alert"
            >
              {{ panelFunctionError }}
            </div>
            <div
              v-for="parameter in panelFunctionInputs"
              :key="parameter.name"
              class="space-y-1.5"
            >
              <label
                :for="'panel-function-' + parameter.name"
                class="block text-xs font-semibold text-label"
              >
                {{ panelFunctionInputLabels[parameter.name] || parameter.name }}
                <span v-if="parameter.required" class="text-red-500">*</span>
              </label>
              <input
                :id="'panel-function-' + parameter.name"
                v-model="panelFunctionInputValues[parameter.name]"
                :type="panelFunctionInputType(parameter)"
                :required="parameter.required"
                class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label outline-none focus:border-primary"
              />
            </div>
            <div class="flex justify-end">
              <button
                type="submit"
                class="rounded-lg bg-primary px-4 py-2 text-sm font-semibold text-white disabled:opacity-50"
                :disabled="panelFunctionLoading"
              >
                Run Function
              </button>
            </div>
          </form>
          <div
            v-else-if="panelFunctionLoading"
            class="rounded-lg border border-border bg-panel px-3 py-4 text-sm text-muted"
            role="status"
            aria-live="polite"
          >
            Executing Panel Function...
          </div>

          <div
            v-else-if="panelFunctionError && panelFunctionResult === null"
            class="rounded-lg border border-red-200 bg-red-50 px-3 py-3 text-sm text-red-600 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-400"
            role="alert"
          >
            {{ panelFunctionError }}
          </div>

          <div
            v-if="panelFunctionResult !== null"
            class="space-y-3"
          >
            <div
              v-if="panelFunctionError"
              class="rounded-lg border border-red-200 bg-red-50 px-3 py-3 text-sm text-red-600 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-400"
              role="alert"
            >
              {{ panelFunctionError }}
            </div>
            <div
              v-if="colonySelectionSuccess"
              class="rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-xs text-emerald-800 dark:border-emerald-900/50 dark:bg-emerald-950/20 dark:text-emerald-300"
              role="status"
              aria-live="polite"
            >
              {{ colonySelectionSuccess }}
            </div>
            <FunctionResultViewer
              :result="panelFunctionResult?.result ?? null"
              :display="panelFunctionResult?.display ?? null"
              :loading="false"
              :error="null"
              :title="panelFunctionResult?.display?.title || 'Panel Function Result'"
              :selection-loading="colonySelectionLoading"
              @select-options="handleColonyOptionSelection"
            />
          </div>
        </div>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
import {
  ref,
  watch,
  onMounted,
  computed
} from 'vue'

import {
  useRoute
} from 'vue-router'

import axios from '@/utils/axiosInstance'

import {
  language,
  languageMeta
} from '@/stores/uiStore'

import TopControls from '@/components/top_controls.vue'
import dw_toolbar from '@/components/dw_toolbar.vue'
import ContextPanel from '@/components/panels/context_panel.vue'
import FunctionResultViewer from '@/components/common/function_result_viewer.vue'
import ReportGenerator from '@/components/reporting/ReportGenerator.vue'
import FunctionOnboardingDialog from '@/components/functions/FunctionOnboardingDialog.vue'
import ColonyActivityDesigner from '@/components/colony/ColonyActivityDesigner.vue'
import ColonyConditionTable from '@/components/colony/ColonyConditionTable.vue'

import {
  useTranslation
} from '@/composables/useTranslation'

import {
  useComponentBase
} from '@/composables/useComponentBase.js'

import {
  useComponentConfig
} from '@/composables/useComponentConfig.js'

import {
  useComponentData
} from '@/composables/useComponentData.js'

import {
  useComponentWhere
} from '@/composables/useComponentWhere.js'

import {
  useComponentKey
} from '@/composables/useComponentKey.js'

import {
  usePageNavigation
} from '@/composables/usePageNavigation.js'

import {
  usePageLevelTheme
} from '@/composables/usePageLevelTheme.js'

import {
  usePanelFunction
} from '@/composables/usePanelFunction.js'

const showPanelFunctionDialog = ref(false)
const colonyActivityDesignerOpen = ref(false)
const colonyActivityDesignerRecord = ref(null)
const colonyConditionTableOpen = ref(false)
const colonyConditionTableRecord = ref(null)

function openColonyConditionTable(record) {
  if (
    String(record?.c_sb_element_type || '').toUpperCase() !== 'DIAGRAM' ||
    !Number.isInteger(Number(record?.c_pb_id)) ||
    Number(record.c_pb_id) < 1
  ) return

  colonyConditionTableRecord.value = { ...record }
  colonyConditionTableOpen.value = true
}

function closeColonyConditionTable() {
  colonyConditionTableOpen.value = false
  colonyConditionTableRecord.value = null
}

async function handleConditionTableSaved() {
  await handleRefresh()
}


function openColonyActivityDesigner(record) {
  if (
    String(record?.c_sb_element_type || '').toUpperCase() !== 'DIAGRAM' ||
    !Number.isInteger(Number(record?.c_pb_id)) ||
    Number(record.c_pb_id) < 1 ||
    !Number.isInteger(Number(record?.c_sb_id)) ||
    Number(record.c_sb_id) < 1
  ) return

  colonyActivityDesignerRecord.value = { ...record }
  colonyActivityDesignerOpen.value = true
}

function closeColonyActivityDesigner() {
  colonyActivityDesignerOpen.value = false
  colonyActivityDesignerRecord.value = null
}

async function handleActivityDesignerSaved() {
  await handleRefresh()
}

const props = defineProps({
  c_page_view: { type: Boolean, default: true },
  c_page_insert: { type: Boolean, default: true },
  c_page_update: { type: Boolean, default: true },
  c_page_delete: { type: Boolean, default: true },
  c_page_renderer: { type: Boolean, default: true },
  gridComponent: { type: Object, required: true },
  formComponent: { type: Object, required: true },
  pageTitleKey: { type: String, default: null },
  pageLevel: { type: String, default: null },
  gridName: { type: String, default: null },
  gridFieldMode: { type: String, default: 'list' },
  formName: { type: String, default: null },
  formFieldMode: { type: String, default: 'view' },
  where_clause: { type: [Object, String], default: () => ({}) },
  runtimeContext: { type: Object, default: () => ({}) },
  externalComponents: { type: Array, default: () => [] },
  visualLevel: { type: Number, default: null }
})

const route = useRoute()

const {
  currentLevel
} = usePageNavigation()

const visualLevel = computed(() => currentLevel.value)

const {
  themeStyle,
  surfaceStyle
} = usePageLevelTheme(visualLevel)

const {
  translate
} = useTranslation()

const pageLoading = ref(false)
const pageError = ref(null)
const reportGeneratorEnabled = ref(false)
const reportPageConfig = ref({ is_enabled: false, allow_sharing: true, allow_public: false })
const formError = ref(null)

const panelFunctionInputs = ref([])
const panelFunctionInputValues = ref({})
const panelFunctionInputLabels = ref({})

function panelFunctionInputType(parameter) {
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

const {
  loading: panelFunctionLoading,
  error: panelFunctionError,
  result: panelFunctionResult,
  executeFunction,
  reset: resetPanelFunctionState
} = usePanelFunction()

const lastPanelFunctionPayload = ref(null)
const colonySelectionLoading = ref(false)
const colonySelectionSuccess = ref('')

async function runPanelFunction(payload) {
  lastPanelFunctionPayload.value = payload
  return await executeFunction(payload)
}

async function handleColonyOptionSelection(actionCodes) {
  if (colonySelectionLoading.value || !Array.isArray(actionCodes) || actionCodes.length === 0) return

  const source = lastPanelFunctionPayload.value
  const parameters = source?.parameters || {}
  const record = source?.selectedRecord || {}

  // Parent Record values are the canonical navigation context for nested
  // backlog pages. Merge them without assuming a specific parent component.
  const parentRecordValues = parentRecordContext.value.reduce(
    (values, parent) => Object.assign(values, parent.values || {}),
    {}
  )
  const runtimeParentRecords = Array.isArray(props.runtimeContext?.parent_record_context)
    ? props.runtimeContext.parent_record_context.reduce(
        (values, parent) => Object.assign(values, parent?.values || {}),
        {}
      )
    : {}

  const projectId = Number(
    parameters.p_c_project_id ??
    record.c_project_id ??
    record.project_id ??
    parentRecordValues.c_project_id ??
    parentRecordValues.project_id ??
    runtimeParentRecords.c_project_id ??
    runtimeParentRecords.project_id ??
    props.runtimeContext?.c_project_id
  )
  const rawPbId =
    parameters.p_c_pb_id ??
    record.c_pb_id ??
    parentRecordValues.c_pb_id ??
    runtimeParentRecords.c_pb_id ??
    null
  const pbId = rawPbId === null || rawPbId === undefined || rawPbId === ''
    ? null
    : Number(rawPbId)
  const pageKey = typeof source?.cartableKey === 'string' && source.cartableKey.startsWith('page_t_cln_')
    ? source.cartableKey
    : props.pageTitleKey

  if (!Number.isInteger(projectId) || projectId < 1) {
    panelFunctionError.value = 'The current Function Panel context does not contain a valid Colony project identifier.'
    return
  }
  if (pbId !== null && (!Number.isInteger(pbId) || pbId < 1)) {
    panelFunctionError.value = 'The current Function Panel context contains an invalid Product Backlog identifier.'
    return
  }
  if (typeof pageKey !== 'string' || !pageKey.startsWith('page_t_cln_')) {
    panelFunctionError.value = 'Colony option selection requires a valid Colony page context.'
    return
  }

  colonySelectionLoading.value = true
  panelFunctionError.value = null
  colonySelectionSuccess.value = ''
  let creationResponse
  try {
    const response = await axios.post(
      `/colony/projects/${projectId}/development-options/select`,
      {
        action_codes: actionCodes,
        pb_id: pbId,
        context_type: pbId === null ? 'PROJECT' : 'PB',
        page_key: pageKey
      }
    )
    creationResponse = response.data || {}
  } catch (err) {
    panelFunctionError.value =
      err?.response?.data?.detail ||
      err?.message ||
      'The selected Colony development options could not be applied.'
    colonySelectionLoading.value = false
    return
  }

  const creationResults = Array.isArray(creationResponse?.results)
    ? creationResponse.results
    : []
  const backlogResults = creationResults
    .filter(item =>
      ['CREATED', 'ALREADY_EXISTS'].includes(String(item?.status || '').toUpperCase()) &&
      ['PB', 'SB'].includes(String(
        item?.refresh_target?.backlog_type || item?.result?.backlog || ''
      ).toUpperCase())
    )
    .map(item => {
      const result = item.result || {}
      const target = item.refresh_target || {}
      const backlog = String(target.backlog_type || result.backlog).toUpperCase()
      const recordId = target.record_id ?? result.record_id
      const recordCode = target.record_code || result.record_code || result.c_pb_code || result.c_sb_code
      const parentPbId = target.parent_pb_id ?? result.parent_pb_id
      const status = String(item.status).toUpperCase()
      const recordLabel = recordCode || `${backlog} #${recordId ?? '?'}`
      const parentLabel = backlog === 'SB' && parentPbId
        ? ` (parent PB #${parentPbId})`
        : ''
      return {
        backlog,
        status,
        label: `${backlog} grid: ${recordLabel} (ID ${recordId ?? 'N/A'})${parentLabel}`
      }
    })

  const newlyCreated = backlogResults.filter(item => item.status === 'CREATED')
  const targetBacklogs = [...new Set(backlogResults.map(item => item.backlog))]
  const currentPageKey = String(props.pageTitleKey || '').toLowerCase()
  const currentPageBacklog = currentPageKey.includes('sprint_backlog')
    ? 'SB'
    : currentPageKey.includes('product_backlog')
      ? 'PB'
      : null
  let currentGridRefreshed = false
  let currentGridRefreshFailed = false

  if (
    newlyCreated.some(item => item.backlog === currentPageBacklog) &&
    currentPageBacklog
  ) {
    try {
      await refreshGridAfterMutation()
      currentGridRefreshed = autoRetrieve.value
    } catch (refreshError) {
      currentGridRefreshFailed = true
      console.warn('generic_page: Colony destination Grid refresh failed', refreshError)
    }
  }

  if (backlogResults.length > 0) {
    const records = backlogResults.map(item =>
      `${item.label}${item.status === 'ALREADY_EXISTS' ? ' [already existed]' : ''}`
    )
    if (newlyCreated.length > 0) {
      const message = await translate('pulsar.colony.guidance.creation_success', language.value)
      const fallback = 'Created {count} PB/SB record(s): {records}.'
      colonySelectionSuccess.value = (message && !message.startsWith('pulsar.colony.guidance.creation_success') ? message : fallback)
        .replace('{count}', String(newlyCreated.length))
        .replace('{records}', records.join('; '))
    } else {
      colonySelectionSuccess.value = 'No new records were created. Existing records: ' + records.join('; ')
    }

    if (targetBacklogs.length > 0) {
      const destinations = targetBacklogs.join(' and ')
      const refreshNote = currentGridRefreshed
        ? ` Current ${currentPageBacklog} grid refreshed.`
        : currentGridRefreshFailed
          ? ` Automatic refresh of the current ${currentPageBacklog} grid failed; please refresh it manually.`
          : currentPageBacklog && targetBacklogs.includes(currentPageBacklog)
            ? ` Current ${currentPageBacklog} grid requires manual refresh because Auto Retrieve is disabled.`
            : ` Open the ${destinations} backlog grid(s) to continue.`
      colonySelectionSuccess.value += refreshNote
    }
  } else {
    const message = await translate('pulsar.colony.guidance.creation_no_new_records', language.value)
    colonySelectionSuccess.value = message && !message.startsWith('pulsar.colony.guidance.creation_no_new_records')
      ? message
      : 'The selected operations completed without creating a new PB/SB backlog record.'
  }

  if (source) {
    try {
      await runPanelFunction(source)
    } catch (err) {
      panelFunctionError.value =
        'The selection was accepted, but the guidance result could not be refreshed. Reopen the Function Panel to review the latest project state.'
    }
  }
  colonySelectionLoading.value = false
}

async function handleOpenFunction(payload) {
  if (panelFunctionLoading.value) return

  colonySelectionSuccess.value = ''
  resetPanelFunctionState()
  panelFunctionInputs.value = []
  panelFunctionInputValues.value = {}
  panelFunctionInputLabels.value = {}

  showPanelFunctionDialog.value = true

  try {
    await axios.post('/functions/prepare', {
      cartable_key: payload.cartableKey,
      function_name: payload.functionName
    })
    const response = await axios.get('/functions/metadata', {
      params: {
        cartable_key: payload.cartableKey,
        function_name: payload.functionName
      }
    })
    panelFunctionInputs.value = response.data?.parameters || []

    for (const parameter of panelFunctionInputs.value) {
      panelFunctionInputValues.value[parameter.name] =
        parameter.default_value ?? (panelFunctionInputType(parameter) === 'checkbox' ? false : '')
      if (parameter.label_code) {
        panelFunctionInputLabels.value[parameter.name] = await translate(
          parameter.label_code,
          language.value
        )
      }
    }

    if (panelFunctionInputs.value.length === 0) {
      await runPanelFunction(payload)
    } else {
      pendingPanelFunctionPayload.value = payload
    }
  } catch (err) {
    console.error(
      'generic_page: Panel Function preparation or execution failed',
      err
    )
    panelFunctionError.value =
      err?.response?.data?.detail || err?.message || 'Panel Function failed'
  }
}

const pendingPanelFunctionPayload = ref(null)

async function submitPanelFunctionInputs() {
  if (!pendingPanelFunctionPayload.value || panelFunctionLoading.value) return
  const parameters = {}
  for (const parameter of panelFunctionInputs.value) {
    let value = panelFunctionInputValues.value[parameter.name]
    if (parameter.required && (value === '' || value === null || value === undefined)) {
      panelFunctionError.value = `Parameter '${parameter.name}' is required.`
      return
    }
    if (value !== '' && value !== null && value !== undefined) {
      const type = String(parameter.type || '').toLowerCase()
      if (/^(smallint|integer|bigint|numeric|decimal|real|double precision)/.test(type)) {
        value = Number(value)
        if (!Number.isFinite(value)) {
          panelFunctionError.value = `Parameter '${parameter.name}' must be numeric.`
          return
        }
      }
      parameters[parameter.name] = value
    }
  }
  panelFunctionError.value = null
  const payload = {
    ...pendingPanelFunctionPayload.value,
    parameters
  }
  panelFunctionInputs.value = []
  pendingPanelFunctionPayload.value = null
  try {
    await runPanelFunction(payload)
  } catch (err) {
    console.error('generic_page: Panel Function execution failed', err)
  }
}

function resetPanelFunction() {
  if (panelFunctionLoading.value) return

  colonySelectionSuccess.value = ''
  showPanelFunctionDialog.value = false
  panelFunctionInputs.value = []
  panelFunctionInputValues.value = {}
  pendingPanelFunctionPayload.value = null
  lastPanelFunctionPayload.value = null
  resetPanelFunctionState()
}

const navigationRecord = ref(null)
const canManageFunctionOnboarding = ref(false)
const canBulkDelete = ref(false)
const gridScopeParams = ref({})
const functionOnboardingOpen = ref(false)
const functionOnboardingTitle = ref('Function Onboarding')

async function loadFunctionOnboardingTitle() {
  const key = 'pulsar.function.onboarding.open'
  const translated = await translate(key, language.value)
  functionOnboardingTitle.value =
    translated && translated !== key ? translated : 'Function Onboarding'
}

async function loadPageFeaturePermissions() {
  canManageFunctionOnboarding.value = false
  canBulkDelete.value = false

  try {
    const response = await axios.get('/permissions/me')
    const grants = response.data || []
    canManageFunctionOnboarding.value = grants.some(grant =>
      grant.permission_code === 'FUNCTION.ONBOARDING.MANAGE' &&
      grant.is_effective === true
    )
    canBulkDelete.value = grants.some(grant =>
      grant.permission_code === 'GRID.BULK_DELETE' &&
      grant.page_key === props.pageTitleKey &&
      grant.scope_type === 'PAGE' &&
      grant.is_effective === true
    )
  } catch (err) {
    canManageFunctionOnboarding.value = false
    canBulkDelete.value = false
    console.warn('generic_page: page feature permissions could not be resolved', err)
  }
}

watch(() => props.pageTitleKey, async () => {
  functionOnboardingOpen.value = false
  await loadPageFeaturePermissions()
  await loadFunctionOnboardingTitle()
  await loadRendererTypes()
})
const parentRecordContext = ref([])

const parentSourceComponent = computed(() => {
  return props.runtimeContext?.source_component || null
})

const parentRecordTitle = ref('Parent Record')

async function translateParentRecordContext() {
  parentRecordTitle.value = await translate(
    'parent_record',
    language.value,
    'Default'
  )

  if (!parentRecordTitle.value || parentRecordTitle.value === 'parent_record') {
    parentRecordTitle.value = await translate(
      'parent_record',
      language.value,
      'DefaultGrid'
    )
  }

  for (const parent of parentRecordContext.value) {
    const labels = {}

    for (const field of parent.fields || []) {
      const translated = await translate(
        field,
        language.value,
        parent.field_labels_context || 'DefaultGrid'
      )

      labels[field] = translated && translated !== field
        ? translated
        : field
    }

    parent.fieldLabels = labels
  }
}

function restoreParentRecordContext() {
  const raw = props.runtimeContext?.parent_record_context

  if (!Array.isArray(raw)) {
    parentRecordContext.value = []
    return
  }

  parentRecordContext.value = raw
    .filter(item =>
      item &&
      Array.isArray(item.fields) &&
      item.fields.length > 0 &&
      item.values &&
      typeof item.values === 'object'
    )
    .map(item => ({
      component_name: item.component_name || null,
      fields: [...item.fields],
      values: { ...item.values },
      field_labels_context: item.field_labels_context || 'DefaultGrid',
      fieldLabels: {}
    }))
}

async function appendCurrentParentRecord() {
  if (!navigationRecord.value || !parentSourceComponent.value) return

  try {
    const result = await resolveKey({
      component_name: parentSourceComponent.value,
      field_mode: 'list',
      record: navigationRecord.value
    })

    if (!result?.fields?.length || !result?.values) return

    parentRecordContext.value = [
      ...parentRecordContext.value,
      {
        component_name: parentSourceComponent.value,
        fields: [...result.fields],
        values: { ...result.values },
        field_labels_context: 'DefaultGrid',
        fieldLabels: {}
      }
    ]

    await translateParentRecordContext()
  } catch (err) {
    console.error('generic_page: parent record key resolution failed', err)
  }
}

const selectedRecord = ref(null)
const gridSelectedRecord = ref(null)
const gridSelectedId = ref(null)
const formSourceRecord = ref({})
const formInheritedRecord = ref({})
const formGridSourceRecord = ref({})

const isFunctionOnboardingSelection = computed(() => {
  const record = selectedRecord.value
  return Boolean(
    record &&
    typeof record.function_name === 'string' &&
    record.function_name.trim() &&
    record.c_pb_id !== null &&
    record.c_pb_id !== undefined &&
    Number.isInteger(Number(record.c_pb_id)) &&
    Number(record.c_pb_id) > 0
  )
})

const selectedId = ref(null)
const autoRetrieve = ref(false)
const autoRetrievePreferenceReady = ref(false)
const pageInitializationReady = ref(false)
const initialGridRetrieveStarted = ref(false)
const gridHasRetrieved = ref(false)
const gridSearchFilters = ref({})
const reportGeneratorRef = ref(null)
const gridRuntimeRef = ref(null)
const rendererTypes = ref([])
const rendererMenuOpen = ref(false)
const rendererLoading = ref(false)
const rendererExporting = ref(false)
const rendererError = ref(null)
const showForm = ref(false)
const formMode = ref('view')

const hasSelection = computed(() => {
  return selectedId.value !== null &&
    selectedId.value !== undefined &&
    selectedId.value !== ''
})

const contextPanelId = computed(() => {
  return props.runtimeContext?.context_id ||
    props.runtimeContext?.id ||
    null
})

function deriveComponentName(sfcObj) {
  return sfcObj?.__name ||
    sfcObj?.name ||
    sfcObj?.displayName ||
    null
}

const derivedGridName = props.gridName || deriveComponentName(props.gridComponent)
const derivedFormName = props.formName || deriveComponentName(props.formComponent)

const aiAvatarContextVariables = computed(() => {
  return {
    schema_version: 1,

    page: {
      page_key: props.pageTitleKey || null,
      page_title_key: props.pageTitleKey || null,
      grid_component: derivedGridName || null,
      form_component: derivedFormName || null,
      context_id: contextPanelId.value || null
    },

    navigation: {
      parent_component: parentSourceComponent.value || null,
      parent_record_context: parentRecordContext.value.map(parent => ({
        component_name: parent.component_name || null,
        fields: Array.isArray(parent.fields)
          ? parent.fields.filter(
              field => typeof field === 'string'
            )
          : [],
        field_labels: {
          ...(parent.fieldLabels || {})
        }
      }))
    },

    selected_record: selectedRecord.value &&
      typeof selectedRecord.value === 'object' &&
      !Array.isArray(selectedRecord.value)
      ? { ...selectedRecord.value }
      : null,

    ui_state: {
      page_loading: pageLoading.value,
      page_error: Boolean(pageError.value),
      grid_loading: gridLoading.value,
      grid_error: Boolean(gridError.value),
      form_visible: showForm.value,
      form_mode: formMode.value,
      has_selection: hasSelection.value
    },

    grid: {
      component: derivedGridName || null,
      field_mode: props.gridFieldMode || null,
      configuration_available: Boolean(gridConfig.value),
      record_count: Array.isArray(records.value)
        ? records.value.length
        : 0
    }
  }
})

const gridApi = useComponentData(derivedGridName || '', 'dw', props.gridFieldMode)
const formApi = useComponentData(derivedFormName || '', 'dw', props.formFieldMode)

const {
  resolveWhere
} = useComponentWhere()

const {
  getKeyFields,
  resolveKey
} = useComponentKey()

const {
  records,
  loading: gridLoading,
  error: gridError,
  loadData: loadGridData
} = gridApi

const {
  loadData: loadFormData
} = formApi

const {
  baseConfig: gridBase,
  fetchBase: fetchGridBase
} = useComponentBase(derivedGridName || '', props.gridFieldMode)

const {
  config: gridConfig,
  fetchConfig: fetchGridConfig
} = useComponentConfig(derivedGridName || '', props.gridFieldMode, props.pageTitleKey)

const formBaseApis = {
  insert: useComponentBase(derivedFormName || '', 'insert'),
  view: useComponentBase(derivedFormName || '', 'view'),
  update: useComponentBase(derivedFormName || '', 'update'),
  delete: useComponentBase(derivedFormName || '', 'delete')
}

const formConfigApis = {
  insert: useComponentConfig(derivedFormName || '', 'insert', props.pageTitleKey),
  view: useComponentConfig(derivedFormName || '', 'view', props.pageTitleKey),
  update: useComponentConfig(derivedFormName || '', 'update', props.pageTitleKey),
  delete: useComponentConfig(derivedFormName || '', 'delete', props.pageTitleKey)
}

const gridRuntimeConfig = computed(() => gridConfig.value || {})

const formPrimaryKeyFields = ref([])

const activeFormConfig = computed(() => {
  const config = formConfigApis[formMode.value]?.config?.value ||
    formConfigApis.view?.config?.value ||
    {}

  return {
    ...config,
    primary_key_fields: [...formPrimaryKeyFields.value]
  }
})

async function loadFormModeConfig(mode) {
  const baseApi = formBaseApis[mode] || formBaseApis.view
  const configApi = formConfigApis[mode] || formConfigApis.view

  if (baseApi?.fetchBase) await baseApi.fetchBase()
  if (configApi?.fetchConfig) await configApi.fetchConfig()

  const keyMetadata = await getKeyFields(derivedFormName)
  formPrimaryKeyFields.value = Array.isArray(keyMetadata?.fields)
    ? keyMetadata.fields
    : []
}

function cleanObject(obj) {
  if (!obj || typeof obj !== 'object' || Array.isArray(obj)) return {}

  return Object.fromEntries(
    Object.entries(obj).filter(([, value]) =>
      value !== null &&
      value !== undefined &&
      value !== ''
    )
  )
}

function buildQueryParams(filters = {}) {
  return Object.fromEntries(
    Object.entries(cleanObject(filters)).map(([field, value]) => [
      `where_clause[${field}]`,
      value
    ])
  )
}

async function resolveWhereFilters(
  componentName,
  fieldMode,
  selectedRecordContext = null
) {
  const result = await resolveWhere({
    component_name: componentName,
    field_mode: fieldMode,
    selected_record: selectedRecordContext || navigationRecord.value || {},
    runtime_context: props.runtimeContext || {}
  })

  return result?.filters || {}
}

async function buildFormQueryParams() {
  // INSERT does not target an existing row, so UPDATE/VIEW scope filters
  // are not required for its data request.
  if (formMode.value === 'insert') {
    return {}
  }

  const filters = await resolveWhereFilters(
    derivedFormName,
    formMode.value,
    formSourceRecord.value
  )

  return buildQueryParams(filters)
}

async function loadReportPageConfiguration() {
  const response = await axios.get(
    '/reports/pages/' + encodeURIComponent(props.pageTitleKey) + '/configuration'
  )
  reportPageConfig.value = response.data || { is_enabled: false, allow_sharing: true, allow_public: false }
  reportGeneratorEnabled.value = reportPageConfig.value.is_enabled === true
}

async function loadReportAutoRetrievePreference() {
  const response = await axios.get('/config/grid_preferences', {
    params: {
      component_name: derivedGridName,
      field_mode: props.gridFieldMode || 'list',
      page_key: props.pageTitleKey
    }
  })
  autoRetrieve.value = response.data?.auto_retrieve !== false
  autoRetrievePreferenceReady.value = true
}

let gridRequestSequence = 0

async function loadRecords(options = {}) {
  if (reportGeneratorEnabled.value) {
    return []
  }

  const requestSequence = ++gridRequestSequence
  const searchFilters = options.filters ?? gridSearchFilters.value ?? {}
  const resolvedFilters = await resolveWhereFilters(
    derivedGridName,
    props.gridFieldMode,
    navigationRecord.value
  )

  const finalQuery = {
    ...buildQueryParams(resolvedFilters),
    ...(Object.keys(searchFilters).length
      ? { grid_search: JSON.stringify(searchFilters) }
      : {})
  }
  gridScopeParams.value = { ...finalQuery }

  try {
    const result = await loadGridData({
      mode: 'list',
      params: finalQuery,
      autoAssign: false
    })

    if (requestSequence !== gridRequestSequence) {
      return []
    }

    records.value = Array.isArray(result) ? result : []
    gridHasRetrieved.value = true
    return result
  } catch (err) {
    console.error('generic_page: loadRecords error', err)
    throw err
  }
}

function clearGridRecords() {
  gridRequestSequence += 1
  records.value = []
  gridHasRetrieved.value = false
  selectedRecord.value = null
  gridSelectedRecord.value = null
  gridSelectedId.value = null
  selectedId.value = null
}

function handleGridFiltersChange(filters) {
  const nextFilters = filters && typeof filters === 'object'
    ? filters
    : {}

  if (JSON.stringify(nextFilters) !== JSON.stringify(gridSearchFilters.value)) {
    selectedRecord.value = null
    gridSelectedRecord.value = null
    gridSelectedId.value = null
    selectedId.value = null
    gridHasRetrieved.value = false
  }

  gridSearchFilters.value = nextFilters
}

function handleAutoRetrieveReady(enabled) {
  autoRetrieve.value = enabled === true
  autoRetrievePreferenceReady.value = true
  maybeRunInitialGridRetrieve()
}

function maybeRunInitialGridRetrieve() {
  if (
    !pageInitializationReady.value ||
    !autoRetrievePreferenceReady.value ||
    !autoRetrieve.value ||
    reportGeneratorEnabled.value ||
    initialGridRetrieveStarted.value
  ) {
    return
  }

  initialGridRetrieveStarted.value = true
  loadRecords().catch(err => {
    console.error('generic_page: initial Grid retrieval failed', err)
  })
}

async function handleAutoRetrieveChange(enabled) {
  const previousValue = autoRetrieve.value
  autoRetrieve.value = enabled === true

  try {
    await axios.patch('/config/grid_preferences/auto_retrieve', {
      component_name: derivedGridName,
      field_mode: props.gridFieldMode || 'list',
      enabled: autoRetrieve.value
    })

    if (reportGeneratorEnabled.value) {
      if (autoRetrieve.value) await reportGeneratorRef.value?.runReport()
    } else if (autoRetrieve.value) {
      initialGridRetrieveStarted.value = true
      await loadRecords()
    } else {
      clearGridRecords()
    }
  } catch (err) {
    autoRetrieve.value = previousValue
    console.error('generic_page: failed to save Auto Retrieve preference', err)
  }
}

async function handleGridSearch(filters) {
  if (!autoRetrieve.value) {
    return
  }

  await loadRecords({ filters })
}

async function refreshGridAfterMutation() {
  if (autoRetrieve.value) {
    await loadRecords()
  } else {
    clearGridRecords()
  }
}


async function handleBulkDeleted(result = {}) {
  selectedRecord.value = null
  gridSelectedRecord.value = null
  gridSelectedId.value = null
  selectedId.value = null
  await refreshGridAfterMutation()
}

async function resolveRecordIdentity(
  record,
  componentName = derivedGridName,
  fieldMode = 'list'
) {
  if (!record) {
    selectedId.value = null
    return null
  }

  const result = await resolveKey({
    component_name: componentName,
    field_mode: fieldMode,
    record
  })

  selectedId.value = result?.identity || null
  return result
}

async function handleRowSelected(row) {
  selectedRecord.value = row || null
  gridSelectedRecord.value = row || null
  formError.value = null

  if (!row) {
    selectedId.value = null
    gridSelectedId.value = null
    return
  }

  try {
    await resolveRecordIdentity(row, derivedGridName, props.gridFieldMode)
    gridSelectedId.value = selectedId.value
  } catch (err) {
    selectedId.value = null
    gridSelectedId.value = null
    console.error('generic_page: selected record identity resolution failed', err)
  }
}

async function buildFormRecordIdentity(record) {
  if (!record) return null

  const result = await resolveKey({
    component_name: derivedFormName,
    field_mode: formMode.value,
    record
  })

  return result?.identity || null
}

function restoreSelectedRecord() {
  const raw = route.query?.selected_record

  if (!raw) {
    navigationRecord.value = null
    parentRecordContext.value = []
    return
  }

  try {
    const parsed = JSON.parse(String(raw))

    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      navigationRecord.value = { ...parsed }
      return
    }

    navigationRecord.value = null
    parentRecordContext.value = []
  } catch (err) {
    console.error('generic_page: invalid selected_record route data', err)
    navigationRecord.value = null
    parentRecordContext.value = []
  }
}

function buildFormSourceRecord(currentGridRecord = null) {
  const inherited = {}

  // Parent context contains resolved parent keys only. Do not merge the
  // complete navigation record into INSERT values.
  for (const parent of parentRecordContext.value) {
    Object.assign(inherited, parent.values || {})
  }

  const gridSource = { ...(currentGridRecord || {}) }

  formInheritedRecord.value = inherited
  formGridSourceRecord.value = gridSource

  // Keep the selected Grid row available only as a binding-resolution source.
  return {
    ...inherited,
    ...gridSource
  }
}

function isMissingInsertContextError(err) {
  const detail = err?.response?.data?.detail || ''
  return typeof detail === 'string' && (
    detail.includes('Required field') ||
    detail.includes('has no value') ||
    detail.includes('Unable to resolve where_clause parameter')
  )
}

async function resolveInsertContextFilters(componentName, fieldMode, sourceRecord) {
  if (!componentName) return {}

  try {
    return await resolveWhereFilters(
      componentName,
      fieldMode,
      sourceRecord
    )
  } catch (err) {
    if (isMissingInsertContextError(err)) {
      return {}
    }
    throw err
  }
}

async function buildFormInitialValues(mode, sourceRecord) {
  const config = formConfigApis[mode]?.config?.value || {}
  const fields = config.fields || {}
  const allowedFields = new Set(
    config.field_order || Object.keys(fields)
  )

  const initialValues = {}

  // Parent context contains key values resolved from the parent component.
  // Only these values may be inherited directly; ordinary fields from a
  // selected Grid row are never copied into a new record.
  for (const [field, value] of Object.entries(formInheritedRecord.value)) {
    if (
      allowedFields.has(field) &&
      !/^log_/i.test(field) &&
      value !== undefined &&
      value !== null
    ) {
      initialValues[field] = value
    }
  }

  const bindingSourceRecord = { ...(sourceRecord || {}) }

  // A sibling row's own primary key must never become the new record's key.
  for (const field of formPrimaryKeyFields.value) {
    const hasInheritedValue = Object.prototype.hasOwnProperty.call(
      formInheritedRecord.value,
      field
    )
    const hasGridValue = Object.prototype.hasOwnProperty.call(
      formGridSourceRecord.value,
      field
    )

    if (hasInheritedValue) {
      bindingSourceRecord[field] = formInheritedRecord.value[field]
    } else if (hasGridValue) {
      delete bindingSourceRecord[field]
    }
  }

  // INSERT inherits only explicit Grid/Form where_clause bindings. The
  // selected row is a resolver input, not a template for the new record.
  const gridFilters = await resolveInsertContextFilters(
    derivedGridName,
    'list',
    bindingSourceRecord
  )
  const formFilters = await resolveInsertContextFilters(
    derivedFormName,
    mode,
    bindingSourceRecord
  )
  const resolved = {
    ...gridFilters,
    ...formFilters
  }

  for (const [field, value] of Object.entries(resolved)) {
    const isPrimaryKey = formPrimaryKeyFields.value.includes(field)
    const hasInheritedValue = Object.prototype.hasOwnProperty.call(
      formInheritedRecord.value,
      field
    )
    const hasGridValue = Object.prototype.hasOwnProperty.call(
      formGridSourceRecord.value,
      field
    )
    const resolvesToCurrentGridKey = isPrimaryKey &&
      hasGridValue &&
      !hasInheritedValue &&
      String(value) === String(formGridSourceRecord.value[field])

    if (
      allowedFields.has(field) &&
      !/^log_/i.test(field) &&
      value !== undefined &&
      value !== null &&
      !resolvesToCurrentGridKey
    ) {
      initialValues[field] = value
    }
  }

  return initialValues
}

async function openForm(mode, record = null) {
  formMode.value = mode
  formError.value = null

  const targetRecord = record || (
    mode === 'insert'
      ? gridSelectedRecord.value
      : selectedRecord.value
  ) || null
  const sourceRecord = buildFormSourceRecord(targetRecord)
  formSourceRecord.value = sourceRecord

  await loadFormModeConfig(mode)

  if (mode === 'insert') {
    selectedRecord.value = await buildFormInitialValues(
      mode,
      sourceRecord
    )
    selectedId.value = null
    showForm.value = true
    return
  }

  if (!hasSelection.value) {
    console.warn('generic_page: form requested without selected grid record')
    return
  }

  if (!targetRecord) {
    console.warn('generic_page: form requested without target record')
    return
  }

  selectedRecord.value = { ...targetRecord }

  try {
    selectedId.value = await buildFormRecordIdentity(selectedRecord.value)
  } catch (err) {
    console.error('generic_page: record identity resolution failed', err)
    return
  }

  showForm.value = true
}

async function onFormSave(formData) {
  const data = typeof FormData !== 'undefined' && formData instanceof FormData
    ? formData
    : { ...(formData || {}) }

  formError.value = null

  try {
    let result = null

    if (formMode.value === 'insert') {
      result = await loadFormData({
        mode: 'insert',
        payload: data,
        params: await buildFormQueryParams()
      })
    } else if (formMode.value === 'update') {
      const id = selectedId.value

      if (id === null || id === undefined || id === '') {
        throw new Error('Primary key identity is required for update')
      }

      result = await loadFormData({
        mode: 'update',
        id,
        payload: data,
        params: await buildFormQueryParams()
      })
    } else {
      return
    }

    const savedRecord = result?.item || result?.data || result || null
    showForm.value = false

    if (savedRecord) {
      selectedRecord.value = { ...savedRecord }

      try {
        selectedId.value = await buildFormRecordIdentity(selectedRecord.value)
      } catch (err) {
        console.error('generic_page: saved record identity resolution failed', err)
        selectedId.value = null
      }

      gridSelectedRecord.value = formMode.value === 'update'
        ? { ...savedRecord }
        : null
      gridSelectedId.value = formMode.value === 'update'
        ? selectedId.value
        : null
    } else {
      selectedRecord.value = null
      gridSelectedRecord.value = null
      gridSelectedId.value = null
      selectedId.value = null
    }

    await refreshGridAfterMutation()
  } catch (err) {
    console.error('generic_page: save failed', err)

    const messageKey = err?.response?.data?.detail?.message_key

    if (messageKey) {
      formError.value = await translate(messageKey, language.value)
    } else {
      formError.value = err?.response?.data?.detail ||
        err?.message ||
        'Component data request failed'
    }
  }
}

async function resolveDownloadError(err) {
  let responseData = err?.response?.data

  if (responseData instanceof Blob) {
    const text = await responseData.text()

    try {
      responseData = JSON.parse(text)
    } catch {
      return text || err?.message || 'File download failed'
    }
  }

  const detail = responseData?.detail

  if (detail?.message_key) {
    return await translate(detail.message_key, language.value)
  }

  if (typeof detail === 'string') {
    return detail
  }

  return err?.message || 'File download failed'
}

async function onFormDownload(fieldName) {
  formError.value = null

  try {
    if (typeof fieldName !== 'string' || !fieldName.trim()) {
      throw new Error('File field name is required')
    }

    let id = selectedId.value

    if (id === null || id === undefined || id === '') {
      id = await buildFormRecordIdentity(selectedRecord.value)
    }

    if (id === null || id === undefined || id === '') {
      throw new Error('Primary key identity is required for file download')
    }

    if (typeof formApi.downloadFile !== 'function') {
      throw new Error('File download is not available in useComponentData')
    }

    const file = await formApi.downloadFile({
      id,
      fieldName,
      params: await buildFormQueryParams()
    })

    if (!(file?.blob instanceof Blob)) {
      throw new Error('The server returned an invalid file response')
    }

    const objectUrl = URL.createObjectURL(file.blob)
    const downloadLink = document.createElement('a')

    downloadLink.href = objectUrl
    downloadLink.download = file.filename || fieldName
    downloadLink.style.display = 'none'

    document.body.appendChild(downloadLink)
    downloadLink.click()
    document.body.removeChild(downloadLink)

    window.setTimeout(() => {
      URL.revokeObjectURL(objectUrl)
    }, 1000)
  } catch (err) {
    console.error('generic_page: file download failed', err)
    formError.value = await resolveDownloadError(err)
  }
}

async function onFormDelete(deletedId) {
  const id = deletedId || selectedId.value
  formError.value = null

  if (id === null || id === undefined || id === '') {
    formError.value = await translate('record_identity_required', language.value)
    return
  }

  try {
    await loadFormData({
      mode: 'delete',
      id,
      params: await buildFormQueryParams()
    })

    await refreshGridAfterMutation()
    showForm.value = false
    selectedRecord.value = null
    gridSelectedRecord.value = null
    gridSelectedId.value = null
    selectedId.value = null
  } catch (err) {
    const messageKey = err?.response?.data?.detail?.message_key

    if (messageKey) {
      formError.value = await translate(messageKey, language.value)
    } else {
      formError.value = err?.response?.data?.detail ||
        err?.message ||
        'Component data request failed'
    }
  }
}

function closeForm() {
  formError.value = null

  if (formMode.value === 'insert') {
    selectedRecord.value = gridSelectedRecord.value
      ? { ...gridSelectedRecord.value }
      : null
    selectedId.value = gridSelectedId.value
  }

  showForm.value = false
}

function handleInsert() {
  openForm('insert')
}

function handleUpdate() {
  if (!hasSelection.value) return
  openForm('update', selectedRecord.value)
}

function handleView() {
  if (!hasSelection.value) return
  openForm('view', selectedRecord.value)
}

function handleDelete() {
  if (!hasSelection.value) return
  openForm('delete', selectedRecord.value)
}

async function loadRendererTypes() {
  rendererTypes.value = []
  rendererMenuOpen.value = false
  if (!props.c_page_renderer || !props.pageTitleKey) return

  rendererLoading.value = true
  try {
    const response = await axios.get('/renderer/types', {
      params: { page_key: props.pageTitleKey }
    })
    rendererTypes.value = Array.isArray(response.data) ? response.data : []
  } catch (err) {
    rendererTypes.value = []
    console.warn('generic_page: Renderer permissions could not be loaded', err)
  } finally {
    rendererLoading.value = false
  }
}

function handleRenderer() {
  if (rendererExporting.value || rendererLoading.value) return
  rendererError.value = null
  rendererMenuOpen.value = !rendererMenuOpen.value
}

async function rendererText(key, fallback) {
  const value = await translate(key, language.value)
  return value && value !== key ? value : fallback
}

async function resolveRendererError(err) {
  const data = err?.response?.data
  if (data instanceof Blob) {
    const raw = await data.text()
    try {
      const parsed = JSON.parse(raw)
      return parsed?.detail || raw || 'Renderer export failed.'
    } catch {
      return raw || err?.message || 'Renderer export failed.'
    }
  }
  return data?.detail || err?.message || await rendererText('renderer.error.failed', 'Renderer export failed.')
}

async function triggerRendererDownload(response, renderer) {
  const blob = response.data
  if (!(blob instanceof Blob)) {
    throw new Error(await rendererText('renderer.error.invalid_file', 'The Renderer returned an invalid file.'))
  }

  const disposition = response.headers?.['content-disposition'] || ''
  const encoded = disposition.match(/filename\*\s*=\s*(?:UTF-8'')?([^;]+)/i)
  const regular = disposition.match(/filename\s*=\s*(?:"([^"]+)"|([^;]+))/i)
  let filename = encoded?.[1]?.trim().replace(/^["']|["']$/g, '')
  if (filename) {
    try { filename = decodeURIComponent(filename) } catch { /* Keep the encoded fallback. */ }
  }
  filename = filename || regular?.[1] || regular?.[2]?.trim() ||
    `${props.pageTitleKey || 'PULSAR'}.${renderer.c_renderer_type || 'file'}`

  const objectUrl = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = objectUrl
  link.download = filename
  link.style.display = 'none'
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  window.setTimeout(() => URL.revokeObjectURL(objectUrl), 1500)
}

async function handleRendererSelect(renderer) {
  if (!renderer?.c_renderer_type || rendererExporting.value) return
  rendererMenuOpen.value = false
  rendererError.value = null
  rendererExporting.value = true

  try {
    let endpoint
    let payload

    if (reportGeneratorEnabled.value) {
      endpoint = '/renderer/export/report'
      payload = await reportGeneratorRef.value?.getRendererPayload?.()
      if (!payload) {
        throw new Error(await rendererText('renderer.error.report_not_ready', 'The Report Generator export context is not ready.'))
      }
    } else {
      endpoint = '/renderer/export/grid'
      if (!gridHasRetrieved.value) {
        throw new Error(await rendererText('renderer.error.grid_refresh_required', 'Refresh the Grid before exporting its current result set.'))
      }
      const currentColumns = gridRuntimeRef.value?.getRendererColumns?.() ||
        (gridRuntimeConfig.value?.field_order || [])
          .filter(field => gridRuntimeConfig.value?.fields?.[field]?.visible_in_grid !== false)
          .map(field => ({
            field,
            label: gridRuntimeConfig.value?.translations?.[field] || field
          }))
      if (!currentColumns.length) {
        throw new Error(await rendererText('renderer.error.no_visible_columns', 'The Grid has no visible columns to export.'))
      }

      const whereFilters = await resolveWhereFilters(
        derivedGridName,
        props.gridFieldMode,
        navigationRecord.value
      )
      payload = {
        page_key: props.pageTitleKey,
        component_name: derivedGridName,
        renderer_type: renderer.c_renderer_type,
        where_filters: whereFilters,
        grid_search: gridSearchFilters.value || {},
        field_order: currentColumns.map(column => column.field),
        field_labels: Object.fromEntries(
          currentColumns.map(column => [column.field, column.label || column.field])
        ),
        title: props.pageTitleKey || 'PULSAR'
      }
    }

    payload.renderer_type = renderer.c_renderer_type
    payload.rtl = languageMeta.value?.is_rtl === true
    const response = await axios.post(endpoint, payload, {
      responseType: 'blob'
    })
    await triggerRendererDownload(response, renderer)
  } catch (err) {
    console.error('generic_page: Renderer export failed', err)
    rendererError.value = await resolveRendererError(err)
  } finally {
    rendererExporting.value = false
  }
}

async function handleRefresh() {
  try {
    if (reportGeneratorEnabled.value) {
      await reportGeneratorRef.value?.runReport()
      return
    }

    await loadRecords()
  } catch (err) {
    console.error('generic_page: refresh failed', err)
  }
}

async function initializePage() {
  pageLoading.value = true
  pageError.value = null

  try {
    if (!derivedGridName) throw new Error('Grid component name is not available')

    restoreSelectedRecord()
    restoreParentRecordContext()
    await appendCurrentParentRecord()
    await translateParentRecordContext()
    await loadPageFeaturePermissions()
    await loadFunctionOnboardingTitle()

    selectedRecord.value = null
    gridSelectedRecord.value = null
    gridSelectedId.value = null
    selectedId.value = null

    await fetchGridBase()
    await fetchGridConfig()
    await loadReportPageConfiguration()
    await loadRendererTypes()

    if (reportGeneratorEnabled.value) {
      await loadReportAutoRetrievePreference()
    } else {
      if (!derivedFormName) throw new Error('Form component name is not available')
      await formBaseApis.view.fetchBase()
      await formConfigApis.view.fetchConfig()
      pageInitializationReady.value = true
      maybeRunInitialGridRetrieve()
    }
  } catch (err) {
    console.error('generic_page: initialization failed', err)
    pageError.value = err?.message || 'Failed to initialize page'
  } finally {
    pageLoading.value = false
  }
}

onMounted(initializePage)

watch(
  () => route.query?.selected_record,
  async () => {
    restoreSelectedRecord()
    restoreParentRecordContext()
    await appendCurrentParentRecord()
    await translateParentRecordContext()

    selectedRecord.value = null
    gridSelectedRecord.value = null
    gridSelectedId.value = null
    selectedId.value = null
    showForm.value = false
    formError.value = null

    if (!pageLoading.value && !reportGeneratorEnabled.value) {
      if (autoRetrieve.value) {
        try {
          await loadRecords()
        } catch (err) {
          console.error('generic_page: selected record scope reload failed', err)
        }
      } else {
        clearGridRecords()
      }
    }
  }
)

watch(language, async () => {
  await translateParentRecordContext()
  await loadFunctionOnboardingTitle()

  if (!pageLoading.value && !reportGeneratorEnabled.value && autoRetrieve.value) {
    try {
      await loadRecords()
    } catch (err) {
      console.error('generic_page: language reload failed', err)
    }
  }
})

// Important Learning Points:
// 1. generic_page coordinates dynamic Grid, Form, ContextPanel, and Panel Function execution.
// 2. navigationRecord is the source record received from the parent page.
// 3. selectedRecord belongs exclusively to the current target Grid.
// 4. ContextPanel receives only the current Grid selectedRecord.
// 5. ContextPanel receives derivedGridName as sourceComponent metadata.
// 6. sourceComponent identifies the navigation source component only.
// 7. sourceComponent is not interpreted as a primary-key definition.
// 8. Parent Record identity is resolved through useComponentKey.
// 9. Parent Record Context is a navigation chain independent of target Grid selection.
// 10. route.selected_record never becomes the current Grid selection.
// 11. navigationRecord is used by metadata-driven where resolution.
// 12. Target Grid selection is established only by handleRowSelected.
// 13. Target Grid selection controls ContextPanel button availability.
// 14. Target Grid selection controls CRUD availability.
// 15. Record identity is resolved only after target Grid selection.
// 16. Record identity is resolved through useComponentKey.
// 17. Simple and composite primary-key semantics belong in component_key.py.
// 18. generic_page does not interpret where_clause.
// 19. where_clause resolution belongs to useComponentWhere/component_where.py.
// 20. selected_record and runtime_context remain separate contexts.
// 21. parent_record_context is navigation metadata and not CRUD identity.
// 22. profile_id remains part of the authenticated runtime context.
// 23. profile_id is never converted into parm[n].
// 24. Form query parameters are converted to where_clause[field] transport.
// 25. CRUD record identity remains an opaque value supplied by useComponentKey.
// 26. Dynamic pages remain metadata-driven.
// 27. No table-specific primary-key fields are hard-coded here.
// 28. Parent Record title and primary-key field labels use the translation dictionary.
// 29. Parent Record visual alignment follows the active page language direction.
// 30. Visual Level Theme is independent from page_type.
// 31. generic_page consumes Theme tokens and does not define the palette.
// 32. Navigation level is resolved from usePageNavigation as the single runtime source.
// 33. Visual theme level is independent from selectedRecord, navigationRecord, runtime_context, and page_type.
// 34. generic_page does not calculate or mutate navigation depth.
// 35. Delete business-rule errors are translated and displayed in the active Form.
// 36. Backend business errors remain authoritative and are identified by message_key.
// 37. generic_page does not interpret fn_has_child or child-record semantics.
// 38. parentRecordContext is initialized as an empty reactive array before template rendering.
// 39. Panel Function execution is delegated to usePanelFunction.
// 40. Panel Function receives its function name, Cartable key, context, and selected record from ContextPanel.
// 41. Panel Function results are rendered by the metadata-driven FunctionResultViewer.
// 42. Panel Function errors and loading state are surfaced independently of Form and Grid state.
// 43. Backend authorization and validation remain mandatory for Panel Function execution.
// 44. The /functions/execute endpoint must exist and be verified in the Backend.
// 45. generic_page does not execute arbitrary frontend code from Panel Function metadata.
// 46. ParentRecordContext is rendered above the current Grid.
// 47. ParentRecordContext presentation consumes the existing navigation context without resolving identity independently.
// 48. FormData payloads are passed to useComponentData without object spreading.
// 49. File download requests use the opaque record identity resolved by useComponentKey.
// 50. File transport and Blob handling belong to useComponentData, not generic_page.
// 51. File field names are supplied by the metadata-driven Form component.
// 52. generic_page does not hard-code binary database fields or table names.
// 53. Colony Guidance visibility is resolved through the effective permission catalog.
// 54. Colony Guidance context is derived from current, navigation, and runtime record context.
// 55. Colony Development Workspace unifies read-only guidance, registered PB Panel Function execution, and the configured Pali Analyst result view.
// 56. The Colony Guidance Panel Function is routed into the unified workspace; other Panel Functions retain the generic result dialog.
// 57. Function Onboarding is exposed only for a selected Function registry record and an effective onboarding permission.
// 58. Function Onboarding validation is delegated to its independent backend workflow and does not execute or mutate the selected Function.
</script>

<style scoped>
/* Visual Level Theme is provided by usePageLevelTheme(). */
</style>
