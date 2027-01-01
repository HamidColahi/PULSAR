<!--
 File: frontend/src/pages/translation_dictionary_manager_page.vue
 Description: Authorized multilingual dictionary management workspace
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <main class="mx-auto w-full max-w-7xl space-y-4 p-4 sm:p-6" :dir="isRtl ? 'rtl' : 'ltr'">
    <header class="flex flex-wrap items-end justify-between gap-3">
      <div>
        <p class="text-[10px] font-bold uppercase tracking-[0.2em] text-primary">PULSAR · LCMS</p>
        <h1 class="mt-1 text-xl font-bold text-label">{{ labels.title }}</h1>
        <p class="mt-1 text-xs text-muted">{{ labels.subtitle }}</p>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <button type="button" class="inline-flex h-10 w-10 items-center justify-center rounded-xl border transition disabled:cursor-not-allowed disabled:opacity-50" :class="maintainingTranslations ? 'border-rose-500/50 text-rose-600 hover:bg-rose-500/10' : 'border-violet-500/40 text-violet-600 hover:bg-violet-500/10'" :disabled="syncingLabels || (!maintainingTranslations && !selectedTargetLanguages.length)" :title="maintainingTranslations ? labels.paliStop : labels.paliMaintenance" :aria-label="maintainingTranslations ? labels.paliStop : labels.paliMaintenance" @click="maintainingTranslations ? stopPali() : maintainTranslations()">
          <svg v-if="!maintainingTranslations" viewBox="0 0 24 24" class="h-5 w-5" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <path d="m12 3 1.7 5.3L19 10l-5.3 1.7L12 17l-1.7-5.3L5 10l5.3-1.7L12 3Z"/>
            <path d="m19 16 .8 2.2L22 19l-2.2.8L19 22l-.8-2.2L16 19l2.2-.8L19 16Z"/>
          </svg>
          <svg v-else viewBox="0 0 24 24" class="h-5 w-5" fill="currentColor" aria-hidden="true"><rect x="6" y="6" width="12" height="12" rx="2"/></svg>
        </button>
        <button type="button" class="inline-flex h-10 w-10 items-center justify-center rounded-xl border border-primary/40 text-primary transition hover:bg-primary/10 disabled:cursor-not-allowed disabled:opacity-50" :disabled="syncingLabels || maintainingTranslations" :title="labels.synchronizeDictionary" :aria-label="labels.synchronizeDictionary" @click="synchronizeDictionary">
          <svg v-if="!syncingLabels" viewBox="0 0 24 24" class="h-5 w-5" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <path d="M20 7v5h-5M4 17v-5h5"/>
            <path d="M5.6 9A7 7 0 0 1 18 6l2 1M4 17l2-1a7 7 0 0 0 12.4-3"/>
          </svg>
          <svg v-else viewBox="0 0 24 24" class="h-5 w-5 animate-spin" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.64 5.64l2.12 2.12M16.24 16.24l2.12 2.12M18.36 5.64l-2.12 2.12M7.76 16.24l-2.12 2.12"/>
          </svg>
        </button>
        <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:border-primary" @click="router.push('/dashboard')">← {{ labels.dashboard }}</button>
        <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:border-primary" :disabled="loading" @click="loadEntries">{{ labels.refresh }}</button>
      </div>
    </header>

    <section v-if="syncingLabels || syncProgress" class="space-y-2 rounded-xl border border-primary/20 bg-primary/5 p-4" role="status" aria-live="polite">
      <div class="flex items-center justify-between gap-3">
        <span class="text-xs font-semibold text-label">{{ syncProgress?.message || labels.preparingDictionary }}</span>
        <span class="text-xs font-bold tabular-nums text-primary">{{ syncProgress?.percent ?? 0 }}%</span>
      </div>
      <div class="h-2 overflow-hidden rounded-full bg-border">
        <div class="h-full rounded-full bg-primary transition-[width] duration-300" :style="{ width: (syncProgress?.percent ?? 0) + '%' }"></div>
      </div>
      <div class="flex items-center justify-between text-[10px] text-muted">
        <span>{{ syncProgress?.current_object || syncProgress?.phase || labels.preparingDictionary }}</span>
        <span v-if="syncProgress?.total">{{ syncProgress.completed }} / {{ syncProgress.total }}</span>
      </div>
    </section>
    <section class="rounded-xl border border-border bg-panel/70 px-4 py-3">
      <div class="mb-2 flex flex-wrap items-center justify-between gap-2">
        <div><h2 class="text-xs font-semibold text-label">{{ labels.paliTargetSelection }}</h2><p class="mt-0.5 text-[10px] text-muted">{{ labels.paliTargetHint }}</p></div>
        <div class="flex gap-2 text-[10px]">
          <button type="button" class="text-primary hover:underline" :disabled="maintainingTranslations || !targetLanguages.length" @click="selectedTargetLanguages = targetLanguages.map(item => item.language_code)">{{ labels.paliSelectAll }}</button>
          <button type="button" class="text-muted hover:underline" :disabled="maintainingTranslations" @click="selectedTargetLanguages = []">{{ labels.paliClear }}</button>
        </div>
      </div>
      <div v-if="!targetLanguages.length" class="text-[11px] text-muted">{{ labels.paliNoTargets }}</div>
      <div v-else class="flex flex-wrap gap-2">
        <label v-for="item in targetLanguages" :key="item.language_code" class="inline-flex cursor-pointer items-center gap-2 rounded-lg border px-3 py-2 text-xs transition" :class="selectedTargetLanguages.includes(item.language_code) ? 'border-violet-500/50 bg-violet-500/10 text-violet-700' : 'border-border text-muted hover:border-violet-500/30'">
          <input v-model="selectedTargetLanguages" type="checkbox" :value="item.language_code" :disabled="maintainingTranslations" class="accent-violet-600" />
          <span class="font-semibold">{{ item.native_name || item.language_name }}</span><span class="text-[10px] opacity-70">{{ item.language_code }}</span>
        </label>
      </div>
    </section>
    <section class="rounded-xl border border-violet-500/20 bg-panel/70 px-4 py-3">
      <h2 class="mb-1 text-xs font-semibold text-label">{{ labels.paliProcessingMode }}</h2>
      <p class="mb-3 text-[10px] text-muted">{{ labels.paliProcessingHint }}</p>
      <div class="flex flex-col gap-2 sm:flex-row">
        <label class="flex cursor-pointer items-start gap-2 rounded-lg border px-3 py-2 text-xs transition"
          :class="paliProcessingMode === 'missing_only' ? 'border-violet-500/50 bg-violet-500/10 text-violet-700' : 'border-border text-muted'"
        >
          <input v-model="paliProcessingMode" type="radio" value="missing_only" :disabled="maintainingTranslations" class="mt-0.5 accent-violet-600" />
          <span><strong class="block">{{ labels.paliMissingOnly }}</strong><span class="mt-0.5 block text-[10px] opacity-80">{{ labels.paliMissingOnlyHint }}</span></span>
        </label>
        <label class="flex cursor-pointer items-start gap-2 rounded-lg border px-3 py-2 text-xs transition"
          :class="paliProcessingMode === 'review_all' ? 'border-violet-500/50 bg-violet-500/10 text-violet-700' : 'border-border text-muted'"
        >
          <input v-model="paliProcessingMode" type="radio" value="review_all" :disabled="maintainingTranslations" class="mt-0.5 accent-violet-600" />
          <span><strong class="block">{{ labels.paliReviewAll }}</strong><span class="mt-0.5 block text-[10px] opacity-80">{{ labels.paliReviewAllHint }}</span></span>
        </label>
      </div>
    </section>
    <section v-if="maintainingTranslations || aiProgress" class="space-y-2 rounded-xl border border-violet-500/20 bg-violet-500/5 p-4" role="status" aria-live="polite">
      <div class="flex items-center justify-between gap-3">
        <span class="text-xs font-semibold text-label">{{ aiProgress?.message || labels.paliPreparing }}</span>
        <span class="text-xs font-bold tabular-nums text-violet-600">{{ aiProgress?.percent ?? 0 }}%</span>
      </div>
      <div class="h-2 overflow-hidden rounded-full bg-border"><div class="h-full rounded-full bg-violet-500 transition-[width] duration-300" :style="{ width: (aiProgress?.percent ?? 0) + '%' }"></div></div>
      <div class="flex flex-wrap items-center justify-between gap-2 text-[10px] text-muted">
        <span>{{ aiProgress?.current_language || aiProgress?.phase || labels.paliPreparing }} · {{ labels.paliElapsed }}: {{ formatDuration(aiProgress?.elapsed_seconds) }}</span>
        <span v-if="aiProgress?.total">{{ aiProgress.completed }} / {{ aiProgress.total }} · {{ labels.paliRemaining }}: {{ formatDuration(aiProgress?.eta_seconds) }}</span>
      </div>
      <div class="grid grid-cols-2 gap-3">
        <div v-for="metric in [{ key: 'cpu', label: labels.paliHostCpu, value: systemMetrics?.host_cpu_percent }, { key: 'ram', label: labels.paliHostMemory, value: systemMetrics?.host_memory_percent }]" :key="metric.key" class="rounded-lg border border-border/70 bg-panel px-3 py-2">
          <div class="mb-1.5 flex items-center justify-between gap-2"><span class="text-[10px] font-medium text-muted">{{ metric.label }}</span><span class="text-xs font-semibold tabular-nums text-label">{{ metric.value == null ? '—' : Math.round(metric.value) + '%' }}</span></div>
          <div class="h-1.5 overflow-hidden rounded-full bg-border/70"><div class="h-full rounded-full transition-[width] duration-500" :class="Number(metric.value) >= 85 ? 'bg-rose-500' : Number(metric.value) >= 70 ? 'bg-amber-400' : 'bg-emerald-500'" :style="{ width: Math.min(100, Math.max(0, Number(metric.value) || 0)) + '%' }"></div></div>
        </div>
      </div>
      <div class="flex flex-wrap gap-x-4 gap-y-1 border-t border-border/60 pt-2 text-[10px] text-muted">
        <span>{{ labels.paliAvailableMemory }}: <strong class="font-semibold text-label">{{ systemMetrics?.host_memory_available_mb ?? '—' }} MB</strong></span>
        <span>{{ labels.paliBackendCpu }}: <strong class="font-semibold text-label">{{ systemMetrics?.backend_cpu_percent ?? '—' }}%</strong></span>
        <span>{{ labels.paliBackendMemory }}: <strong class="font-semibold text-label">{{ systemMetrics?.backend_memory_mb ?? '—' }} MB</strong></span>
        <span>{{ labels.paliOllamaCpu }}: <strong class="font-semibold text-label">{{ systemMetrics?.ollama_cpu_percent ?? '—' }}%</strong></span>
        <span>{{ labels.paliOllamaMemory }}: <strong class="font-semibold text-label">{{ systemMetrics?.ollama_memory_mb ?? '—' }} MB</strong></span>
      </div>
    </section>
    <section v-if="aiReport || paliSuggestions.length" class="space-y-3 rounded-xl border border-violet-500/20 bg-violet-500/5 p-4" aria-live="polite">
      <div class="flex items-center justify-between gap-3">
        <h2 class="text-sm font-semibold text-label">{{ labels.paliReport }}</h2>
        <button type="button" class="inline-flex h-7 w-7 items-center justify-center rounded-md text-muted hover:bg-panel" :aria-label="labels.closeReport" @click="aiReport = null">×</button>
      </div>
      <div v-if="aiReport" class="grid grid-cols-2 gap-2 sm:grid-cols-4">
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-label">{{ aiReport.source_items }}</div><div class="text-[10px] text-muted">{{ labels.paliSourceItems }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-emerald-600">{{ aiReport.inserted }}</div><div class="text-[10px] text-muted">{{ labels.paliInserted }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-violet-600">{{ aiReport.ai_updated }}</div><div class="text-[10px] text-muted">{{ labels.paliUpdated }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-amber-600">{{ aiReport.suggestions }}</div><div class="text-[10px] text-muted">{{ labels.paliSuggestions }}</div></div>
      </div>
      <p v-if="aiReport" class="text-[10px] text-muted">{{ labels.paliRunMode }}: {{ aiReport.processing_mode === 'review_all' ? labels.paliReviewAll : labels.paliMissingOnly }} · {{ aiReport.translation_pairs }} {{ labels.paliPairs }} · {{ labels.paliTargets }}: {{ aiReport.target_language_codes?.join(', ') }}</p>
      <p v-if="aiReport" class="text-[10px] text-muted">{{ labels.paliSafety }}</p>
      <div v-if="paliSuggestions.length" class="space-y-2">
        <h3 class="text-xs font-semibold text-label">{{ labels.paliPendingSuggestions }} ({{ paliSuggestions.length }})</h3>
        <article v-for="suggestion in paliSuggestions" :key="suggestion.suggestion_id" class="space-y-2 rounded-lg border border-border bg-panel p-3 text-xs">
          <div class="flex flex-wrap items-center justify-between gap-2"><strong class="text-label">{{ suggestion.item_code }}</strong><span class="text-muted">{{ suggestion.language_code }} · {{ suggestion.confidence ?? '—' }}</span></div>
          <div><span class="font-semibold text-muted">{{ labels.paliCurrent }}:</span><p class="mt-1 whitespace-pre-wrap text-label">{{ suggestion.current_text }}</p></div>
          <div><span class="font-semibold text-violet-600">{{ labels.paliProposed }}:</span><p class="mt-1 whitespace-pre-wrap text-label">{{ suggestion.proposed_text }}</p></div>
          <p v-if="suggestion.reason" class="text-muted">{{ labels.paliReason }}: {{ suggestion.reason }}</p>
          <div class="flex justify-end gap-2">
            <button type="button" class="rounded-md border border-border px-3 py-1.5 text-muted hover:text-label" @click="decidePaliSuggestion(suggestion, 'REJECT')">{{ labels.paliReject }}</button>
            <button type="button" class="rounded-md bg-violet-600 px-3 py-1.5 font-semibold text-white hover:opacity-90" @click="decidePaliSuggestion(suggestion, 'APPLY')">{{ labels.paliApply }}</button>
          </div>
        </article>
      </div>
      <div v-if="aiReport?.errors?.length" class="space-y-1 text-xs text-rose-600">
        <p class="font-semibold">{{ aiReport.errors.length }} {{ labels.paliBatchErrors }}</p>
        <p v-for="(item, index) in aiReport.errors" :key="index">{{ item.language_code }} · {{ item.message }}</p>
      </div>
    </section>
    <div v-if="error" class="rounded-xl border border-rose-500/30 bg-rose-500/5 px-3 py-2 text-xs text-rose-600" role="alert">{{ error }}</div>
    <div v-if="notice" class="rounded-xl border border-emerald-500/30 bg-emerald-500/5 px-3 py-2 text-xs text-emerald-700" role="status">{{ notice }}</div>

    <section v-if="syncReport" class="space-y-3 rounded-xl border border-primary/20 bg-primary/5 p-4" aria-live="polite">
      <div class="flex items-center justify-between gap-3">
        <div class="flex min-w-0 items-center gap-3">
          <h2 class="text-sm font-semibold text-label">{{ labels.syncReport }}</h2>
          <span class="text-[10px] text-muted">{{ syncReport.scanned_files }} {{ labels.sourceFilesScanned }}</span>
        </div>
        <button type="button" class="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-muted hover:bg-panel hover:text-label focus:outline-none focus:ring-2 focus:ring-primary" title="Close scan report" aria-label="Close scan report" @click="syncReport = null">×</button>
      </div>
      <div class="grid grid-cols-2 gap-2 sm:grid-cols-5">
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-label">{{ syncReport.discovered_labels }}</div><div class="text-[10px] text-muted">{{ labels.discoveredLabels }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-emerald-600">{{ syncReport.inserted }}</div><div class="text-[10px] text-muted">{{ labels.insertedLabels }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-label">{{ syncReport.already_registered }}</div><div class="text-[10px] text-muted">{{ labels.alreadyRegistered }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-amber-600">{{ syncReport.conflicts.length }}</div><div class="text-[10px] text-muted">{{ labels.conflictingLabels }}</div></div>
        <div class="rounded-lg border border-border bg-panel p-3"><div class="text-lg font-bold text-label">{{ syncReport.database_objects }}</div><div class="text-[10px] text-muted">Database tables</div></div>
      </div>
      <div v-if="syncReport.conflicts.length" class="space-y-2">
        <p class="text-xs font-semibold text-amber-700">{{ labels.conflictDetails }}</p>
        <div v-for="conflict in syncReport.conflicts" :key="conflict.item_code" class="rounded-lg border border-amber-500/20 bg-panel p-3 text-xs">
          <div class="font-semibold text-label">{{ conflict.item_code }}</div>
          <div v-for="value in conflict.english_values" :key="value" class="mt-1 text-muted">{{ value }}</div>
        </div>
      </div>
      <p class="text-[10px] text-muted">{{ labels.syncPolicy }}</p>
      <p v-if="syncReport.errors.length" class="text-xs font-semibold text-rose-600">{{ syncReport.errors.length }} database objects could not be synchronized.</p>
      <p class="text-[10px] text-muted">Existing translations are preserved. Page/function titles and PostgreSQL views are outside this synchronization pass and require their dedicated source integration.</p>
    </section>

    <section class="grid gap-3 rounded-2xl border border-border bg-panel p-4 md:grid-cols-[minmax(0,1fr)_180px_180px_auto]">
      <input v-model="search" type="search" class="rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label" :placeholder="labels.search" @keydown.enter="loadEntries" />
      <select v-model="languageFilter" class="rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label">
        <option value="">{{ labels.allLanguages }}</option>
        <option v-for="code in languages" :key="code" :value="code">{{ code }}</option>
      </select>
      <select v-model="contextFilter" class="rounded-lg border border-border bg-panel px-3 py-2 text-sm text-label">
        <option value="">{{ labels.allContexts }}</option>
        <option v-for="value in contexts" :key="value" :value="value">{{ value }}</option>
      </select>
      <button class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white hover:opacity-90" @click="loadEntries">{{ labels.searchAction }}</button>
    </section>

    <section class="grid gap-4 xl:grid-cols-[minmax(0,1.3fr)_minmax(320px,.7fr)]">
      <div class="overflow-hidden rounded-2xl border border-border bg-panel">
        <div class="flex items-center justify-between border-b border-border px-4 py-3">
          <h2 class="text-sm font-semibold text-label">{{ labels.entries }}</h2>
          <span class="text-[10px] text-muted">{{ entries.length }} / {{ totalEntries }} {{ labels.entries }}</span>
        </div>
        <div v-if="loading" class="p-8 text-center text-xs text-muted">{{ labels.loading }}</div>
        <div v-else-if="!entries.length" class="p-8 text-center text-xs text-muted">{{ labels.empty }}</div>
        <div v-else class="max-h-[65vh] overflow-auto">
          <table class="w-full text-start text-xs">
            <thead class="sticky top-0 bg-panel text-muted"><tr><th class="p-3 text-start">{{ labels.key }}</th><th class="p-3 text-start">{{ labels.language }}</th><th class="p-3 text-start">{{ labels.context }}</th><th class="p-3 text-start">{{ labels.actions }}</th></tr></thead>
            <tbody>
              <tr v-for="entry in entries" :key="entry.id" class="border-t border-border hover:bg-primary/5">
                <td class="max-w-[260px] p-3"><div class="truncate font-semibold text-label" :title="entry.item_code">{{ entry.item_code }}</div><div class="mt-1 max-w-[300px] truncate text-muted">{{ entry.translated_text }}</div></td>
                <td class="p-3 text-label">{{ entry.language_code }}</td>
                <td class="p-3 text-muted">{{ entry.context_type || '—' }}</td>
                <td class="whitespace-nowrap p-3"><button class="text-primary hover:underline" @click="editEntry(entry)">{{ labels.edit }}</button><button class="ms-3 text-rose-600 hover:underline" @click="removeEntry(entry)">{{ labels.delete }}</button></td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <form class="space-y-3 rounded-2xl border border-border bg-panel p-4" @submit.prevent="saveEntry">
        <div class="flex items-center justify-between"><h2 class="text-sm font-semibold text-label">{{ editingId ? labels.editEntry : labels.newEntry }}</h2><button v-if="editingId" type="button" class="text-xs text-primary" @click="resetForm">{{ labels.newEntry }}</button></div>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.key }}</span><input v-model.trim="form.item_code" required maxlength="255" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.language }}</span><select v-model="form.language_code" required class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label"><option value="">{{ labels.selectLanguage }}</option><option v-for="code in languages" :key="code" :value="code">{{ code }}</option></select></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.context }}</span><input v-model.trim="form.context_type" maxlength="50" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" placeholder="UI_LABEL / FIELD_GUIDANCE / MESSAGE" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.owner }}</span><input v-model.trim="form.owner_column_table" maxlength="50" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.form }}</span><input v-model.trim="form.form_name" maxlength="100" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <label class="block space-y-1"><span class="text-xs text-muted">{{ labels.content }}</span><textarea v-model="form.translated_text" required maxlength="100000" rows="11" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" /></label>
        <button type="submit" class="w-full rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white disabled:opacity-50" :disabled="saving">{{ saving ? labels.saving : labels.save }}</button>
      </form>
    </section>
    <p class="text-[10px] text-muted">{{ labels.note }}</p>
  </main>
