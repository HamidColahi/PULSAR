<!--
 File: frontend/src/template/TemplateComponentDemoPage.vue
 Description: Copyable developer reference for Panel-launched coded components
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import TopControls from '@/components/top_controls.vue'
import { darkMode, languageMeta } from '@/stores/uiStore'
import { usePageNavigation } from '@/composables/usePageNavigation'
import axios from '@/utils/axiosInstance'

const route = useRoute()
const { registerPage, resetNavigation } = usePageNavigation()

const parameters = computed(() => parseObject(route.query.parameters))
const selectedRecord = computed(() => parseObject(route.query.selected_record))
const requiresSelection = computed(() => String(route.query.requires_selection ?? 'true').toLowerCase() !== 'false')
const selectionMissing = computed(() => requiresSelection.value && Object.keys(selectedRecord.value).length === 0)
const context = computed(() => parseObject(route.query.context))
const isRtl = computed(() => languageMeta.value?.is_rtl === true)

const loading = ref(false)
const error = ref('')
const runtimeResult = ref(null)

function parseObject(value) {
  if (!value) return {}
  try {
    const parsed = JSON.parse(String(value))
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed)
      ? parsed
      : {}
  } catch {
    return {}
  }
}

async function inspectRuntime() {
  if (selectionMissing.value) {
    error.value = 'Select a Grid record before running this component.'
    runtimeResult.value = null
    return
  }
  loading.value = true
  error.value = ''
  runtimeResult.value = null

  try {
    const response = await axios.post('/template-component-demo/inspect', {
      parameters: parameters.value,
      selected_record: selectedRecord.value,
      context: context.value
    })
    runtimeResult.value = response.data
  } catch (err) {
    error.value = err?.response?.data?.detail ||
      err?.message ||
      'Unable to inspect the component runtime.'
  } finally {
    loading.value = false
  }
}

onMounted(async () => {
  registerPage('page_template_component_demo', window.history.state?.position)
  if (selectionMissing.value) {
    error.value = 'Select a Grid record before running this component.'
    return
  }
  await inspectRuntime()
})

