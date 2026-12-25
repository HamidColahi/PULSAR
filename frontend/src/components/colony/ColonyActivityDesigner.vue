<!--
 File: Pulsar/frontend/src/components/colony/ColonyActivityDesigner.vue
 Description: Graphical editor for Activity Diagram elements stored in t_cln_sprint_backlog
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <Teleport to="body">
    <div
      class="fixed inset-0 z-[120] flex items-center justify-center bg-slate-950/60 p-2 backdrop-blur-[2px] sm:p-4"
      role="presentation"
      @click.self="requestClose"
    >
      <section
        class="flex h-[min(96vh,980px)] w-full max-w-[1700px] flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
        role="dialog"
        aria-modal="true"
        aria-labelledby="colony-activity-designer-title"
        dir="ltr"
      >
        <header class="flex shrink-0 items-center justify-between gap-3 border-b border-border px-4 py-3">
          <div class="flex min-w-0 items-center gap-3">
            <div class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-primary/10 text-primary">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-5 w-5" aria-hidden="true">
                <rect x="3" y="3" width="7" height="7" rx="1" />
                <rect x="14" y="14" width="7" height="7" rx="1" />
                <path d="M14 3h7v7h-7zM10 6.5h4M17.5 10v4M7 10v7h7" />
              </svg>
            </div>
            <div class="min-w-0">
              <h2 id="colony-activity-designer-title" class="truncate text-sm font-semibold text-label">Colony Activity Designer</h2>
              <p class="truncate text-[11px] text-muted">{{ record.c_sb_title || 'Activity Diagram' }}</p>
            </div>
          </div>
          <div class="flex items-center gap-2">
            <span class="hidden text-[11px] text-muted sm:inline">PB {{ record.c_pb_id }} · SB {{ record.c_sb_id }} · {{ record.c_sb_code }}</span>
            <button type="button" class="inline-flex h-8 w-8 items-center justify-center rounded-lg text-muted hover:bg-hover hover:text-label" aria-label="Close Designer" title="Close" @click="requestClose">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4"><path d="m6 6 12 12M18 6 6 18" /></svg>
            </button>
          </div>
        </header>

        <div class="flex shrink-0 flex-wrap items-center justify-between gap-2 border-b border-border px-4 py-2">
          <div class="flex flex-wrap items-center gap-2">
            <span class="text-[11px] font-semibold text-muted">ADD ELEMENT</span>
            <button v-for="tool in tools" :key="tool.type" type="button" class="rounded-md border border-border px-2.5 py-1.5 text-[11px] font-medium text-label transition hover:border-primary hover:text-primary" @click="addElement(tool.type)">
              {{ tool.label }}
            </button>
          </div>
          <div class="flex items-center gap-2">
            <span v-if="dirty" class="text-[11px] font-medium text-amber-600">Unsaved changes</span>
            <button type="button" class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white transition hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50" :disabled="loading || saving || !dirty || hasDuplicateTerminals" @click="saveDiagram">
              {{ saving ? 'Saving…' : 'Save Diagram' }}
            </button>
          </div>
        </div>

        <div v-if="error" class="mx-3 mt-3 rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-xs text-red-700 dark:border-red-900/50 dark:bg-red-950/20 dark:text-red-300" role="alert">
          {{ error }}
        </div>
        <div v-if="success" class="mx-3 mt-3 rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-xs text-emerald-800 dark:border-emerald-900/50 dark:bg-emerald-950/20 dark:text-emerald-300" role="status">
          {{ success }}
        </div>

        <main class="flex min-h-0 flex-1 flex-col bg-slate-50/70 dark:bg-slate-950/30">
          <div class="flex min-h-0 flex-1 flex-col xl:flex-row">
            <section class="flex min-h-[260px] min-w-0 flex-1 flex-col border-b border-border xl:border-b-0 xl:border-r" aria-label="Activity Diagram canvas">
              <div class="flex shrink-0 items-center justify-between border-b border-border bg-panel px-3 py-2">
                <div>
                  <h3 class="text-xs font-semibold text-label">Activity Flow</h3>
                  <p class="text-[10px] text-muted">UML 2 · vertical layout · explicit Control Flow and Object Flow connections.</p>
                </div>
                <div class="flex items-center gap-1">
                  <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover" title="Zoom out" aria-label="Zoom out" @click="zoomOut">−</button>
                  <span class="w-12 text-center text-[10px] tabular-nums text-muted">{{ Math.round(zoomLevel * 100) }}%</span>
                  <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover" title="Zoom in" aria-label="Zoom in" @click="zoomIn">+</button>
                  <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover" title="Fit to screen" @click="fitCanvas">Fit</button>
                  <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover" title="Reset zoom" @click="resetZoom">100%</button>
                  <span class="ml-2 text-[10px] text-muted">{{ elements.length }} elements</span>
                </div>
              </div>

              <div v-if="loading" class="flex flex-1 items-center justify-center text-sm text-muted">Loading Activity Diagram…</div>
              <div v-else-if="elements.length === 0" class="flex flex-1 items-center justify-center p-8 text-center">
                <div class="max-w-sm">
                  <div class="mx-auto mb-3 flex h-12 w-12 items-center justify-center rounded-xl bg-primary/10 text-primary">
                    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" class="h-6 w-6"><circle cx="12" cy="12" r="8" /><path d="M12 7v10M7 12h10" /></svg>
                  </div>
                  <p class="text-sm font-semibold text-label">Start designing your Activity Diagram</p>
                  <p class="mt-1 text-xs leading-5 text-muted">Add an Initial element, define the activities and branches, and finish with one Final element.</p>
                </div>
              </div>
              <div v-else ref="canvasViewport" class="min-h-0 flex-1 overflow-auto p-5">
                <div ref="canvasContent" class="mx-auto flex w-full max-w-3xl flex-col items-center gap-0 pb-8" :style="{ zoom: zoomLevel }">
                  <template v-for="(item, index) in sortedElements" :key="item.client_id">
                    <div
                      role="button"
                      tabindex="0"
                      draggable="true"
                      class="group relative flex min-h-[92px] w-full max-w-[560px] cursor-pointer flex-col items-center justify-center gap-2 border-2 p-4 text-center shadow-lg transition hover:-translate-y-0.5"
                      :class="[umlNodeClass(item), selectedClientId === item.client_id ? 'ring-4 ring-primary/25' : '']"
                      @click="selectElement(item)"
                      @keydown.enter.prevent="selectElement(item)"
                      @keydown.space.prevent="selectElement(item)"
                      @dragstart="startDrag(item, $event)"
                      @dragover.prevent
                      @drop.prevent="dropOn(item)"
                      @dragend="draggedClientId = null"
                    >
                      <div class="flex w-full items-center justify-between gap-2">
                        <span class="rounded-md px-2 py-1 text-[9px] font-bold tracking-wide" :class="typeClass(item)">{{ item.c_sb_element_type.replaceAll('_', ' ') }}</span>
                        <div class="flex items-center gap-1">
                          <span class="text-[10px] tabular-nums text-muted">#{{ item.c_sb_ordering }}</span>
                          <button
                            type="button"
                            class="inline-flex h-6 w-6 items-center justify-center rounded-md text-muted opacity-70 transition hover:bg-red-50 hover:text-red-600 focus:opacity-100 group-hover:opacity-100 dark:hover:bg-red-950/30"
                            :aria-label="`Delete ${item.c_sb_title || item.c_sb_element_type}`"
                            :title="`Delete ${item.c_sb_title || item.c_sb_element_type}`"
                            @click.stop="removeElement(item)"
                            @keydown.stop
                          >
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-3.5 w-3.5" aria-hidden="true">
                              <path d="M4 7h16M10 11v6m4-6v6M6 7l1 14h10l1-14M9 7V4h6v3" />
                            </svg>
                          </button>
                        </div>
                      </div>
                      <svg
                        v-if="item.c_sb_element_type === 'INITIAL'"
                        viewBox="0 0 48 48"
                        class="h-12 w-12 shrink-0 overflow-visible"
                        role="img"
                        aria-label="UML Initial Node"
                      >
                        <circle cx="24" cy="24" r="17" class="fill-emerald-500 stroke-white dark:fill-emerald-300 dark:stroke-slate-950" stroke-width="4" />
                      </svg>
                      <svg
                        v-else-if="item.c_sb_element_type === 'FINAL'"
                        viewBox="0 0 48 48"
                        class="h-12 w-12 shrink-0 overflow-visible"
                        role="img"
                        aria-label="UML Activity Final Node"
                      >
                        <circle cx="24" cy="24" r="19" class="fill-white stroke-rose-600 dark:fill-slate-900 dark:stroke-rose-300" stroke-width="3" />
                        <circle cx="24" cy="24" r="12" class="fill-rose-600 dark:fill-rose-300" />
                      </svg>
                      <svg v-else-if="item.c_sb_element_type === 'DECISION_POINT'" viewBox="0 0 220 112" class="h-24 w-48 shrink-0 overflow-visible" role="img" aria-label="UML Decision Node">
                        <polygon points="110,4 216,56 110,108 4,56" fill="#fbbf24" stroke="#92400e" stroke-width="3" />
                        <text x="110" y="61" text-anchor="middle" fill="#451a03" font-size="12" font-weight="700">{{ item.c_sb_title }}</text>
                      </svg>
                      <div v-else-if="item.c_sb_element_type === 'DATA_FLOW'" class="flex w-full items-center justify-center gap-3 px-1">
                        <div
                          class="min-w-[112px] max-w-[170px] flex-1 rounded-lg border px-3 py-2 text-left shadow-sm"
                          :class="isTemporaryObject(item)
                            ? 'border-amber-400 bg-amber-50 text-amber-950 dark:border-amber-600 dark:bg-amber-950/60 dark:text-amber-100'
                            : 'border-slate-300 bg-white text-slate-800 dark:border-slate-600 dark:bg-slate-800 dark:text-slate-100'"
                        >
                          <span class="block text-[9px] font-bold uppercase tracking-wide opacity-70">{{ item.c_sb_source_destination_type }}</span>
                          <strong class="block truncate text-xs">{{ item.c_sb_source_destination_type === 'ACTOR' ? (item.c_sb_actor_code || 'Actor not selected') : (item.c_sb_class_code || 'Class not selected') }}</strong>
                          <span class="block truncate text-[10px] opacity-75">{{ dataEndpointLabel(item) }}</span>
                        </div>
                        <div class="flex shrink-0 flex-col items-center gap-1 text-sky-700 dark:text-sky-300">
                          <svg viewBox="0 0 76 40" class="h-8 w-[76px]" role="img" :aria-label="item.c_sb_data_direction === 'INBOUND' ? 'Data flows from Actor or Class to Object Action' : 'Data flows from Object Action to Actor or Class'">
                            <path
                              v-if="item.c_sb_data_direction === 'INBOUND'"
                              d="M5 20H69 M59 10L69 20L59 30"
                              fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"
                            />
                            <path
                              v-else
                              d="M71 20H7 M17 10L7 20L17 30"
                              fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"
                            />
                          </svg>
                          <span class="text-[9px] font-bold tracking-wide">{{ item.c_sb_data_direction }}</span>
                        </div>
                        <div class="min-w-[150px] max-w-[220px] flex-1 rounded-sm border-2 border-sky-500 bg-sky-50 px-3 py-3 text-center text-sky-950 shadow-sm dark:bg-sky-950/70 dark:text-sky-100">
                          <span class="block text-[9px] font-bold uppercase tracking-wide opacity-70">Object Action</span>
                          <strong class="block truncate text-xs">{{ item.c_sb_object_action_code || 'Not selected' }}</strong>
                          <span class="block truncate text-[10px] opacity-75">{{ objectActionLabel(item) }}</span>
                        </div>
                      </div>
                      <span v-else class="line-clamp-2 w-full text-sm font-semibold text-label">{{ item.c_sb_title }}</span>
                      <span class="line-clamp-2 w-full text-[10px] text-muted">{{ elementSummary(item) }}</span>
                      <div v-if="item.c_sb_flow_edges?.length" class="flex flex-wrap justify-center gap-1">
                        <span v-for="(edge, edgeIndex) in item.c_sb_flow_edges" :key="edgeIndex" class="rounded-full bg-cyan-100 px-2 py-0.5 text-[9px] font-semibold text-cyan-900 dark:bg-cyan-950 dark:text-cyan-200">{{ edge.kind === 'OBJECT_FLOW' ? 'Object' : 'Control' }} → {{ flowTargetLabel(edge) }}</span>
                      </div>
                      <span v-if="item.c_sb_element_type === 'DECISION_POINT'" class="mt-2 rounded bg-amber-50 px-2 py-1 text-[9px] text-amber-800 dark:bg-amber-950/30 dark:text-amber-300">TRUE → {{ item.c_sb_true_jump_code || 'Not linked' }} · FALSE → Control Flow</span>
                      <span v-else-if="item.c_sb_element_type === 'JUMP_CODE'" class="mt-2 rounded bg-violet-50 px-2 py-1 text-[9px] text-violet-800 dark:bg-violet-950/30 dark:text-violet-300">Jump → {{ jumpTargetLabel(item) }}</span>
                      <span v-if="isTemporaryObject(item)" class="rounded-full border border-amber-400 bg-amber-100 px-2 py-1 text-[9px] font-bold uppercase tracking-wide text-amber-900 shadow-sm dark:border-amber-500 dark:bg-amber-950/70 dark:text-amber-200">Temporary Inquiry</span>
                    </div>
                    <div v-if="index < sortedElements.length - 1" class="flex h-12 flex-col items-center justify-center text-slate-500" aria-hidden="true">
                      <span class="h-6 w-px bg-gradient-to-b from-slate-400 to-slate-700" />
                      <svg viewBox="0 0 20 14" class="h-3.5 w-5" fill="none" stroke="currentColor" stroke-width="2"><path d="M2 2l8 9 8-9" /></svg>
                    </div>
                  </template>
                </div>
                <div class="mt-2 rounded-lg border border-border bg-panel p-3">
                  <div class="mb-2 text-[10px] font-semibold uppercase tracking-wide text-muted">Diagram semantics</div>
                  <div class="flex flex-wrap gap-x-5 gap-y-2 text-[10px] text-muted">
                    <span><b class="text-label">Base order:</b> DIAGRAM + 1</span>
                    <span><b class="text-label">Decision TRUE:</b> c_sb_true_jump_code</span>
                    <span><b class="text-label">Jump target:</b> c_sb_jump_target_id</span>
                    <span><b class="text-label">Data:</b> Object Action + Actor/Class</span>
                  </div>
                </div>
              </div>
            </section>

            <aside class="flex w-full shrink-0 flex-col overflow-y-auto bg-panel xl:w-[390px]" aria-label="Element properties">
              <div class="flex items-center justify-between border-b border-border px-4 py-3">
                <div>
                  <h3 class="text-xs font-semibold text-label">Element Properties</h3>
                  <p class="mt-0.5 text-[10px] text-muted">{{ selectedElement ? selectedElement.c_sb_element_type.replaceAll('_', ' ') : 'Select an element on the canvas' }}</p>
                </div>
                <div v-if="selectedElement" class="flex items-center gap-1">
                  <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover disabled:opacity-40" :disabled="selectedIndex <= 0" title="Move earlier" @click="moveSelected(-1)">↑</button>
                  <button type="button" class="rounded-md border border-border px-2 py-1 text-[10px] text-label hover:bg-hover disabled:opacity-40" :disabled="selectedIndex >= sortedElements.length - 1" title="Move later" @click="moveSelected(1)">↓</button>
                  <button type="button" class="rounded-md border border-red-200 px-2 py-1 text-[10px] text-red-600 hover:bg-red-50 dark:border-red-900/50 dark:hover:bg-red-950/20" @click="removeSelected">Delete</button>
                </div>
              </div>

              <div v-if="selectedElement" class="space-y-3 p-4">
                <label class="block space-y-1">
                  <span class="text-[10px] font-semibold text-muted">Title</span>
                  <input v-model="selectedElement.c_sb_title" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label outline-none focus:border-primary" maxlength="500" />
                </label>
                <label class="block space-y-1">
                  <span class="text-[10px] font-semibold text-muted">Description</span>
                  <textarea v-model="selectedElement.c_sb_description" rows="2" class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label outline-none focus:border-primary" />
                </label>

                <template v-if="selectedElement.c_sb_element_type === 'DATA_FLOW'">
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Data Direction</span>
                    <select v-model="selectedElement.c_sb_data_direction" class="designer-input"><option value="INBOUND">INBOUND</option><option value="OUTBOUND">OUTBOUND</option></select>
                  </label>
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Object Action Code</span>
                    <select v-model="selectedElement.c_sb_object_action_code" class="designer-input">
                      <option value="">Select existing Object Action</option>
                      <option v-for="option in references.object_actions" :key="option.code" :value="option.code">{{ option.code }} · {{ option.title }}</option>
                      <option v-if="selectedElement.c_sb_object_action_code && !references.object_actions.some(option => option.code === selectedElement.c_sb_object_action_code)" :value="selectedElement.c_sb_object_action_code">{{ selectedElement.c_sb_object_action_code }} · Existing reference</option>
                    </select>
                  </label>
                  <div class="space-y-2 rounded-lg border border-sky-200 bg-sky-50/70 p-3 dark:border-sky-900/60 dark:bg-sky-950/20">
                    <div class="flex items-center justify-between gap-2">
                      <span class="text-[10px] font-semibold text-sky-900 dark:text-sky-200">Missing Object Action?</span>
                      <button type="button" class="text-[10px] font-semibold text-sky-700 underline dark:text-sky-300" @click="objectActionFormOpen = !objectActionFormOpen">
                        {{ objectActionFormOpen ? 'Cancel' : '＋ Create Object Action' }}
                      </button>
                    </div>
                    <template v-if="objectActionFormOpen">
                      <input v-model="objectActionTitle" class="designer-input" maxlength="500" placeholder="Object Action Title" />
                      <textarea v-model="objectActionDescription" class="designer-input" rows="3" maxlength="10000" placeholder="Object Action Description" />
                      <p v-if="objectActionError" class="text-[10px] text-red-600">{{ objectActionError }}</p>
                      <div class="flex justify-end">
                        <button type="button" class="rounded-lg bg-sky-700 px-3 py-1.5 text-[10px] font-semibold text-white disabled:opacity-50" :disabled="objectActionSaving || !objectActionTitle.trim() || !objectActionDescription.trim()" @click="createObjectAction">
                          {{ objectActionSaving ? 'Creating…' : 'Create and Select' }}
                        </button>
                      </div>
                    </template>
                    <p v-else class="text-[9px] leading-4 text-muted">A new Object Action is created in Sprint Backlog using the Activity Diagram rule in Colony Table 1.</p>
                  </div>
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Source / Destination Type</span>
                    <select v-model="selectedElement.c_sb_source_destination_type" class="designer-input"><option value="ACTOR">ACTOR</option><option value="CLASS">CLASS</option></select>
                  </label>
                  <label v-if="selectedElement.c_sb_source_destination_type === 'ACTOR'" class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Actor Code</span>
                    <select v-model="selectedElement.c_sb_actor_code" class="designer-input">
                      <option value="">Select Actor / Inquiry from Product Backlog</option>
                      <option v-for="option in references.actors" :key="option.code" :value="option.code" :title="option.description || ''">{{ option.is_temporary ? '◷ Inquiry · ' : 'Actor · ' }}{{ option.code }} · {{ option.title }}</option>
                      <option v-if="selectedElement.c_sb_actor_code && !references.actors.some(option => option.code === selectedElement.c_sb_actor_code)" :value="selectedElement.c_sb_actor_code">{{ selectedElement.c_sb_actor_code }} · Existing reference</option>
                    </select>
                  </label>
                  <label v-else class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Class Code</span>
                    <select v-model="selectedElement.c_sb_class_code" class="designer-input">
                      <option value="">Select Class / Inquiry from Product Backlog</option>
                      <option v-for="option in references.classes" :key="option.code" :value="option.code" :title="option.description || ''">{{ option.is_temporary ? '◷ Inquiry · ' : 'Class · ' }}{{ option.code }} · {{ option.title }}</option>
                      <option v-if="selectedElement.c_sb_class_code && !references.classes.some(option => option.code === selectedElement.c_sb_class_code)" :value="selectedElement.c_sb_class_code">{{ selectedElement.c_sb_class_code }} · Existing reference</option>
                    </select>
                  </label>
                  <div class="flex flex-wrap items-center justify-between gap-2">
                    <p class="text-[10px] leading-5 text-muted">Select an existing object or a shared pending inquiry. A temporary reference remains usable while its PB inquiry is being designed.</p>
                    <button type="button" class="rounded-lg border border-amber-300 bg-amber-50 px-3 py-1.5 text-[10px] font-semibold text-amber-900 hover:bg-amber-100 dark:border-amber-700 dark:bg-amber-950/40 dark:text-amber-200" @click="openInquiryForm">＋ Request {{ selectedElement.c_sb_source_destination_type === 'ACTOR' ? 'Actor' : 'Class' }}</button>
                  </div>
                  <div v-if="currentReferenceOption" class="rounded-lg border px-3 py-2 text-[10px] leading-5" :class="currentReferenceOption.is_temporary ? 'border-amber-300 bg-amber-50 text-amber-900 dark:border-amber-700 dark:bg-amber-950/40 dark:text-amber-200' : 'border-emerald-200 bg-emerald-50 text-emerald-900 dark:border-emerald-800 dark:bg-emerald-950/30 dark:text-emerald-200'">
                    <div class="font-bold">{{ currentReferenceOption.is_temporary ? 'Temporary shared inquiry' : 'Resolved PB object' }} · {{ currentReferenceOption.code }}</div>
                    <p v-if="currentReferenceOption.description" class="mt-1 whitespace-pre-line">{{ currentReferenceOption.description }}</p>
                    <p v-if="currentReferenceOption.is_temporary" class="mt-1">When the Table 1 Design step is completed, this stable PB reference automatically appears as a real Actor/Class in every open Designer after refresh.</p>
                  </div>
                  <div v-if="inquiryFormOpen" class="space-y-2 rounded-xl border border-amber-300 bg-gradient-to-br from-amber-50 to-orange-50 p-3 dark:border-amber-800 dark:from-amber-950/30 dark:to-orange-950/20">
                    <div class="text-[10px] font-bold text-amber-900 dark:text-amber-200">New {{ selectedElement.c_sb_source_destination_type === 'ACTOR' ? 'Actor' : 'Class' }} Inquiry</div>
                    <input v-model="inquiryTitle" class="designer-input" maxlength="500" placeholder="Object name / inquiry title" />
                    <textarea v-model="inquiryDescription" class="designer-input" rows="3" maxlength="10000" placeholder="Describe the need so other analysts can review and decide…" />
                    <p v-if="inquiryError" class="text-[10px] text-red-600">{{ inquiryError }}</p>
                    <div class="flex justify-end gap-2">
                      <button type="button" class="rounded-lg border border-border px-3 py-1.5 text-[10px] text-label" @click="inquiryFormOpen = false">Cancel</button>
                      <button type="button" class="rounded-lg bg-amber-700 px-3 py-1.5 text-[10px] font-semibold text-white disabled:opacity-50" :disabled="inquirySaving || !inquiryTitle.trim() || !inquiryDescription.trim()" @click="createInquiry">{{ inquirySaving ? 'Submitting…' : 'Submit PB Inquiry' }}</button>
                    </div>
                  </div>
                </template>

                <template v-else-if="selectedElement.c_sb_element_type === 'USECASE_REFERENCE'">
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Reference Type</span>
                    <select v-model="selectedElement.c_sb_inc_ext" class="designer-input"><option value="INCLUDE">INCLUDE</option><option value="EXTEND">EXTEND</option></select>
                  </label>
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Existing Use Case UUID</span>
                    <select v-model="selectedElement.c_sb_inc_ext_usecase_id" class="designer-input">
                      <option value="">Select existing Use Case</option>
                      <option v-for="option in references.usecases" :key="option.id" :value="option.id">{{ option.code }} · {{ option.title }}</option>
                      <option v-if="selectedElement.c_sb_inc_ext_usecase_id && !references.usecases.some(option => option.id === selectedElement.c_sb_inc_ext_usecase_id)" :value="selectedElement.c_sb_inc_ext_usecase_id">{{ selectedElement.c_sb_inc_ext_usecase_id }} · Existing reference</option>
                    </select>
                  </label>
                  <p class="text-[10px] leading-5 text-muted">This is an explicit Include/Extend reference. It is separate from Table 1 Invitation/Request reactions, which create Use Case records in PB.</p>
                </template>

                <template v-else-if="selectedElement.c_sb_element_type === 'DECISION_POINT'">
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Condition Type</span>
                    <select v-model="selectedElement.c_sb_condition_type" class="designer-input"><option value="EXPRESSION">EXPRESSION</option><option value="SQL">SQL</option></select>
                  </label>
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Condition</span>
                    <textarea v-model="selectedElement.c_sb_condition" rows="3" class="designer-input" placeholder="Boolean expression or SQL condition" />
                  </label>
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">TRUE Branch Jump Code</span>
                    <select v-model="selectedElement.c_sb_true_jump_code" class="designer-input"><option value="">Select jump code</option><option v-for="jump in jumpElements" :key="jump.client_id" :value="jump.c_sb_jump_code">{{ jump.c_sb_jump_code }}</option></select>
                  </label>
                  <p class="text-[10px] leading-5 text-muted">TRUE uses the selected Jump Code. Define the FALSE path with an explicit Control Flow connection.</p>
                </template>

                <template v-else-if="selectedElement.c_sb_element_type === 'JUMP_CODE'">
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Jump Code</span>
                    <input v-model="selectedElement.c_sb_jump_code" class="designer-input" placeholder="e.g. JUMP-TRUE-01" maxlength="100" />
                  </label>
                  <label class="block space-y-1"><span class="text-[10px] font-semibold text-muted">Jump Target</span>
                    <select v-model="selectedElement.jump_target_client_id" class="designer-input"><option value="">Select target element</option><option v-for="target in sortedElements.filter(item => item.client_id !== selectedElement.client_id)" :key="target.client_id" :value="target.client_id">#{{ target.c_sb_ordering }} · {{ target.c_sb_title }}</option></select>
                  </label>
                  <p class="text-[10px] leading-5 text-muted">A jump may target any other element in this same Activity Diagram, including an earlier element or FINAL.</p>
                </template>

                <div v-else class="rounded-lg border border-border bg-slate-50 px-3 py-2 text-[10px] leading-5 text-muted dark:bg-slate-900/40">
                  {{ selectedElement.c_sb_element_type === 'INITIAL' ? 'The unique entry point of this Activity Diagram.' : 'The unique terminal point of this Activity Diagram.' }}
                </div>

                <section class="space-y-2 rounded-xl border border-cyan-200 bg-gradient-to-br from-cyan-50 to-sky-50 p-3 dark:border-cyan-900/60 dark:from-cyan-950/30 dark:to-sky-950/20">
                  <div class="text-[10px] font-bold uppercase tracking-wide text-cyan-900 dark:text-cyan-200">UML Flow Connections</div>
                  <div v-for="(edge, edgeIndex) in selectedElement.c_sb_flow_edges || []" :key="edgeIndex" class="flex items-center justify-between gap-2 rounded-lg bg-white/80 px-2 py-1.5 text-[10px] dark:bg-slate-900/70">
                    <span class="min-w-0 truncate"><b>{{ edge.kind === 'OBJECT_FLOW' ? 'Object Flow' : 'Control Flow' }}</b> → {{ flowTargetLabel(edge) }} <span v-if="edge.guard" class="text-muted">[{{ edge.guard }}]</span></span>
                    <button type="button" class="shrink-0 rounded px-1.5 py-1 text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40" title="Remove connection" @click="removeFlowEdge(edgeIndex)">×</button>
                  </div>
                  <div class="grid grid-cols-2 gap-2">
                    <select v-model="connectionKind" class="designer-input"><option value="CONTROL_FLOW">Control Flow</option><option value="OBJECT_FLOW">Object Flow</option></select>
                    <select v-model="connectionTarget" class="designer-input"><option value="">Target node…</option><option v-for="target in sortedElements.filter(item => item.client_id !== selectedElement.client_id)" :key="target.client_id" :value="target.client_id">{{ target.c_sb_title }}</option></select>
                  </div>
                  <div class="flex gap-2">
                    <input v-model="connectionGuard" class="designer-input min-w-0 flex-1" placeholder="Guard / label (optional)" maxlength="250" />
                    <button type="button" class="rounded-lg bg-cyan-700 px-3 text-[10px] font-semibold text-white hover:bg-cyan-800 disabled:opacity-40" :disabled="!connectionTarget" @click="addFlowEdge">Connect</button>
                  </div>
                  <p class="text-[9px] leading-4 text-cyan-900/70 dark:text-cyan-200/70">Connections are saved in the source node's SB row. They do not create PB Use Cases or modify Colony Reaction rules.</p>
                </section>

                <div class="border-t border-border pt-3 text-[10px] text-muted">
                  <div>SB ID: {{ selectedElement.c_sb_id || 'New (not saved)' }}</div>
                  <div>Execution order: {{ selectedElement.c_sb_ordering }}</div>
                </div>
              </div>
              <div v-else class="flex flex-1 items-center justify-center px-6 py-10 text-center text-xs text-muted">
                Select a node in the canvas or add a new element to edit its properties.
              </div>
            </aside>
          </div>

          <div class="flex shrink-0 flex-wrap items-center justify-between gap-2 border-t border-border bg-panel px-4 py-2">
            <div class="flex flex-wrap items-center gap-3 text-[10px]">
              <span :class="validation.is_valid ? 'text-emerald-600' : 'text-amber-600'" class="font-semibold">{{ validation.is_valid ? 'Diagram structure valid' : 'Diagram needs attention' }}</span>
              <span class="text-muted">{{ validation.initial_count }}/1 Initial · {{ validation.final_count }}/1 Final · {{ validation.element_count }} elements</span>
            </div>
            <span class="text-[10px] text-muted">Storage: t_cln_sprint_backlog · Scope: c_pb_id = {{ record.c_pb_id }}</span>
          </div>
          <div v-if="validation.errors.length" class="max-h-20 shrink-0 overflow-y-auto border-t border-amber-200 bg-amber-50 px-4 py-2 text-[10px] text-amber-800 dark:border-amber-900/50 dark:bg-amber-950/20 dark:text-amber-300">
            <div v-for="(message, index) in validation.errors" :key="index">{{ message }}</div>
          </div>
        </main>

        <footer class="flex shrink-0 justify-end border-t border-border px-4 py-2.5">
          <button type="button" class="rounded-lg border border-border px-4 py-2 text-xs font-semibold text-label transition hover:bg-hover" @click="requestClose">Close</button>
        </footer>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'

