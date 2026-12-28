<!--
 File: frontend/src/components/colony/ColonyConditionTable.vue
 Description: Use Case-scoped Condition Table editor for Activity Diagram Classes.
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <Teleport to="body">
    <div class="fixed inset-0 z-[125] flex items-center justify-center bg-slate-950/60 p-2 backdrop-blur-[2px] sm:p-4" role="presentation" @click.self="requestClose">
      <section class="flex max-h-[96vh] w-full max-w-6xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl" role="dialog" aria-modal="true" aria-labelledby="condition-table-title" dir="ltr">
        <header class="flex shrink-0 items-center justify-between gap-3 border-b border-border px-4 py-3">
          <div class="min-w-0">
            <h2 id="condition-table-title" class="truncate text-sm font-semibold text-label">Condition Table</h2>
            <p class="truncate text-[11px] text-muted">{{ record.c_pb_title || record.c_pb_code || 'Use Case' }} · PB {{ record.c_pb_id }}</p>
          </div>
          <button type="button" class="inline-flex h-8 w-8 items-center justify-center rounded-lg text-muted hover:bg-hover hover:text-label" aria-label="Close Condition Table" @click="requestClose">×</button>
        </header>

        <div v-if="error" class="mx-4 mt-3 rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-xs text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300" role="alert">{{ error }}</div>
        <div v-if="success" class="mx-4 mt-3 rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-xs text-emerald-800 dark:border-emerald-900/50 dark:bg-emerald-950/20 dark:text-emerald-300" role="status">{{ success }}</div>

        <main class="grid min-h-0 flex-1 grid-cols-1 gap-0 overflow-y-auto lg:grid-cols-[minmax(0,1fr)_minmax(360px,0.9fr)]">
          <section class="min-w-0 border-b border-border p-4 lg:border-b-0 lg:border-r">
            <div class="mb-3 flex items-center justify-between gap-2">
              <h3 class="text-xs font-semibold text-label">Transition Rules</h3>
              <button type="button" class="rounded-lg border border-border px-3 py-1.5 text-[11px] font-semibold text-label hover:border-primary hover:text-primary" :disabled="loading || saving" @click="startNewRule">New Rule</button>
            </div>
            <div v-if="loading" class="py-10 text-center text-xs text-muted">Loading Condition Table…</div>
            <div v-else-if="rules.length === 0" class="rounded-xl border border-dashed border-border px-4 py-10 text-center">
              <p class="text-xs font-semibold text-label">No transition rules defined</p>
              <p class="mt-1 text-[11px] text-muted">Select a Class used by this Use Case Activity Diagram and define its first transition.</p>
            </div>
            <div v-else class="space-y-2">
              <article v-for="rule in rules" :key="rule.c_condition_id" class="rounded-xl border border-border p-3 transition" :class="editingId === rule.c_condition_id ? 'border-primary bg-primary/5' : 'bg-panel'">
                <div class="flex items-start justify-between gap-2">
                  <div class="min-w-0">
                    <div class="truncate text-xs font-semibold text-label">{{ rule.c_title || rule.c_model_name || rule.class_title || 'Condition' }}</div>
                    <div class="mt-1 text-[10px] text-muted">{{ rule.class_title || rule.c_model_name }} · #{{ rule.c_sequence }}</div>
                  </div>
                  <div class="flex shrink-0 items-center gap-1">
                    <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover" @click="editRule(rule)">Edit</button>
                    <button type="button" class="rounded-md border border-red-200 px-2 py-1 text-[10px] text-red-600 hover:bg-red-50 dark:border-red-900/50 dark:hover:bg-red-950/20" :disabled="saving" @click="deleteRule(rule)">Delete</button>
                  </div>
                </div>
                <div class="mt-2 flex flex-wrap items-center gap-2 text-[11px]">
                  <span class="rounded-md bg-slate-100 px-2 py-1 font-mono text-slate-700 dark:bg-slate-800 dark:text-slate-200">{{ stateLabel(rule.c_start_state) }}</span>
                  <span class="text-muted">→</span>
                  <span class="rounded-md bg-sky-50 px-2 py-1 font-mono text-sky-800 dark:bg-sky-950/40 dark:text-sky-200">{{ stateLabel(rule.c_final_state) }}</span>
                  <span v-if="rule.c_trigger" class="rounded-full border border-border px-2 py-0.5 text-[10px] text-muted">{{ rule.c_trigger }}</span>
                </div>
                <p v-if="rule.c_condition" class="mt-2 line-clamp-2 text-[10px] text-muted">{{ rule.c_condition }}</p>
              </article>
            </div>
          </section>

          <section class="min-w-0 p-4">
            <div class="mb-3 flex items-center justify-between gap-2">
              <h3 class="text-xs font-semibold text-label">{{ editingId ? 'Edit Transition Rule' : 'New Transition Rule' }}</h3>
              <span class="text-[10px] text-muted">Use Case-scoped</span>
            </div>
            <div class="space-y-3">
              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Class</span>
                <select v-model="form.c_class_id" class="condition-input" :disabled="saving || classes.length === 0" @change="handleClassChange">
                  <option value="">Select a Class</option>
                  <option v-for="item in classes" :key="item.c_data_model_id" :value="item.c_data_model_id">{{ item.class_title || item.c_title || item.c_model_name }} · {{ item.c_model_type }}</option>
                </select>
                <span class="text-[10px] text-muted">Only Classes linked to Object Actions in this Use Case Activity Diagram are available.</span>
              </label>

              <div class="grid grid-cols-2 gap-2">
                <label class="block space-y-1">
                  <span class="text-[10px] font-semibold text-muted">Start State</span>
                  <select v-model="form.c_start_state" class="condition-input" :disabled="saving">
                    <option value="">Select Start State</option>
                    <option v-for="state in states" :key="'start-' + state.state_code" :value="state.state_code">{{ state.state_code }} · {{ state.state_title || '' }}</option>
                  </select>
                </label>
                <label class="block space-y-1">
                  <span class="text-[10px] font-semibold text-muted">Final State</span>
                  <select v-model="form.c_final_state" class="condition-input" :disabled="saving">
                    <option value="">Select Final State</option>
                    <option v-for="state in states" :key="'final-' + state.state_code" :value="state.state_code">{{ state.state_code }} · {{ state.state_title || '' }}</option>
                  </select>
                </label>
              </div>

              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Sequence</span>
                <input v-model.number="form.c_sequence" type="number" min="1" step="1" class="condition-input" :disabled="saving" />
              </label>
              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Trigger</span>
                <input v-model="form.c_trigger" type="text" maxlength="255" class="condition-input" placeholder="Optional event or action" :disabled="saving" />
              </label>
              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Condition</span>
                <textarea v-model="form.c_condition" rows="2" class="condition-input" placeholder="Rule applicability condition" :disabled="saving" />
              </label>
              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Validation Contract (SQL)</span>
                <textarea v-model="form.c_validation_contract" rows="5" class="condition-input font-mono" placeholder="Parameterized, read-only SQL validation contract" :disabled="saving" />
                <span class="text-[10px] text-muted">Stored as a contract definition. Runtime execution is not enabled by this editor yet.</span>
              </label>
              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Title</span>
                <input v-model="form.c_title" type="text" maxlength="255" class="condition-input" :disabled="saving" />
              </label>
              <label class="block space-y-1">
                <span class="text-[10px] font-semibold text-muted">Description</span>
                <textarea v-model="form.c_description" rows="2" class="condition-input" :disabled="saving" />
              </label>
            </div>
            <div class="mt-4 flex flex-wrap justify-end gap-2 border-t border-border pt-3">
              <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:bg-hover" :disabled="saving" @click="resetForm">Reset</button>
              <button type="button" class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white hover:opacity-90 disabled:opacity-50" :disabled="saving || !canSave" @click="saveRule">{{ saving ? 'Saving…' : editingId ? 'Save Changes' : 'Create Rule' }}</button>
            </div>
          </section>
        </main>

        <footer class="flex shrink-0 items-center justify-between gap-3 border-t border-border px-4 py-2.5">
          <span class="text-[10px] text-muted">{{ classes.length }} eligible Classes · {{ rules.length }} rules</span>
          <button type="button" class="rounded-lg border border-border px-4 py-2 text-xs font-semibold text-label hover:bg-hover" @click="requestClose">Close</button>
        </footer>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import axios from '@/utils/axiosInstance'