onUnmounted(() => resetNavigation())
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen" :dir="isRtl ? 'rtl' : 'ltr'">
    <TopControls pageTitleKey="page_template_component_demo" />

    <main class="mx-auto w-full max-w-[1400px] px-3 pb-10 pt-20 sm:px-5">
      <section class="pulsar-surface mb-4 p-4 sm:p-6">
        <div class="flex flex-wrap items-start justify-between gap-3">
          <div>
            <div class="text-xs font-bold uppercase tracking-[0.18em] text-primary">Developer Reference</div>
            <h1 class="mt-2 text-2xl font-bold text-label">Template Component Test</h1>
            <p class="mt-2 max-w-3xl text-sm leading-6 text-muted">
              A minimal, copyable example of a dedicated Vue page launched from a PULSAR Context Panel.
              It demonstrates launch parameters, the selected Grid record, runtime context, and
              authenticated backend execution.
            </p>
          </div>
          <button
            type="button"
            :disabled="loading || selectionMissing"
            class="rounded-lg bg-primary px-4 py-2 text-sm font-semibold text-white disabled:opacity-50"
            @click="inspectRuntime"
          >
            {{ loading ? 'Inspecting...' : 'Run runtime test' }}
          </button>
        </div>
        <div v-if="selectionMissing" class="mt-4 rounded-lg border border-amber-400/30 bg-amber-400/5 p-3 text-sm text-muted" role="status">
          This component requires a selected Grid record. Return to the Grid and select a record first.
        </div>
        <div v-if="error" class="mt-4 rounded-lg border border-rose-300/50 bg-rose-500/5 p-3 text-sm text-rose-600" role="alert">
          {{ error }}
        </div>
        <div v-if="runtimeResult" class="mt-4 grid grid-cols-1 gap-3 sm:grid-cols-3">
          <div class="rounded-xl border border-border bg-panel p-3">
            <div class="text-xs text-muted">Backend authentication</div>
            <div class="mt-1 text-sm font-bold text-label">{{ runtimeResult.authenticated ? 'Verified' : 'Not verified' }}</div>
          </div>
          <div class="rounded-xl border border-border bg-panel p-3">
            <div class="text-xs text-muted">Runtime user ID</div>
            <div class="mt-1 break-all text-sm font-bold text-label">{{ runtimeResult.runtime_user_id }}</div>
          </div>
          <div class="rounded-xl border border-border bg-panel p-3">
            <div class="text-xs text-muted">Selected record</div>
            <div class="mt-1 text-sm font-bold text-label">
              {{ runtimeResult.diagnostics.selected_record_received ? 'Received' : 'Not provided' }}
              · {{ runtimeResult.diagnostics.selected_record_field_count }} fields
            </div>
          </div>
        </div>
      </section>

      <section class="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <article class="pulsar-surface min-w-0 p-4">
          <h2 class="text-base font-bold text-label">1. Panel launch parameters</h2>
          <p class="mt-1 text-xs text-muted">Configured in t_cartable_panel.c_panel_parameters.</p>
          <pre class="mt-3 overflow-x-auto rounded-lg bg-slate-950 p-3 text-xs leading-5 text-slate-100">{{ JSON.stringify(parameters, null, 2) }}</pre>
        </article>

        <article class="pulsar-surface min-w-0 p-4">
          <h2 class="text-base font-bold text-label">2. Selected Grid record</h2>
          <p class="mt-1 text-xs text-muted">Forwarded by Context Panel as selected_record.</p>
          <pre class="mt-3 max-h-72 overflow-auto rounded-lg bg-slate-950 p-3 text-xs leading-5 text-slate-100">{{ JSON.stringify(selectedRecord, null, 2) }}</pre>
        </article>

        <article class="pulsar-surface min-w-0 p-4">
          <h2 class="text-base font-bold text-label">3. Runtime context</h2>
          <p class="mt-1 text-xs text-muted">Contains context_id, source_component, and parent_record_context.</p>
          <pre class="mt-3 max-h-72 overflow-auto rounded-lg bg-slate-950 p-3 text-xs leading-5 text-slate-100">{{ JSON.stringify(context, null, 2) }}</pre>
        </article>

        <article class="pulsar-surface min-w-0 p-4">
          <h2 class="text-base font-bold text-label">4. Backend response</h2>
          <p class="mt-1 text-xs text-muted">Identity is derived from the authenticated token, not from Panel parameters.</p>
          <pre class="mt-3 max-h-72 overflow-auto rounded-lg bg-slate-950 p-3 text-xs leading-5 text-slate-100">{{ JSON.stringify(runtimeResult, null, 2) }}</pre>
        </article>
      </section>

      <section class="pulsar-surface mt-4 p-4 sm:p-5">
        <h2 class="text-base font-bold text-label">Developer copy guide</h2>
        <ol class="mt-3 list-decimal space-y-2 ps-5 text-sm leading-6 text-muted">
          <li>Copy this Vue page and replace its UI and business behavior.</li>
          <li>Define a Pydantic request schema for the inputs your component needs.</li>
          <li>Create a dedicated FastAPI route and service; derive the user from get_current_user.</li>
          <li>Register the route in the Vue router and the API router in backend/main.py.</li>
          <li>Register the target page and Panel route/parameters in database metadata.</li>
          <li>Grant page access through PULSAR Page Access Management and test from a real Grid selection.</li>
        </ol>
        <p class="mt-3 rounded-lg border border-amber-400/30 bg-amber-400/5 p-3 text-xs leading-5 text-muted">
          Security note: parameters, selected_record, and context are untrusted browser input.
          Never use them as proof of identity or authorization. Validate all values and enforce
          permissions in the backend.
        </p>
      </section>
    </main>
  </div>
</template>