const props = defineProps({
  record: { type: Object, required: true },
  pageKey: { type: String, required: true }
})
const emit = defineEmits(['close', 'saved'])

const tools = [
  { type: 'INITIAL', label: 'Initial Node' },
  { type: 'FINAL', label: 'Activity Final' },
  { type: 'DATA_FLOW', label: 'Object Node / Flow' },
  { type: 'USECASE_REFERENCE', label: 'Include / Extend' },
  { type: 'DECISION_POINT', label: 'Decision' },
  { type: 'JUMP_CODE', label: 'Jump' }
]

const elements = ref([])
const baseOrdering = ref(1)
const zoomLevel = ref(1)
const canvasViewport = ref(null)
const canvasContent = ref(null)
const inquiryFormOpen = ref(false)
const inquirySaving = ref(false)
const inquiryError = ref('')
const inquiryTitle = ref('')
const inquiryDescription = ref('')
const objectActionFormOpen = ref(false)
const objectActionSaving = ref(false)
const objectActionError = ref('')
const objectActionTitle = ref('')
const objectActionDescription = ref('')
let referenceRefreshTimer = null
const connectionKind = ref('CONTROL_FLOW')
const connectionTarget = ref('')
const connectionGuard = ref('')
const references = ref({ actors: [], classes: [], object_actions: [], usecases: [] })
const selectedClientId = ref(null)
const draggedClientId = ref(null)
const loading = ref(false)
const saving = ref(false)
const dirty = ref(false)
const error = ref('')
const success = ref('')
let nextClientId = 1