const props = defineProps({
  record: { type: Object, required: true },
  pageKey: { type: String, required: true }
})
const emit = defineEmits(['close', 'saved'])

const classes = ref([])
const states = ref([])
const rules = ref([])
const loading = ref(false)
const saving = ref(false)
const error = ref('')
const success = ref('')
const editingId = ref(null)
const form = reactive({
  c_class_id: '',
  c_sequence: 1,
  c_start_state: '',
  c_final_state: '',
  c_trigger: '',
  c_condition: '',
  c_validation_contract: '',
  c_title: '',
  c_description: ''
})

const canSave = computed(() => (
  !!form.c_class_id &&
  !!form.c_start_state &&
  !!form.c_final_state &&
  form.c_start_state !== form.c_final_state &&
  Number.isInteger(Number(form.c_sequence)) &&
  Number(form.c_sequence) > 0
))

function stateLabel(code) {
  const item = states.value.find(state => String(state.state_code) === String(code))
  return item ? `${item.state_code} · ${item.state_title || ''}` : String(code)
}

function resetForm() {
  editingId.value = null
  Object.assign(form, {
    c_class_id: classes.value[0]?.c_data_model_id || '',
    c_sequence: 1,
    c_start_state: '',
    c_final_state: '',
    c_trigger: '',
    c_condition: '',
    c_validation_contract: '',
    c_title: '',
    c_description: ''
  })
  if (form.c_class_id) handleClassChange()
  error.value = ''
}

