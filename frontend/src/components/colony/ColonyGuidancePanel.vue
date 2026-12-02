<!--
 File: Pulsar/frontend/src/components/colony/ColonyGuidancePanel.vue
 Description: Developer selection panel for authoritative Colony guidance
 Last Modified: 2026-12-02 (Asia/Baku)
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <section class="mb-3 rounded-xl border border-border bg-panel p-3" dir="auto">
    <header class="mb-2 flex items-center justify-between gap-2">
      <h2 class="text-sm font-semibold">Colony Development Guidance</h2>
      <button
        type="button"
        class="rounded-md border border-border px-3 py-1.5 text-xs disabled:opacity-50"
        :disabled="loading || executing"
        @click="loadGuidance"
      >
        Refresh
      </button>
    </header>

    <p v-if="loading" class="text-sm text-muted" role="status">Evaluating Colony guidance...</p>
    <p v-else-if="error" class="text-sm text-red-600" role="alert">{{ error }}</p>

    <template v-else-if="guidance">
      <p v-for="(line, index) in guidance.guidance || []" :key="index" class="mb-1 text-sm text-muted">
        {{ line }}
      </p>

      <div
        v-for="action in guidance.recommended_actions || []"
        :key="action.action_code"
        class="mt-3 rounded-lg border border-border p-3"
      >
        <div class="text-sm font-medium">{{ action.label || action.action_code }}</div>
        <div class="mt-1 text-xs text-muted">
          Table 1 · Row {{ action.rule_row_no }}
          <span v-if="action.work_product"> · {{ action.work_product }}</span>
        </div>
        <button
          type="button"
          class="mt-3 rounded-md bg-primary px-3 py-2 text-sm text-white disabled:opacity-50"
          :disabled="executing"
          @click="selectAction(action)"
        >
          {{ executing ? 'Processing...' : 'Select and execute' }}
        </button>
      </div>

      <p v-if="!(guidance.recommended_actions || []).length" class="mt-2 text-xs text-muted">
        No actionable option is currently proposed by the Colony guidance function.
      </p>

      <p v-if="result" class="mt-3 rounded-lg border border-border p-3 text-sm" role="status">
        {{ result.result?.message || result.status }}
      </p>
    </template>
  </section>
</template>

<script setup>
import { onMounted, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'

const props = defineProps({
  projectId: { type: [Number, String], required: true }
})

const emit = defineEmits(['completed'])
const guidance = ref(null)
const loading = ref(false)
const executing = ref(false)
const error = ref(null)
const result = ref(null)

async function loadGuidance() {
  const projectId = Number(props.projectId)
  if (!Number.isInteger(projectId) || projectId < 1) return

  loading.value = true
  error.value = null
  result.value = null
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

async function selectAction(action) {
  if (!action?.action_code || executing.value) return
  const confirmed = window.confirm(
    `Execute the selected Colony action: ${action.label || action.action_code}?`
  )
  if (!confirmed) return

  executing.value = true
  error.value = null
  result.value = null
  try {
    const response = await axios.post(
      `/colony/projects/${Number(props.projectId)}/development-options/select`,
      { action_code: action.action_code }
    )
    result.value = response.data
    await loadGuidance()
    emit('completed', response.data)
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Colony action failed.'
  } finally {
    executing.value = false
  }
}

watch(() => props.projectId, loadGuidance)
onMounted(loadGuidance)
</script>