const sortedElements = computed(() => [...elements.value].sort((a, b) => Number(a.c_sb_ordering || 0) - Number(b.c_sb_ordering || 0)))
const selectedIndex = computed(() => sortedElements.value.findIndex(item => item.client_id === selectedClientId.value))
const selectedElement = computed(() => sortedElements.value.find(item => item.client_id === selectedClientId.value) || null)
const jumpElements = computed(() => sortedElements.value.filter(item => item.c_sb_element_type === 'JUMP_CODE'))
const currentReferenceOption = computed(() => {
  const item = selectedElement.value
  if (!item || item.c_sb_element_type !== 'DATA_FLOW') return null
  const isActor = item.c_sb_source_destination_type === 'ACTOR'
  const bucket = isActor ? references.value.actors : references.value.classes
  const code = isActor ? item.c_sb_actor_code : item.c_sb_class_code
  return (bucket || []).find(option => option.code === code) || null
})
const hasDuplicateTerminals = computed(() => (
  elements.value.filter(item => item.c_sb_element_type === 'INITIAL').length > 1 ||
  elements.value.filter(item => item.c_sb_element_type === 'FINAL').length > 1
))
const validation = computed(() => {
  const errors = []
  const initialCount = elements.value.filter(item => item.c_sb_element_type === 'INITIAL').length
  const finalCount = elements.value.filter(item => item.c_sb_element_type === 'FINAL').length
  if (initialCount !== 1) errors.push('The diagram must contain exactly one Initial element.')
  if (finalCount !== 1) errors.push('The diagram must contain exactly one Final element.')
  const codes = jumpElements.value.map(item => String(item.c_sb_jump_code || '').trim()).filter(Boolean)
  if (new Set(codes).size !== codes.length) errors.push('Jump Codes must be unique.')
  for (const item of elements.value) {
    if (item.c_sb_element_type === 'DECISION_POINT' && !codes.includes(String(item.c_sb_true_jump_code || '').trim())) {
      errors.push(`Decision “${item.c_sb_title}” must reference an existing Jump Code.`)
    }
    if (item.c_sb_element_type === 'JUMP_CODE' && !item.jump_target_client_id) {
      errors.push(`Jump “${item.c_sb_jump_code || item.c_sb_title}” needs a target.`)
    }
    if (item.c_sb_element_type === 'DATA_FLOW') {
      if (!String(item.c_sb_object_action_code || '').trim()) errors.push(`Data Flow “${item.c_sb_title}” needs an Object Action code.`)
      if (item.c_sb_source_destination_type === 'ACTOR' && !String(item.c_sb_actor_code || '').trim()) errors.push(`Data Flow “${item.c_sb_title}” needs an Actor code.`)
      if (item.c_sb_source_destination_type === 'CLASS' && !String(item.c_sb_class_code || '').trim()) errors.push(`Data Flow “${item.c_sb_title}” needs a Class code.`)
    }
  }
  return { is_valid: errors.length === 0, errors, initial_count: initialCount, final_count: finalCount, element_count: elements.value.length }
})