function startNewRule() {
  resetForm()
  success.value = ''
}

function handleClassChange() {
  const classRules = rules.value.filter(item => item.c_class_id === form.c_class_id)
  const maxSequence = classRules.reduce((max, item) => Math.max(max, Number(item.c_sequence) || 0), 0)
  form.c_sequence = maxSequence + 1
}

function editRule(rule) {
  editingId.value = rule.c_condition_id
  Object.assign(form, {
    c_class_id: rule.c_class_id,
    c_sequence: Number(rule.c_sequence),
    c_start_state: String(rule.c_start_state),
    c_final_state: String(rule.c_final_state),
    c_trigger: rule.c_trigger || '',
    c_condition: rule.c_condition || '',
    c_validation_contract: rule.c_validation_contract || '',
    c_title: rule.c_title || '',
    c_description: rule.c_description || ''
  })
  error.value = ''
  success.value = ''
}

async function loadOptions() {
  const response = await axios.get(
    `/colony/use-cases/${encodeURIComponent(props.record.c_pb_id)}/condition-table/options`,
    { params: { page_key: props.pageKey } }
  )
  classes.value = response.data?.classes || []
  states.value = response.data?.states || []
}

async function loadRules() {
  const response = await axios.get(
    `/colony/use-cases/${encodeURIComponent(props.record.c_pb_id)}/condition-table`,
    { params: { page_key: props.pageKey } }
  )
  rules.value = response.data?.items || []
}

async function reload() {
  loading.value = true
  error.value = ''
  try {
    await loadOptions()
    await loadRules()
    if (!form.c_class_id && classes.value.length) resetForm()
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Condition Table could not be loaded.'
  } finally {
    loading.value = false
  }
}

async function saveRule() {
  if (!canSave.value) return
  saving.value = true
  error.value = ''
  success.value = ''
  const payload = {
    ...form,
    c_sequence: Number(form.c_sequence),
    page_key: props.pageKey
  }
  try {
    if (editingId.value) {
      await axios.put(
        `/colony/use-cases/${encodeURIComponent(props.record.c_pb_id)}/condition-table/${encodeURIComponent(editingId.value)}`,
        payload
      )
    } else {
      await axios.post(
        `/colony/use-cases/${encodeURIComponent(props.record.c_pb_id)}/condition-table`,
        payload
      )
    }
    await loadRules()
    success.value = 'Condition Table rule saved.'
    resetForm()
    emit('saved')
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Condition Table rule could not be saved.'
  } finally {
    saving.value = false
  }
}

async function deleteRule(rule) {
  if (!window.confirm(`Delete transition rule ${rule.c_title || rule.c_condition_id}?`)) return
  saving.value = true
  error.value = ''
  success.value = ''
  try {
    await axios.delete(
      `/colony/use-cases/${encodeURIComponent(props.record.c_pb_id)}/condition-table/${encodeURIComponent(rule.c_condition_id)}`,
      { params: { page_key: props.pageKey } }
    )
    await loadRules()
    if (editingId.value === rule.c_condition_id) resetForm()
    success.value = 'Condition Table rule deleted.'
    emit('saved')
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Condition Table rule could not be deleted.'
  } finally {
    saving.value = false
  }
}

function requestClose() {
  emit('close')
}

onMounted(reload)
</script>

<style scoped>
.condition-input {
  width: 100%;
  border: 1px solid var(--pulsar-level-border);
  border-radius: 0.5rem;
  background: var(--pulsar-level-surface);
  color: var(--pulsar-level-text);
  padding: 0.5rem 0.75rem;
  font-size: 0.75rem;
  outline: none;
}
.condition-input:focus {
  border-color: var(--pulsar-level-accent);
}
.condition-input:disabled {
  cursor: not-allowed;
  opacity: 0.6;
}
</style>