</template>

<script setup>
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import axios from '@/utils/axiosInstance'
import { language, languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import { getAuthToken } from '@/utils/authToken'

const router = useRouter()
const { translate } = useTranslation()
const isRtl = computed(() => languageMeta.value?.is_rtl === true)
const entries = ref([])
const totalEntries = ref(0)
const languages = ref([])
const targetLanguages = ref([])
const selectedTargetLanguages = ref([])
const paliProcessingMode = ref('missing_only')
const search = ref('')
const languageFilter = ref('')
const contextFilter = ref('')
const loading = ref(false)
const saving = ref(false)
const syncingLabels = ref(false)
const maintainingTranslations = ref(false)
const paliTaskId = ref('')
const systemMetrics = ref(null)
let metricsTimer = null
const aiProgress = ref(null)
const aiReport = ref(null)
const paliSuggestions = ref([])
const syncProgress = ref(null)
const syncReport = ref(null)
const error = ref('')
const notice = ref('')
const editingId = ref(null)
const contexts = computed(() => [...new Set(entries.value.map(item => item.context_type).filter(Boolean))].sort())
const form = reactive({ item_code: '', language_code: '', translated_text: '', context_type: '', owner_column_table: '', form_name: '' })
const defaults = {
  title: 'Language & Content Dictionary', subtitle: 'Manage localized content with explicit semantic context.',
  refresh: 'Refresh', dashboard: 'Back to dashboard', search: 'Search keys, text or form...', allLanguages: 'All languages', allContexts: 'All contexts',
  searchAction: 'Search', entries: 'Dictionary entries', loaded: 'loaded', loading: 'Loading...', empty: 'No dictionary entries found.',
  key: 'Content key', language: 'Language', context: 'Content type', actions: 'Actions', edit: 'Edit', delete: 'Delete',
  editEntry: 'Edit entry', newEntry: 'New entry', selectLanguage: 'Select language', owner: 'Owner table', form: 'Form / component',
  content: 'Localized content', save: 'Save entry', saving: 'Saving...', note: 'Runtime lookup remains a direct item_code + language_code lookup. AI translation is an authoring-time operation and never runs during page rendering.',
  saved: 'Dictionary entry saved.', deleted: 'Dictionary entry deleted.', confirmDelete: 'Delete this language-specific entry?',
  synchronizeDictionary: 'Synchronize dictionary', preparingDictionary: 'Preparing dictionary synchronization...', syncIndependentLabels: 'Synchronize dictionary', scanningLabels: 'Synchronizing...', syncReport: 'Dictionary synchronization',
  sourceFilesScanned: 'source files scanned', discoveredLabels: 'Discovered labels', insertedLabels: 'New English entries',
  alreadyRegistered: 'Already registered', conflictingLabels: 'Conflicts', conflictDetails: 'Conflicting English source text needs review.',
  syncPolicy: 'Only missing English LABEL entries are inserted. Existing translations are never overwritten.',
  syncComplete: 'Dictionary synchronization finished.',
  paliMaintenance: 'Pali: complete and review selected target languages',
  paliTargetSelection: 'Pali target languages',
  paliTargetHint: 'Select only the languages that Pali should process in this run.',
  paliProcessingMode: 'Pali processing scope',
  paliRunMode: 'Run mode',
  paliProcessingHint: 'Choose how much translation work Pali should perform for the selected languages.',
  paliMissingOnly: 'Translate missing entries only',
  paliMissingOnlyHint: 'Default and recommended: only English items without an existing translation in the selected language are sent to AI.',
  paliReviewAll: 'Review all translations',
  paliReviewAllHint: 'Send every English item for quality review. Use during off-peak hours.',
  paliSelectAll: 'Select all',
  paliClear: 'Clear',
  paliNoTargets: 'No active non-English target languages are available.',
  paliStop: 'Stop Pali safely', paliElapsed: 'Elapsed', paliRemaining: 'Estimated remaining',
  paliHostCpu: 'Host CPU', paliHostMemory: 'Host RAM', paliAvailableMemory: 'Available RAM',
  paliBackendCpu: 'Backend CPU', paliBackendMemory: 'Backend RAM', paliOllamaCpu: 'Ollama CPU', paliOllamaMemory: 'Ollama RAM',
  paliPreparing: 'Pali is preparing multilingual translation maintenance...',
  paliReport: 'Pali translation maintenance report',
  paliSourceItems: 'English source items',
  paliInserted: 'New translations',
  paliUpdated: 'AI-managed corrections',
  paliSuggestions: 'Review suggestions',
  paliPairs: 'Translation pairs',
  paliTargets: 'Active target languages',
  paliSafety: 'Existing human-managed translations are never overwritten. Pali-generated corrections for these entries are stored as review suggestions. Runtime lookup never calls AI.',
  paliBatchErrors: 'translation batches need attention',
  closeReport: 'Close report',
  paliPendingSuggestions: 'Pending translation corrections',
  paliCurrent: 'Current',
  paliProposed: 'Pali proposal',
  paliReason: 'Reason',
  paliApply: 'Apply',
  paliReject: 'Reject'
}
const labels = reactive({ ...defaults })
async function loadLabels() {
  for (const key of Object.keys(defaults)) {
    const value = await translate('dictionary.' + key, language.value)
    if (value && value !== 'dictionary.' + key) labels[key] = value
  }
}
function errorMessage(err, fallback) {
  const detail = err?.response?.data?.detail
  if (typeof detail === 'string' && detail.trim()) return detail
  if (detail && typeof detail === 'object') return detail.message || JSON.stringify(detail)
  return err?.message || fallback
}

async function loadEntries() {
  loading.value = true
  error.value = ''
  try {
    const result = await axios.get('/utils/dictionary', {
      params: {
        search: search.value,
        language_code: languageFilter.value || undefined,
        context_type: contextFilter.value || undefined,
        limit: 250
      }
    })
    entries.value = Array.isArray(result.data) ? result.data : []
    try {
      const countResult = await axios.get('/utils/dictionary/count', {
        params: {
          search: search.value,
          language_code: languageFilter.value || undefined,
          context_type: contextFilter.value || undefined
        }
      })
      totalEntries.value = Number(countResult.data?.total ?? entries.value.length)
    } catch (countErr) {
      totalEntries.value = entries.value.length
      error.value = errorMessage(countErr, 'The total dictionary entry count could not be loaded.')
    }
  } catch (err) {
    entries.value = []
    totalEntries.value = 0
    error.value = errorMessage(err, 'Dictionary entries could not be loaded.')
  }

  // Language options are auxiliary; their failure must not hide successfully loaded entries.
  try {
    const langResult = await axios.get('/utils/dictionary/languages')
    languages.value = Array.isArray(langResult.data) ? langResult.data : []
    const targetResult = await axios.get('/utils/dictionary/target-languages')
    targetLanguages.value = Array.isArray(targetResult.data) ? targetResult.data : []
    const availableTargets = new Set(targetLanguages.value.map(item => item.language_code))
    selectedTargetLanguages.value = selectedTargetLanguages.value.filter(code => availableTargets.has(code))
    if (!form.language_code && languages.value.length) {
      form.language_code = languages.value.includes(language.value) ? language.value : languages.value[0]
    }
  } catch (err) {
    if (!error.value) error.value = errorMessage(err, 'Dictionary language options could not be loaded.')
  } finally {
    loading.value = false
  }
}
async function synchronizeDictionary() {
  if (syncingLabels.value) return
  syncingLabels.value = true
  syncProgress.value = { percent: 0, phase: 'preparing', message: labels.preparingDictionary, completed: 0, total: 0 }
  error.value = ''
  notice.value = ''
  syncReport.value = null
  try {
    const token = getAuthToken()
    const response = await fetch(new URL('utils/dictionary/synchronize', axios.defaults.baseURL || 'http://localhost:8000/'), {
      method: 'POST',
      headers: {
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
        Accept: 'application/x-ndjson'
      }
    })
    if (!response.ok || !response.body) {
      let detail = 'Dictionary synchronization could not be started.'
      try {
        const payload = await response.json()
        detail = payload.detail || detail
      } catch (_) {}
      throw new Error(detail)
    }

    const reader = response.body.getReader()
    const decoder = new TextDecoder()
    let buffer = ''
    let finalEvent = null
    while (true) {
      const { value, done } = await reader.read()
      buffer += decoder.decode(value || new Uint8Array(), { stream: !done })
      const lines = buffer.split('\n')
      buffer = lines.pop() || ''
      for (const line of lines) {
        if (!line.trim()) continue
        const event = JSON.parse(line)
        syncProgress.value = event
        if (['completed', 'completed_with_errors', 'failed', 'cancelled'].includes(event.status)) finalEvent = event
      }
      if (done) break
    }
    if (buffer.trim()) {
      finalEvent = JSON.parse(buffer)
      syncProgress.value = finalEvent
    }
    if (!finalEvent || finalEvent.status === 'failed') {
      throw new Error(finalEvent?.error || finalEvent?.message || 'Dictionary synchronization failed.')
    }
    const source = finalEvent.summary?.source_labels || {}
    syncReport.value = {
      scanned_files: source.scanned_files || 0,
      discovered_labels: source.discovered_labels || 0,
      inserted: finalEvent.summary?.inserted || 0,
      already_registered: source.already_registered || 0,
      conflicts: source.conflicts || [],
      database_objects: finalEvent.summary?.database_objects || 0,
      unchanged: finalEvent.summary?.unchanged || 0,
      skipped: finalEvent.summary?.skipped || 0,
      errors: finalEvent.summary?.errors || []
    }
    notice.value = finalEvent.status === 'completed_with_errors'
      ? 'Dictionary synchronization finished with some errors. Review the report.'
      : (labels.syncComplete || 'Dictionary synchronization finished.')
    await loadEntries()
  } catch (err) {
    error.value = errorMessage(err, 'Dictionary synchronization failed.')
  } finally {
    syncingLabels.value = false
  }
}

async function loadPaliSuggestions() {
  try {
    const result = await axios.get('/utils/dictionary/ai-suggestions', { params: { limit: 250 } })
    paliSuggestions.value = Array.isArray(result.data) ? result.data : []
  } catch (err) {
    error.value = errorMessage(err, 'Pali translation suggestions could not be loaded.')
  }
}

async function decidePaliSuggestion(suggestion, action) {
  try {
    const result = await axios.post('/utils/dictionary/ai-suggestions/decision', {
      suggestion_id: suggestion.suggestion_id,
      item_code: suggestion.item_code,
      language_code: suggestion.language_code,
      action
    })
    if (result.data?.decision === 'STALE') {
      notice.value = 'The source or current translation changed. The suggestion was marked stale.'
    } else {
      notice.value = action === 'APPLY' ? 'Pali correction applied.' : 'Pali correction rejected.'
    }
    await loadPaliSuggestions()
    await loadEntries()
  } catch (err) {
    error.value = errorMessage(err, 'The Pali suggestion decision could not be saved.')
  }
}

async function maintainTranslations() {
  if (maintainingTranslations.value || syncingLabels.value) return
  if (!selectedTargetLanguages.value.length) { error.value = 'Select at least one target language before starting Pali.'; return }
  paliTaskId.value = globalThis.crypto?.randomUUID?.() || `pali-${Date.now()}-${Math.random().toString(16).slice(2)}`
  maintainingTranslations.value = true
  startSystemMetrics()
  aiProgress.value = { percent: 0, phase: 'preparing', message: labels.paliPreparing, completed: 0, total: 0 }
  aiReport.value = null
  error.value = ''
  notice.value = ''
  try {
    const token = getAuthToken()
    const requestUrl = new URL('utils/dictionary/maintain-translations', axios.defaults.baseURL || 'http://localhost:8000/')
    requestUrl.searchParams.set('task_id', paliTaskId.value)
    requestUrl.searchParams.set('processing_mode', paliProcessingMode.value)
    selectedTargetLanguages.value.forEach(code => requestUrl.searchParams.append('language_codes', code))
    const response = await fetch(requestUrl, {
      method: 'POST',
      headers: {
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
        Accept: 'application/x-ndjson'
      }
    })
    if (!response.ok || !response.body) {
      let detail = 'Pali translation maintenance could not be started.'
      try { const payload = await response.json(); detail = payload.detail || detail } catch (_) {}
      throw new Error(detail)
    }
    const reader = response.body.getReader()
    const decoder = new TextDecoder()
    let buffer = ''
    let finalEvent = null
    while (true) {
      const { value, done } = await reader.read()
      buffer += decoder.decode(value || new Uint8Array(), { stream: !done })
      const parts = buffer.split('\n')
      buffer = parts.pop() || ''
      for (const line of parts) {
        if (!line.trim()) continue
        const event = JSON.parse(line)
        aiProgress.value = event
        if (['completed', 'completed_with_errors', 'failed', 'cancelled'].includes(event.status)) finalEvent = event
      }
      if (done) break
    }
    if (buffer.trim()) {
      finalEvent = JSON.parse(buffer)
      aiProgress.value = finalEvent
    }
    if (!finalEvent || finalEvent.status === 'failed') {
      throw new Error(finalEvent?.message || finalEvent?.error || 'Pali translation maintenance failed.')
    }
    aiReport.value = finalEvent.summary || {}
    if (finalEvent.status === 'cancelled') notice.value = 'Pali stopped safely. Completed translations were preserved.'
    else notice.value = finalEvent.status === 'completed_with_errors'
      ? 'Pali finished with some batch errors. Review the report.'
      : 'Pali multilingual translation maintenance finished.'
    await loadEntries()
    await loadPaliSuggestions()
  } catch (err) {
    error.value = errorMessage(err, 'Pali translation maintenance failed.')
  } finally {
    maintainingTranslations.value = false
    paliTaskId.value = ''
    stopSystemMetrics()
  }
}

async function stopPali() {
  if (!maintainingTranslations.value || !paliTaskId.value) return
  try {
    const result = await axios.post('/utils/dictionary/maintain-translations/stop', null, { params: { task_id: paliTaskId.value } })
    notice.value = result.data?.accepted ? 'Pali stop requested. The current batch will finish first.' : 'Pali task is no longer active.'
  } catch (err) {
    error.value = errorMessage(err, 'Pali could not be stopped.')
  }
}

function formatDuration(value) {
  if (value === null || value === undefined || !Number.isFinite(Number(value))) return '—'
  const seconds = Math.max(0, Math.round(Number(value)))
  if (seconds < 60) return `${seconds}s`
  return `${Math.floor(seconds / 60)}m ${seconds % 60}s`
}

async function refreshSystemMetrics() {
  try {
    const result = await axios.get('/utils/dictionary/system-metrics')
    systemMetrics.value = result.data
  } catch (_) {
    systemMetrics.value = null
  }
}
function startSystemMetrics() {
  stopSystemMetrics()
  refreshSystemMetrics()
  metricsTimer = setInterval(refreshSystemMetrics, 5000)
}
function stopSystemMetrics() {
  if (metricsTimer) clearInterval(metricsTimer)
  metricsTimer = null
}

function editEntry(entry) {
  editingId.value = entry.id
  Object.assign(form, { item_code: entry.item_code, language_code: entry.language_code, translated_text: entry.translated_text, context_type: entry.context_type || '', owner_column_table: entry.owner_column_table || '', form_name: entry.form_name || '' })
}
function resetForm() {
  editingId.value = null
  Object.assign(form, { item_code: '', language_code: languages.value[0] || '', translated_text: '', context_type: '', owner_column_table: '', form_name: '' })
}
async function saveEntry() {
  saving.value = true; error.value = ''; notice.value = ''
  try {
    await axios.put('/utils/dictionary', { ...form })
    notice.value = labels.saved
    resetForm()
    await loadEntries()
  } catch (err) { error.value = errorMessage(err, 'Dictionary entry could not be saved.') }
  finally { saving.value = false }
}
async function removeEntry(entry) {
  if (!window.confirm(labels.confirmDelete)) return
  error.value = ''; notice.value = ''
  try {
    await axios.delete('/utils/dictionary/' + entry.id)
    notice.value = labels.deleted
    if (editingId.value === entry.id) resetForm()
    await loadEntries()
  } catch (err) { error.value = errorMessage(err, 'Dictionary entry could not be deleted.') }
}
watch(language, loadLabels)
onBeforeUnmount(stopSystemMetrics)
onMounted(async () => { await loadLabels(); await loadEntries(); await loadPaliSuggestions() })
</script>