watch(elements, () => {
  if (!loading.value && !saving.value) {
    dirty.value = true
    success.value = ''
  }
}, { deep: true, flush: 'sync' })

function createClientId() {
  return `new-${nextClientId++}`
}

function normalizeElement(row) {
  const edges = Array.isArray(row.c_sb_flow_edges) ? row.c_sb_flow_edges : []
  return {
    ...row,
    client_id: String(row.c_sb_id),
    c_sb_description: row.c_sb_description || '',
    c_sb_flow_edges: edges.map(edge => ({
      kind: edge.kind,
      target_client_id: String(edge.target_sb_id),
      guard: edge.guard || ''
    })),
    jump_target_client_id: ''
  }
}

async function loadDiagram() {
  loading.value = true
  error.value = ''
  try {
    const response = await axios.get(
      `/colony/activity-diagrams/${encodeURIComponent(props.record.c_pb_id)}/${encodeURIComponent(props.record.c_sb_id)}`,
      { params: { page_key: props.pageKey } }
    )
    references.value = response.data?.reference_options || { actors: [], classes: [], object_actions: [], usecases: [] }
    baseOrdering.value = Number(response.data?.diagram?.c_sb_ordering || props.record.c_sb_ordering || 0) + 1
    const rows = (response.data?.elements || []).map(normalizeElement)
    const ids = new Set(rows.map(item => item.client_id))
    for (const item of rows) {
      if (item.c_sb_jump_target_id && ids.has(String(item.c_sb_jump_target_id))) {
        item.jump_target_client_id = String(item.c_sb_jump_target_id)
      }
    }
    const orderingNeedsMigration = rows.some((row, index) =>
      Number(row.c_sb_ordering) !== baseOrdering.value + index ||
      row.c_sb_layout_x == null ||
      row.c_sb_layout_y == null ||
      !Array.isArray(row.c_sb_flow_edges)
    )
    elements.value = rows.map((row, index) => ({
      ...row,
      c_sb_ordering: baseOrdering.value + index,
      c_sb_layout_x: Number(row.c_sb_layout_x ?? 0),
      c_sb_layout_y: Number(row.c_sb_layout_y ?? (baseOrdering.value + index) * 120)
    }))
    selectedClientId.value = rows[0]?.client_id || null
    dirty.value = orderingNeedsMigration
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Activity Diagram could not be loaded.'
  } finally {
    loading.value = false
  }
}

