<!--
 File: frontend/src/components/colony/ColonyActivityDesigner.vue
 Description: Entry shell for the SB-backed Colony Activity Designer
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <Teleport to="body">
    <div
      class="fixed inset-0 z-[120] flex items-center justify-center bg-slate-950/60 p-2 backdrop-blur-[2px] sm:p-4"
      role="presentation"
      @click.self="emit('close')"
    >
      <section
        class="flex h-[min(94vh,900px)] w-full max-w-[1500px] flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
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
              <h2 id="colony-activity-designer-title" class="truncate text-sm font-semibold text-label">
                Colony Activity Designer
              </h2>
              <p class="truncate text-[11px] text-muted">
                {{ props.record?.c_sb_title || 'Activity Diagram' }}
              </p>
            </div>
          </div>
          <button
            type="button"
            class="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-muted transition hover:bg-hover hover:text-label"
            aria-label="Close Colony Activity Designer"
            title="Close"
            @click="emit('close')"
          >
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4" aria-hidden="true">
              <path d="m6 6 12 12M18 6 6 18" />
            </svg>
          </button>
        </header>

        <div class="flex shrink-0 flex-wrap items-center gap-x-5 gap-y-2 border-b border-border bg-panel px-4 py-2 text-[11px] text-muted">
          <span><strong class="font-semibold text-label">Product Backlog:</strong> {{ props.record?.c_pb_id }}</span>
          <span><strong class="font-semibold text-label">Diagram SB ID:</strong> {{ props.record?.c_sb_id }}</span>
          <span><strong class="font-semibold text-label">Code:</strong> {{ props.record?.c_sb_code }}</span>
        </div>

        <main class="flex min-h-0 flex-1 flex-col bg-slate-50/70 p-3 dark:bg-slate-950/30">
          <div class="flex min-h-0 flex-1 items-center justify-center rounded-xl border border-dashed border-border bg-panel">
            <div class="mx-auto max-w-lg px-6 py-10 text-center">
              <div class="mx-auto mb-4 flex h-14 w-14 items-center justify-center rounded-2xl bg-primary/10 text-primary">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" class="h-7 w-7" aria-hidden="true">
                  <rect x="2.5" y="3" width="6" height="6" rx="1" />
                  <rect x="15.5" y="15" width="6" height="6" rx="1" />
                  <path d="M8.5 6h7v12h-7M15.5 18H8.5M5.5 9v6h10" />
                  <path d="m13 4 2.5 2-2.5 2" />
                </svg>
              </div>
              <h3 class="text-sm font-semibold text-label">Designer workspace</h3>
              <p class="mt-2 text-xs leading-6 text-muted">
                The Activity Designer entry point is connected to this Sprint Backlog record.
                The graphical canvas and SB-backed element editing will be implemented in the next step.
              </p>
              <p class="mt-3 text-[11px] text-muted">
                Source of truth: pulsar.t_cln_sprint_backlog · Scope: c_pb_id = {{ props.record?.c_pb_id }}
              </p>
            </div>
          </div>
        </main>

        <footer class="flex shrink-0 justify-end border-t border-border px-4 py-3">
          <button
            type="button"
            class="rounded-lg border border-border px-4 py-2 text-xs font-semibold text-label transition hover:bg-hover"
            @click="emit('close')"
          >
            Close
          </button>
        </footer>
      </section>
    </div>
  </Teleport>
</template>

<script setup>
const props = defineProps({
  record: {
    type: Object,
    required: true
  }
})

const emit = defineEmits(['close'])
</script>
