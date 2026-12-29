<!--
 File: frontend/src/components/colony/ColonyConditionTable.vue
 Description: Use Case-scoped Condition Table editor for Activity Diagram Classes.
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <Teleport to="body">
    <div
      class="fixed inset-0 z-[125] flex items-center justify-center bg-slate-950/65 p-2 backdrop-blur-sm sm:p-4"
      role="presentation"
      @click.self="requestClose"
    >
      <section
        class="flex max-h-[97vh] w-full max-w-7xl flex-col overflow-hidden rounded-2xl border border-slate-200 bg-slate-50 shadow-[0_24px_80px_-20px_rgba(15,23,42,0.55)] dark:border-slate-700 dark:bg-slate-950"
        role="dialog"
        aria-modal="true"
        aria-labelledby="condition-table-title"
        dir="ltr"
      >
        <header class="relative shrink-0 overflow-hidden border-b border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900">
          <div class="absolute inset-x-0 top-0 h-1 bg-gradient-to-r from-indigo-500 via-violet-500 to-cyan-500"></div>
          <div class="flex items-center justify-between gap-4 px-5 pb-4 pt-5 sm:px-6">
            <div class="flex min-w-0 items-center gap-3">
              <div class="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-indigo-50 text-indigo-600 ring-1 ring-indigo-100 dark:bg-indigo-500/15 dark:text-indigo-300 dark:ring-indigo-400/20">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-hidden="true">
                  <path stroke-linecap="round" stroke-linejoin="round" d="M5 5.5h14M5 12h14M5 18.5h14" />
                  <circle cx="8" cy="5.5" r="1.5" fill="currentColor" stroke="none" />
                  <circle cx="15" cy="12" r="1.5" fill="currentColor" stroke="none" />
                  <circle cx="10" cy="18.5" r="1.5" fill="currentColor" stroke="none" />
                </svg>
              </div>
              <div class="min-w-0">
                <div class="flex flex-wrap items-center gap-2">
                  <h2 id="condition-table-title" class="truncate text-base font-bold tracking-tight text-slate-900 dark:text-white">Condition Table</h2>
                  <span class="rounded-full bg-indigo-50 px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wider text-indigo-700 dark:bg-indigo-400/15 dark:text-indigo-300">Colony · Rules</span>
                </div>
                <p class="mt-1 truncate text-xs text-slate-500 dark:text-slate-400">
                  {{ record.c_pb_title || record.c_pb_code || 'Use Case' }}
                  <span class="mx-1 text-slate-300 dark:text-slate-600">/</span>
                  PB {{ record.c_pb_id }}
                </p>
              </div>
            </div>
            <button
              type="button"
              class="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 dark:hover:bg-slate-800 dark:hover:text-white"
              aria-label="Close Condition Table"
              @click="requestClose"
            >
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="h-5 w-5" aria-hidden="true">
                <path stroke-linecap="round" stroke-linejoin="round" d="m6 6 12 12M18 6 6 18" />
              </svg>
            </button>
          </div>
          <div class="flex flex-wrap items-center gap-2 border-t border-slate-100 bg-slate-50/80 px-5 py-2.5 text-[11px] text-slate-500 dark:border-slate-800 dark:bg-slate-950/70 dark:text-slate-400 sm:px-6">
            <span class="inline-flex items-center gap-1.5"><span class="h-2 w-2 rounded-full bg-indigo-500"></span>Define state transitions</span>
            <span class="text-slate-300 dark:text-slate-700">•</span>
            <span>Organize rules by Class and sequence</span>
          </div>
        </header>

        <div v-if="error" class="mx-4 mt-3 flex items-start gap-2 rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-xs text-rose-800 dark:border-rose-900/60 dark:bg-rose-950/30 dark:text-rose-200" role="alert">
          <span class="mt-0.5 font-bold">!</span><span>{{ error }}</span>
        </div>
        <div v-if="success" class="mx-4 mt-3 flex items-start gap-2 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-xs text-emerald-800 dark:border-emerald-900/60 dark:bg-emerald-950/30 dark:text-emerald-200" role="status">
          <span class="mt-0.5 font-bold">✓</span><span>{{ success }}</span>
        </div>

        <main class="grid min-h-0 flex-1 grid-cols-1 overflow-y-auto lg:grid-cols-[minmax(330px,0.82fr)_minmax(0,1.45fr)]">
          <!-- Rules navigator -->
          <section class="min-w-0 border-b border-slate-200 bg-slate-100/70 p-4 dark:border-slate-800 dark:bg-slate-900/50 sm:p-5 lg:border-b-0 lg:border-r">
            <div class="mb-4 flex items-center justify-between gap-3">
              <div>
                <div class="flex items-center gap-2">
                  <span class="flex h-7 w-7 items-center justify-center rounded-lg bg-indigo-100 text-indigo-700 dark:bg-indigo-400/15 dark:text-indigo-300">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4" aria-hidden="true">
                      <path stroke-linecap="round" stroke-linejoin="round" d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01" />
                    </svg>
                  </span>
                  <h3 class="text-sm font-bold text-slate-800 dark:text-slate-100">Transition Rules</h3>
                </div>
                <p class="ml-9 mt-1 text-[11px] text-slate-500 dark:text-slate-400">Existing rules for this Use Case</p>
              </div>
              <button
                type="button"
                class="inline-flex items-center gap-1.5 rounded-lg bg-indigo-600 px-3 py-2 text-[11px] font-semibold text-white shadow-sm shadow-indigo-600/20 transition hover:bg-indigo-700 disabled:cursor-not-allowed disabled:opacity-50"
                :disabled="loading || saving"
                @click="startNewRule"
              >
                <span class="text-base leading-none">+</span> New Rule
              </button>
            </div>

            <div class="mb-3 grid grid-cols-2 gap-2">
              <div class="rounded-xl border border-indigo-100 bg-white px-3 py-2.5 dark:border-indigo-400/20 dark:bg-slate-900">
                <div class="text-[10px] font-medium uppercase tracking-wider text-slate-400">Eligible Classes</div>
                <div class="mt-1 text-xl font-bold tabular-nums text-indigo-700 dark:text-indigo-300">{{ classes.length }}</div>
              </div>
              <div class="rounded-xl border border-violet-100 bg-white px-3 py-2.5 dark:border-violet-400/20 dark:bg-slate-900">
                <div class="text-[10px] font-medium uppercase tracking-wider text-slate-400">Defined Rules</div>
                <div class="mt-1 text-xl font-bold tabular-nums text-violet-700 dark:text-violet-300">{{ rules.length }}</div>
              </div>
            </div>

            <div v-if="loading" class="rounded-xl border border-slate-200 bg-white px-4 py-12 text-center dark:border-slate-800 dark:bg-slate-900">
              <div class="mx-auto h-6 w-6 animate-spin rounded-full border-2 border-indigo-200 border-t-indigo-600 dark:border-slate-700 dark:border-t-indigo-400"></div>
              <p class="mt-3 text-xs text-slate-500 dark:text-slate-400">Loading Condition Table…</p>
            </div>
            <div v-else-if="rules.length === 0" class="rounded-xl border border-dashed border-indigo-200 bg-white px-4 py-10 text-center dark:border-indigo-400/30 dark:bg-slate-900/70">
              <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-2xl bg-indigo-50 text-indigo-500 dark:bg-indigo-400/10 dark:text-indigo-300">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" class="h-6 w-6" aria-hidden="true">
                  <path stroke-linecap="round" stroke-linejoin="round" d="M5 5h14v14H5zM9 9h6M9 13h6M9 17h3" />
                </svg>
              </div>
              <p class="mt-3 text-sm font-semibold text-slate-800 dark:text-slate-100">No transition rules yet</p>
              <p class="mx-auto mt-1 max-w-xs text-[11px] leading-5 text-slate-500 dark:text-slate-400">Choose a Class used by this Use Case Activity Diagram and create its first transition rule.</p>
              <button type="button" class="mt-4 rounded-lg bg-indigo-600 px-3 py-2 text-[11px] font-semibold text-white hover:bg-indigo-700" @click="startNewRule">Create first rule</button>
            </div>
            <div v-else class="space-y-2.5">
              <article
                v-for="rule in rules"
                :key="rule.c_condition_id"
                class="group rounded-xl border p-3.5 transition duration-150"
                :class="editingId === rule.c_condition_id
                  ? 'border-indigo-400 bg-indigo-50/90 shadow-sm ring-2 ring-indigo-100 dark:border-indigo-400 dark:bg-indigo-500/10 dark:ring-indigo-500/10'
                  : 'border-slate-200 bg-white hover:border-indigo-200 hover:shadow-sm dark:border-slate-800 dark:bg-slate-900 dark:hover:border-indigo-500/40'"
              >
                <div class="flex items-start justify-between gap-2">
                  <div class="min-w-0">
                    <div class="flex items-center gap-2">
                      <span class="h-2 w-2 shrink-0 rounded-full" :class="editingId === rule.c_condition_id ? 'bg-indigo-500' : 'bg-slate-300 dark:bg-slate-600'"></span>
                      <div class="truncate text-xs font-bold text-slate-800 dark:text-slate-100">{{ rule.c_title || rule.c_model_name || rule.class_title || 'Condition' }}</div>
                    </div>
                    <div class="ml-4 mt-1 truncate text-[10px] text-slate-500 dark:text-slate-400">{{ rule.class_title || rule.c_model_name }} <span class="mx-1">·</span> Sequence {{ rule.c_sequence }}</div>
                  </div>
                  <div class="flex shrink-0 items-center gap-1 opacity-100 transition sm:opacity-70 sm:group-hover:opacity-100">
                    <button type="button" class="rounded-md border border-slate-200 px-2 py-1 text-[10px] font-medium text-slate-600 transition hover:border-indigo-300 hover:bg-indigo-50 hover:text-indigo-700 dark:border-slate-700 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:bg-indigo-500/10 dark:hover:text-indigo-300" @click="editRule(rule)">Edit</button>
                    <button type="button" class="rounded-md border border-rose-200 px-2 py-1 text-[10px] font-medium text-rose-600 transition hover:bg-rose-50 dark:border-rose-900/60 dark:text-rose-300 dark:hover:bg-rose-950/40" :disabled="saving" @click="deleteRule(rule)">Delete</button>
                  </div>
                </div>
                <div class="ml-4 mt-3 flex flex-wrap items-center gap-1.5 text-[10px]">
                  <span class="rounded-md border border-emerald-200 bg-emerald-50 px-2 py-1 font-mono font-semibold text-emerald-800 dark:border-emerald-800/60 dark:bg-emerald-950/40 dark:text-emerald-300">{{ stateLabel(rule.c_start_state) }}</span>
                  <svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.8" class="h-3.5 w-3.5 text-slate-400" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" d="M3 10h13m-4-4 4 4-4 4" /></svg>
                  <span class="rounded-md border border-sky-200 bg-sky-50 px-2 py-1 font-mono font-semibold text-sky-800 dark:border-sky-800/60 dark:bg-sky-950/40 dark:text-sky-300">{{ stateLabel(rule.c_final_state) }}</span>
                  <span v-if="rule.c_trigger" class="rounded-full border border-amber-200 bg-amber-50 px-2 py-1 text-amber-800 dark:border-amber-800/50 dark:bg-amber-950/30 dark:text-amber-300">{{ rule.c_trigger }}</span>
                </div>
                <p v-if="rule.c_condition" class="ml-4 mt-2 line-clamp-2 border-l-2 border-violet-200 pl-2 text-[10px] leading-4 text-slate-500 dark:border-violet-500/40 dark:text-slate-400">{{ rule.c_condition }}</p>
              </article>
            </div>
          </section>

          <!-- Rule editor -->
          <section class="min-w-0 bg-white p-4 dark:bg-slate-950 sm:p-5">
            <div class="mb-4 flex flex-wrap items-center justify-between gap-2">
              <div>
                <div class="flex items-center gap-2">
                  <span class="flex h-7 w-7 items-center justify-center rounded-lg bg-violet-100 text-violet-700 dark:bg-violet-400/15 dark:text-violet-300">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4" aria-hidden="true">
                      <path stroke-linecap="round" stroke-linejoin="round" d="m14 4 6 6M4 20l4.5-1 10.8-10.8a2.1 2.1 0 0 0-3-3L5.5 16 4 20Z" />
                    </svg>
                  </span>
                  <h3 class="text-sm font-bold text-slate-900 dark:text-white">{{ editingId ? 'Edit Transition Rule' : 'Create Transition Rule' }}</h3>
                </div>
                <p class="ml-9 mt-1 text-[11px] text-slate-500 dark:text-slate-400">Configure the rule definition and its validation behavior</p>
              </div>
              <span class="rounded-full border border-violet-200 bg-violet-50 px-2.5 py-1 text-[10px] font-semibold text-violet-700 dark:border-violet-400/20 dark:bg-violet-400/10 dark:text-violet-300">Use Case-scoped</span>
            </div>

            <div class="space-y-3.5">
              <!-- Identity and Class -->
              <section class="overflow-hidden rounded-xl border border-indigo-200 dark:border-indigo-400/25">
                <div class="flex items-center gap-2 border-b border-indigo-100 bg-indigo-50/80 px-3.5 py-2.5 dark:border-indigo-400/20 dark:bg-indigo-500/10">
                  <span class="flex h-6 w-6 items-center justify-center rounded-md bg-indigo-100 text-[11px] font-bold text-indigo-700 dark:bg-indigo-400/20 dark:text-indigo-300">01</span>
                  <div>
                    <h4 class="text-xs font-bold text-indigo-950 dark:text-indigo-200">Rule Identity</h4>
                    <p class="text-[10px] text-indigo-700/70 dark:text-indigo-300/70">Select the Class and name this rule</p>
                  </div>
                </div>
                <div class="grid grid-cols-1 gap-3 p-3.5 sm:grid-cols-2">
                  <label class="block space-y-1.5 sm:col-span-2">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Class <span class="text-rose-500">*</span></span>
                    <select v-model="form.c_class_id" class="condition-input" :disabled="saving || classes.length === 0" @change="handleClassChange">
                      <option value="">Select a Class</option>
                      <option v-for="item in classes" :key="item.c_data_model_id" :value="item.c_data_model_id">{{ item.class_title || item.c_title || item.c_model_name }} · {{ item.c_model_type }}</option>
                    </select>
                    <span class="text-[10px] leading-4 text-slate-500 dark:text-slate-400">Only Classes linked to Object Actions in this Use Case Activity Diagram are available.</span>
                  </label>
                  <label class="block space-y-1.5 sm:col-span-2">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Title</span>
                    <input v-model="form.c_title" type="text" maxlength="255" class="condition-input" placeholder="Give this transition rule a meaningful title" :disabled="saving" />
                  </label>
                </div>
              </section>

              <!-- State transition -->
              <section class="overflow-hidden rounded-xl border border-emerald-200 dark:border-emerald-400/25">
                <div class="flex items-center gap-2 border-b border-emerald-100 bg-emerald-50/80 px-3.5 py-2.5 dark:border-emerald-400/20 dark:bg-emerald-500/10">
                  <span class="flex h-6 w-6 items-center justify-center rounded-md bg-emerald-100 text-[11px] font-bold text-emerald-700 dark:bg-emerald-400/20 dark:text-emerald-300">02</span>
                  <div>
                    <h4 class="text-xs font-bold text-emerald-950 dark:text-emerald-200">State Transition</h4>
                    <p class="text-[10px] text-emerald-700/70 dark:text-emerald-300/70">Define the movement from one state to another</p>
                  </div>
                </div>
                <div class="grid grid-cols-1 items-end gap-3 p-3.5 sm:grid-cols-[1fr_auto_1fr]">
                  <label class="block space-y-1.5">
                    <span class="flex items-center gap-1.5 text-[10px] font-semibold text-emerald-700 dark:text-emerald-300"><span class="h-2 w-2 rounded-full bg-emerald-500"></span>Start State <span class="text-rose-500">*</span></span>
                    <select v-model="form.c_start_state" class="condition-input" :disabled="saving">
                      <option value="">Select Start State</option>
                      <option v-for="state in states" :key="'start-' + state.state_code" :value="state.state_code">{{ state.state_code }} · {{ state.state_title || '' }}</option>
                    </select>
                  </label>
                  <div class="hidden h-10 items-center justify-center text-emerald-500 sm:flex">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-6 w-6" aria-label="transitions to"><path stroke-linecap="round" stroke-linejoin="round" d="M4 12h15m-5-5 5 5-5 5" /></svg>
                  </div>
                  <label class="block space-y-1.5">
                    <span class="flex items-center gap-1.5 text-[10px] font-semibold text-sky-700 dark:text-sky-300"><span class="h-2 w-2 rounded-full bg-sky-500"></span>Final State <span class="text-rose-500">*</span></span>
                    <select v-model="form.c_final_state" class="condition-input" :disabled="saving">
                      <option value="">Select Final State</option>
                      <option v-for="state in states" :key="'final-' + state.state_code" :value="state.state_code">{{ state.state_code }} · {{ state.state_title || '' }}</option>
                    </select>
                  </label>
                </div>
                <div class="border-t border-emerald-100 bg-emerald-50/40 px-3.5 py-3 dark:border-emerald-400/15 dark:bg-emerald-500/[0.04]">
                  <label class="block max-w-xs space-y-1.5">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Sequence <span class="text-rose-500">*</span></span>
                    <input v-model.number="form.c_sequence" type="number" min="1" step="1" class="condition-input" :disabled="saving" />
                    <span class="text-[10px] text-slate-500 dark:text-slate-400">Evaluation order within the selected Class.</span>
                  </label>
                </div>
              </section>

              <!-- Activation conditions -->
              <section class="overflow-hidden rounded-xl border border-amber-200 dark:border-amber-400/25">
                <div class="flex items-center gap-2 border-b border-amber-100 bg-amber-50/80 px-3.5 py-2.5 dark:border-amber-400/20 dark:bg-amber-500/10">
                  <span class="flex h-6 w-6 items-center justify-center rounded-md bg-amber-100 text-[11px] font-bold text-amber-800 dark:bg-amber-400/20 dark:text-amber-300">03</span>
                  <div>
                    <h4 class="text-xs font-bold text-amber-950 dark:text-amber-200">Activation Conditions</h4>
                    <p class="text-[10px] text-amber-800/70 dark:text-amber-300/70">Describe when this transition applies</p>
                  </div>
                </div>
                <div class="space-y-3 p-3.5">
                  <label class="block space-y-1.5">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Trigger</span>
                    <input v-model="form.c_trigger" type="text" maxlength="255" class="condition-input" placeholder="Optional event or action" :disabled="saving" />
                  </label>
                  <label class="block space-y-1.5">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Condition</span>
                    <textarea v-model="form.c_condition" rows="2" class="condition-input resize-y" placeholder="Describe the condition under which this rule applies" :disabled="saving" />
                  </label>
                </div>
              </section>

              <!-- Validation contract -->
              <section class="overflow-hidden rounded-xl border border-cyan-200 dark:border-cyan-400/25">
                <div class="flex items-center gap-2 border-b border-cyan-100 bg-cyan-50/80 px-3.5 py-2.5 dark:border-cyan-400/20 dark:bg-cyan-500/10">
                  <span class="flex h-6 w-6 items-center justify-center rounded-md bg-cyan-100 text-[11px] font-bold text-cyan-800 dark:bg-cyan-400/20 dark:text-cyan-300">04</span>
                  <div>
                    <h4 class="text-xs font-bold text-cyan-950 dark:text-cyan-200">Validation Contract</h4>
                    <p class="text-[10px] text-cyan-800/70 dark:text-cyan-300/70">Optional read-only SQL contract definition</p>
                  </div>
                </div>
                <div class="space-y-2.5 p-3.5">
                  <label class="block space-y-1.5">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Validation Contract (SQL)</span>
                    <textarea v-model="form.c_validation_contract" rows="5" spellcheck="false" class="condition-input min-h-28 resize-y font-mono text-[11px] leading-5" placeholder="-- Parameterized, read-only SQL validation contract" :disabled="saving" />
                  </label>
                  <div class="flex items-start gap-2 rounded-lg border border-cyan-100 bg-cyan-50/70 px-3 py-2 dark:border-cyan-400/15 dark:bg-cyan-500/[0.06]">
                    <span class="mt-px text-cyan-700 dark:text-cyan-300">ⓘ</span>
                    <p class="text-[10px] leading-4 text-cyan-900/80 dark:text-cyan-200/80">Stored as a contract definition. Runtime execution is not enabled by this editor yet.</p>
                  </div>
                </div>
              </section>

              <!-- Description -->
              <section class="overflow-hidden rounded-xl border border-slate-200 dark:border-slate-700">
                <div class="flex items-center gap-2 border-b border-slate-100 bg-slate-50 px-3.5 py-2.5 dark:border-slate-800 dark:bg-slate-900">
                  <span class="flex h-6 w-6 items-center justify-center rounded-md bg-slate-200 text-[11px] font-bold text-slate-700 dark:bg-slate-700 dark:text-slate-200">05</span>
                  <div>
                    <h4 class="text-xs font-bold text-slate-800 dark:text-slate-200">Documentation</h4>
                    <p class="text-[10px] text-slate-500 dark:text-slate-400">Additional context for developers and analysts</p>
                  </div>
                </div>
                <div class="p-3.5">
                  <label class="block space-y-1.5">
                    <span class="text-[10px] font-semibold text-slate-600 dark:text-slate-300">Description</span>
                    <textarea v-model="form.c_description" rows="2" class="condition-input resize-y" placeholder="Explain the purpose or business meaning of this rule" :disabled="saving" />
                  </label>
                </div>
              </section>
            </div>

            <div class="sticky bottom-0 mt-4 flex flex-wrap items-center justify-between gap-3 border-t border-slate-200 bg-white/95 py-3 backdrop-blur dark:border-slate-800 dark:bg-slate-950/95">
              <span class="text-[10px] text-slate-400"><span class="text-rose-500">*</span> Required fields</span>
              <div class="flex flex-wrap justify-end gap-2">
                <button type="button" class="rounded-lg border border-slate-200 px-3.5 py-2 text-xs font-medium text-slate-600 transition hover:bg-slate-50 disabled:opacity-50 dark:border-slate-700 dark:text-slate-300 dark:hover:bg-slate-900" :disabled="saving" @click="resetForm">Reset</button>
                <button type="button" class="inline-flex items-center gap-2 rounded-lg bg-gradient-to-r from-indigo-600 to-violet-600 px-4 py-2 text-xs font-semibold text-white shadow-md shadow-indigo-600/20 transition hover:from-indigo-700 hover:to-violet-700 disabled:cursor-not-allowed disabled:opacity-50" :disabled="saving || !canSave" @click="saveRule">
                  <span v-if="saving" class="h-3.5 w-3.5 animate-spin rounded-full border-2 border-white/40 border-t-white"></span>
                  {{ saving ? 'Saving…' : editingId ? 'Save Changes' : 'Create Rule' }}
                </button>
              </div>
            </div>
          </section>
        </main>

        <footer class="flex shrink-0 items-center justify-between gap-3 border-t border-slate-200 bg-slate-50 px-5 py-2.5 dark:border-slate-800 dark:bg-slate-900 sm:px-6">
          <span class="text-[10px] text-slate-500 dark:text-slate-400">Condition Table <span class="mx-1 text-slate-300 dark:text-slate-700">·</span> {{ classes.length }} eligible Classes <span class="mx-1 text-slate-300 dark:text-slate-700">·</span> {{ rules.length }} rules</span>
          <button type="button" class="rounded-lg border border-slate-200 bg-white px-4 py-1.5 text-xs font-semibold text-slate-600 transition hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700" @click="requestClose">Close</button>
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