function addElement(type) {
  const defaults = {
    INITIAL: { c_sb_title: 'Initial' },
    FINAL: { c_sb_title: 'Final' },
    DATA_FLOW: { c_sb_title: 'Data Flow', c_sb_data_direction: 'INBOUND', c_sb_object_action_code: '', c_sb_source_destination_type: 'ACTOR', c_sb_actor_code: '', c_sb_class_code: null },
    USECASE_REFERENCE: { c_sb_title: 'Use Case Reference', c_sb_inc_ext: 'INCLUDE', c_sb_inc_ext_usecase_id: '' },
    DECISION_POINT: { c_sb_title: 'Decision Point', c_sb_condition_type: 'EXPRESSION', c_sb_condition: '', c_sb_true_jump_code: '' },
    JUMP_CODE: { c_sb_title: 'Jump', c_sb_jump_code: `JUMP-${nextClientId}`, c_sb_jump_target_id: null, jump_target_client_id: '' }
  }
  const item = {
    c_sb_id: null,
    client_id: createClientId(),
    c_sb_type: 'ACTIVITY_DIAGRAM_ELEMENT',
    c_sb_description: '',
    c_sb_ordering: baseOrdering.value + elements.value.length,
    c_sb_layout_y: (baseOrdering.value + elements.value.length) * 120,
    c_sb_element_type: type,
    c_sb_data_direction: null,
    c_sb_object_action_code: null,
    c_sb_source_destination_type: null,
    c_sb_actor_code: null,
    c_sb_class_code: null,
    c_sb_inc_ext: null,
    c_sb_inc_ext_usecase_id: null,
    c_sb_condition_type: null,
    c_sb_condition: null,
    c_sb_true_jump_code: null,
    c_sb_jump_code: null,
    c_sb_jump_target_id: null,
    c_sb_layout_x: 0,
    c_sb_layout_y: baseOrdering.value * 120,
    c_sb_flow_edges: [],
    jump_target_client_id: '',
    ...defaults[type]
  }
  elements.value = [...elements.value, item].map((row, index) => ({ ...row, c_sb_ordering: baseOrdering.value + index, c_sb_layout_y: (baseOrdering.value + index) * 120 }))
  selectedClientId.value = item.client_id
  dirty.value = true
}

function selectElement(item) {
  selectedClientId.value = item.client_id
}

function startDrag(item, event) {
  draggedClientId.value = item.client_id
  event?.dataTransfer?.setData('text/plain', item.client_id)
  if (event?.dataTransfer) event.dataTransfer.effectAllowed = 'move'
}

function dropOn(target) {
  const fromIndex = sortedElements.value.findIndex(item => item.client_id === draggedClientId.value)
  const toIndex = sortedElements.value.findIndex(item => item.client_id === target.client_id)
  if (fromIndex < 0 || toIndex < 0 || fromIndex === toIndex) {
    draggedClientId.value = null
    return
  }
  const rows = [...sortedElements.value]
  const [moved] = rows.splice(fromIndex, 1)
  rows.splice(toIndex, 0, moved)
  elements.value = rows.map((row, index) => ({ ...row, c_sb_ordering: baseOrdering.value + index, c_sb_layout_y: (baseOrdering.value + index) * 120 }))
  selectedClientId.value = moved.client_id
  draggedClientId.value = null
  dirty.value = true
}

function moveSelected(direction) {
  const index = selectedIndex.value
  const next = index + direction
  if (index < 0 || next < 0 || next >= sortedElements.value.length) return
  const rows = [...sortedElements.value]
  const [item] = rows.splice(index, 1)
  rows.splice(next, 0, item)
  elements.value = rows.map((row, rowIndex) => ({ ...row, c_sb_ordering: baseOrdering.value + rowIndex, c_sb_layout_y: (baseOrdering.value + rowIndex) * 120 }))
  dirty.value = true
}

function removeElement(item) {
  if (!item) return
  const removedClientId = item.client_id
  const removedRecordId = item.c_sb_id
  const removedJumpCode = item.c_sb_element_type === 'JUMP_CODE'
    ? String(item.c_sb_jump_code || '').trim()
    : ''

  elements.value = sortedElements.value
    .filter(row => row.client_id !== removedClientId)
    .map((row, index) => {
      const updated = {
        ...row,
        c_sb_ordering: baseOrdering.value + index,
        c_sb_flow_edges: (row.c_sb_flow_edges || []).filter(edge =>
          edge.target_client_id !== removedClientId &&
          (!removedRecordId || Number(edge.target_sb_id) !== Number(removedRecordId))
        )
      }

      if (
        row.jump_target_client_id === removedClientId ||
        (removedRecordId && row.c_sb_jump_target_id === removedRecordId)
      ) {
        updated.c_sb_jump_target_id = null
        updated.jump_target_client_id = ''
      }

      if (
        removedJumpCode &&
        row.c_sb_element_type === 'DECISION_POINT' &&
        String(row.c_sb_true_jump_code || '').trim() === removedJumpCode
      ) {
        updated.c_sb_true_jump_code = ''
      }

      return updated
    })

  selectedClientId.value = elements.value.some(row => row.client_id === selectedClientId.value)
    ? selectedClientId.value
    : (elements.value[0]?.client_id || null)
  dirty.value = true
}

function removeSelected() {
  removeElement(selectedElement.value)
}

function dataEndpointLabel(item) {
  const isActor = item?.c_sb_source_destination_type === 'ACTOR'
  const bucket = isActor ? references.value.actors : references.value.classes
  const code = isActor ? item?.c_sb_actor_code : item?.c_sb_class_code
  return (bucket || []).find(option => option.code === code)?.title || 'PB reference'
}

function objectActionLabel(item) {
  return (references.value.object_actions || [])
    .find(option => option.code === item?.c_sb_object_action_code)?.title || 'Object Action'
}

function elementSummary(item) {
  if (item.c_sb_element_type === 'DATA_FLOW') return `Object Flow · ${item.c_sb_data_direction || ''}`
  if (item.c_sb_element_type === 'USECASE_REFERENCE') return `${item.c_sb_inc_ext || ''} · ${item.c_sb_inc_ext_usecase_id || 'Use Case not selected'}`
  if (item.c_sb_element_type === 'DECISION_POINT') return item.c_sb_condition || 'Condition not defined'
  if (item.c_sb_element_type === 'JUMP_CODE') return item.c_sb_jump_code || 'Jump Code not defined'
  return item.c_sb_element_type === 'INITIAL' ? 'Diagram entry' : 'Diagram exit'
}

function jumpTargetLabel(item) {
  const target = sortedElements.value.find(row => row.client_id === item.jump_target_client_id)
  return target ? `#${target.c_sb_ordering} ${target.c_sb_title}` : 'Not selected'
}

function addFlowEdge() {
  if (!selectedElement.value || !connectionTarget.value || connectionTarget.value === selectedElement.value.client_id) return
  const edges = [...(selectedElement.value.c_sb_flow_edges || [])]
  edges.push({ kind: connectionKind.value, target_client_id: connectionTarget.value, guard: connectionGuard.value.trim() })
  selectedElement.value.c_sb_flow_edges = edges
  connectionTarget.value = ''
  connectionGuard.value = ''
}

function removeFlowEdge(index) {
  if (!selectedElement.value) return
  selectedElement.value.c_sb_flow_edges = (selectedElement.value.c_sb_flow_edges || []).filter((_, edgeIndex) => edgeIndex !== index)
}

function flowTargetLabel(edge) {
  const target = sortedElements.value.find(item => item.client_id === edge.target_client_id)
  return target ? target.c_sb_title : 'Missing target'
}

function umlNodeClass(item) {
  const type = item?.c_sb_element_type
  const temporary = isTemporaryObject(item)
  if (type === 'INITIAL' || type === 'FINAL') return '!min-h-0 !border-0 !bg-transparent !p-2 !shadow-none'
  if (type === 'DECISION_POINT') return 'min-h-0 border-0 bg-transparent p-2 shadow-none'
  if (temporary) return 'rounded-xl border-2 border-dashed border-amber-500 bg-gradient-to-br from-amber-50 to-orange-100 shadow-[0_8px_24px_rgba(245,158,11,.16)] dark:from-amber-950/50 dark:to-orange-950/40'
  return {
    DATA_FLOW: 'rounded-sm border-sky-500 bg-gradient-to-br from-sky-50 to-cyan-100 dark:from-sky-950/70 dark:to-cyan-950/50',
    USECASE_REFERENCE: 'rounded-xl border-indigo-400 bg-gradient-to-br from-indigo-50 to-violet-100 dark:from-indigo-950/70 dark:to-violet-950/50',
    JUMP_CODE: 'rounded-lg border-violet-400 bg-gradient-to-br from-violet-50 to-fuchsia-100 dark:from-violet-950/70 dark:to-fuchsia-950/50'
  }[type] || 'rounded-2xl border-slate-300 bg-gradient-to-br from-white to-slate-100 dark:from-slate-900 dark:to-slate-800'
}

function typeClass(item) {
  const type = item?.c_sb_element_type
  if (isTemporaryObject(item)) return 'bg-amber-200 text-amber-950 dark:bg-amber-900/70 dark:text-amber-100'
  return {
    INITIAL: 'bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-200',
    FINAL: 'bg-rose-100 text-rose-800 dark:bg-rose-950/60 dark:text-rose-200',
    DATA_FLOW: 'bg-sky-50 text-sky-700 dark:bg-sky-950/30 dark:text-sky-300',
    USECASE_REFERENCE: 'bg-indigo-50 text-indigo-700 dark:bg-indigo-950/30 dark:text-indigo-300',
    DECISION_POINT: 'bg-amber-50 text-amber-700 dark:bg-amber-950/30 dark:text-amber-300',
    JUMP_CODE: 'bg-violet-100 text-violet-800 dark:bg-violet-950/50 dark:text-violet-200'
  }[type] || 'bg-slate-100 text-slate-700'
}

function isTemporaryObject(item) {
  if (!item || item.c_sb_element_type !== 'DATA_FLOW') return false
  if (item.c_sb_source_destination_type === 'ACTOR') {
    return references.value.actors.some(option => option.code === item.c_sb_actor_code && option.is_temporary)
  }
  if (item.c_sb_source_destination_type === 'CLASS') {
    return references.value.classes.some(option => option.code === item.c_sb_class_code && option.is_temporary)
  }
  return false
}

async function saveDiagram() {
  if (!dirty.value || saving.value) return
  error.value = ''
  success.value = ''
  saving.value = true
  try {
    const payload = {
      page_key: props.pageKey,
      elements: sortedElements.value.map((item, index) => ({
        ...item,
        c_sb_ordering: baseOrdering.value + index,
        c_sb_jump_target_id: null,
        c_sb_layout_x: Number(item.c_sb_layout_x ?? 0),
        c_sb_layout_y: Number(item.c_sb_layout_y ?? (baseOrdering.value + index) * 120),
        c_sb_flow_edges: (item.c_sb_flow_edges || []).map(edge => ({
          kind: edge.kind,
          target_client_id: edge.target_client_id,
          guard: edge.guard || ''
        })),
        jump_target_client_id: item.jump_target_client_id || null
      }))
    }
    const response = await axios.put(
      `/colony/activity-diagrams/${encodeURIComponent(props.record.c_pb_id)}/${encodeURIComponent(props.record.c_sb_id)}`,
      payload
    )
    references.value = response.data?.reference_options || references.value
    const rows = (response.data?.elements || []).map(normalizeElement)
    const ids = new Set(rows.map(item => item.client_id))
    for (const item of rows) {
      if (item.c_sb_jump_target_id && ids.has(String(item.c_sb_jump_target_id))) {
        item.jump_target_client_id = String(item.c_sb_jump_target_id)
      }
    }
    elements.value = rows
    selectedClientId.value = rows.find(item => item.client_id === selectedClientId.value)?.client_id || rows[0]?.client_id || null
    dirty.value = false
    success.value = 'Activity Diagram saved to Sprint Backlog.'
    emit('saved')
  } catch (err) {
    error.value = err?.response?.data?.detail || err?.message || 'Activity Diagram could not be saved.'
  } finally {
    saving.value = false
  }
}

function zoomIn() { zoomLevel.value = Math.min(2.5, Number((zoomLevel.value + 0.1).toFixed(2))) }
function zoomOut() { zoomLevel.value = Math.max(0.4, Number((zoomLevel.value - 0.1).toFixed(2))) }
function resetZoom() { zoomLevel.value = 1 }
function fitCanvas() {
  const viewport = canvasViewport.value
  const content = canvasContent.value
  if (!viewport || !content) { resetZoom(); return }
  const widthRatio = (viewport.clientWidth - 40) / Math.max(content.scrollWidth, 1)
  const heightRatio = (viewport.clientHeight - 40) / Math.max(content.scrollHeight, 1)
  zoomLevel.value = Math.max(0.4, Math.min(2.5, Number(Math.min(widthRatio, heightRatio, 1).toFixed(2))))
}

function openInquiryForm() {
  inquiryTitle.value = ''
  inquiryDescription.value = ''
  inquiryError.value = ''
  inquiryFormOpen.value = true
}

async function createObjectAction() {
  if (!selectedElement.value || !objectActionTitle.value.trim() || !objectActionDescription.value.trim() || objectActionSaving.value) return
  objectActionSaving.value = true
  objectActionError.value = ''
  try {
    const response = await axios.post(
      `/colony/activity-diagrams/${encodeURIComponent(props.record.c_pb_id)}/${encodeURIComponent(props.record.c_sb_id)}/object-actions`,
      { title: objectActionTitle.value.trim(), description: objectActionDescription.value.trim() },
      { params: { page_key: props.pageKey } }
    )
    const objectAction = response.data
    const options = [...(references.value.object_actions || [])]
    const existingIndex = options.findIndex(option => option.code === objectAction.code)
    const option = { code: objectAction.code, title: objectAction.title, description: objectAction.description }
    if (existingIndex >= 0) options.splice(existingIndex, 1, option)
    else options.unshift(option)
    references.value = { ...references.value, object_actions: options }
    selectedElement.value.c_sb_object_action_code = objectAction.code
    objectActionTitle.value = ''
    objectActionDescription.value = ''
    objectActionFormOpen.value = false
    dirty.value = true
    success.value = objectAction.status === 'CREATED'
      ? 'Object Action created through Colony Table 1 and linked to this Data Flow.'
      : 'Existing Object Action reused and linked to this Data Flow.'
    emit('saved')
  } catch (err) {
    objectActionError.value = err?.response?.data?.detail || err?.message || 'The Object Action could not be created.'
  } finally {
    objectActionSaving.value = false
  }
}

async function createInquiry() {
  if (!selectedElement.value || !inquiryTitle.value.trim() || !inquiryDescription.value.trim() || inquirySaving.value) return
  inquirySaving.value = true
  inquiryError.value = ''
  const objectType = selectedElement.value.c_sb_source_destination_type
  try {
    const response = await axios.post(
      `/colony/activity-diagrams/${encodeURIComponent(props.record.c_pb_id)}/${encodeURIComponent(props.record.c_sb_id)}/inquiries`,
      { object_type: objectType, title: inquiryTitle.value.trim(), description: inquiryDescription.value.trim() },
      { params: { page_key: props.pageKey } }
    )
    const inquiry = response.data
    const bucket = objectType === 'ACTOR' ? 'actors' : 'classes'
    const options = references.value[bucket] || []
    const existingIndex = options.findIndex(option => option.code === inquiry.code)
    const option = { ...inquiry, inquiry: objectType === 'ACTOR' ? 'Actor (Requirements)' : 'Class (Required Object)' }
    if (existingIndex >= 0) options.splice(existingIndex, 1, option)
    else options.unshift(option)
    references.value = { ...references.value, [bucket]: options }
    if (objectType === 'ACTOR') selectedElement.value.c_sb_actor_code = inquiry.code
    else selectedElement.value.c_sb_class_code = inquiry.code
    inquiryFormOpen.value = false
    dirty.value = true
    emit('saved')
    success.value = inquiry.status === 'CREATED'
      ? 'Shared PB inquiry created and linked as a temporary reference.'
      : 'An existing shared PB inquiry was reused and linked to this diagram.'
  } catch (err) {
    inquiryError.value = err?.response?.data?.detail || err?.message || 'The PB inquiry could not be created.'
  } finally {
    inquirySaving.value = false
  }
}

async function refreshReferenceOptions() {
  if (loading.value || saving.value || inquirySaving.value) return
  try {
    const response = await axios.get(
      `/colony/activity-diagrams/${encodeURIComponent(props.record.c_pb_id)}/${encodeURIComponent(props.record.c_sb_id)}`,
      { params: { page_key: props.pageKey } }
    )
    if (response.data?.reference_options) references.value = response.data.reference_options
  } catch {
    // Keep the last known reference list when background refresh is temporarily unavailable.
  }
}

function handleWindowFocus() { refreshReferenceOptions() }

function requestClose() {
  if (dirty.value && !window.confirm('There are unsaved changes. Close without saving?')) return
  emit('close')
}

onMounted(async () => {
  await loadDiagram()
  referenceRefreshTimer = window.setInterval(refreshReferenceOptions, 30000)
  window.addEventListener('focus', handleWindowFocus)
})
onUnmounted(() => {
  if (referenceRefreshTimer) window.clearInterval(referenceRefreshTimer)
  window.removeEventListener('focus', handleWindowFocus)
})
</script>

<style scoped>
.designer-input {
  width: 100%;
  border: 1px solid var(--pulsar-level-border);
  border-radius: 0.5rem;
  background: var(--pulsar-level-surface);
  color: var(--pulsar-level-text);
  padding: 0.5rem 0.75rem;
  font-size: 0.75rem;
  outline: none;
}
.designer-input:focus {
  border-color: var(--pulsar-level-accent);
}
</style>
