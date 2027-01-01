<!-- ===============================================
File: frontend/src/components/field_expander.vue
Description: Universal large-field viewer/editor for PULSAR runtime
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
============================================== -->

<script setup>
import {
  ref,
  computed,
  watch,
  onMounted,
  onBeforeUnmount
} from 'vue'

import {
  darkMode,
  language
} from '@/stores/uiStore'

import { marked } from 'marked'
import DOMPurify from 'dompurify'

marked.setOptions({
  gfm: true,
  breaks: true
})

// --------------------------------------------------
// Props
// --------------------------------------------------

const props = defineProps({
  modelValue: {
    type: [String, Number, Boolean, Object, Array],
    default: ''
  },

  label: {
    type: String,
    default: ''
  },

  mode: {
    type: String,
    default: 'view'
  },

  open: {
    type: Boolean,
    default: false
  },

  contentFormat: {
    type: String,
    default: 'TEXT'
  },

  isRtl: {
    type: Boolean,
    default: false
  }
})

// --------------------------------------------------
// Emits
// --------------------------------------------------

const emit = defineEmits([
  'update:modelValue',
  'update:open',
  'save',
  'close'
])

// --------------------------------------------------
// State
// --------------------------------------------------

const localValue = ref(
  normalizeValue(props.modelValue)
)

// --------------------------------------------------
// Computed
// --------------------------------------------------

const directionOverride = ref(null)

// Detect the first strong character direction in the actual field content.
// Browser dir="auto" remains responsible for mixed-direction text layout.
const directionSource = computed(() => {
  return isEditable.value
    ? localValue.value
    : displayValue.value
})

const detectedIsRtl = computed(() => {
  const value = directionSource.value || ''

  for (const character of value) {
    if (/[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]/u.test(character)) {
      return true
    }

    if (/[A-Za-z\u00C0-\u02AF\u0370-\u058F]/u.test(character)) {
      return false
    }
  }

  return props.isRtl === true
})

const resolvedIsRtl = computed(
  () => directionOverride.value ?? detectedIsRtl.value
)

const resolvedDirection = computed(() => {
  if (directionOverride.value === null) {
    return 'auto'
  }

  return directionOverride.value ? 'rtl' : 'ltr'
})

const directionToggleTitle = computed(() => {
  if (language.value === 'fa') {
    return resolvedIsRtl.value
      ? 'تغییر جهت به چپ‌به‌راست'
      : 'تغییر جهت به راست‌به‌چپ'
  }

  return resolvedIsRtl.value
    ? 'Switch direction to LTR'
    : 'Switch direction to RTL'
})

function toggleDirection() {
  directionOverride.value = !resolvedIsRtl.value
}

const normalizedMode = computed(() => {
  return String(
    props.mode || 'view'
  ).toLowerCase()
})

const isEditable = computed(() => {
  return [
    'insert',
    'update',
    'edit'
  ].includes(
    normalizedMode.value
  )
})

const displayValue = computed(() => {
  return normalizeValue(
    props.modelValue
  )
})

const isMarkdown = computed(() => {
  return String(props.contentFormat || 'TEXT').toUpperCase() === 'MARKDOWN'
})

const renderedMarkdown = computed(() => {
  if (!isMarkdown.value) {
    return ''
  }

  const source = isEditable.value
    ? localValue.value
    : displayValue.value
  const html = marked.parse(source)
  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true }
  })
})

const markdownPreview = ref(true)

watch(
  () => [props.open, props.contentFormat],
  ([open]) => {
    if (open) {
      markdownPreview.value = true
      localValue.value = normalizeValue(props.modelValue)
      directionOverride.value = null
    }
  }
)

// --------------------------------------------------
// Value normalization
// --------------------------------------------------

function normalizeValue(value) {
  if (
    value === null ||
    value === undefined
  ) {
    return ''
  }

  if (
    typeof value === 'object'
  ) {
    try {
      return JSON.stringify(
        value,
        null,
        2
      )
    } catch {
      return String(value)
    }
  }

  return String(value)
}

// --------------------------------------------------
// Synchronize value
// --------------------------------------------------

watch(
  () => props.modelValue,
  value => {
    localValue.value =
      normalizeValue(value)
  }
)

// --------------------------------------------------
// Open / Close
// --------------------------------------------------

function close() {
  emit(
    'update:open',
    false
  )

  emit('close')
}

function save() {
  emit(
    'update:modelValue',
    localValue.value
  )

  emit(
    'save',
    localValue.value
  )

  close()
}

// --------------------------------------------------
// Keyboard
// --------------------------------------------------

function onKeydown(event) {
  if (!props.open) {
    return
  }

  if (
    event.key === 'Escape'
  ) {
    event.preventDefault()
    close()
    return
  }

  if (
    event.ctrlKey &&
    event.key === 'Enter' &&
    isEditable.value
  ) {
    event.preventDefault()
    save()
  }
}

// --------------------------------------------------
// Lifecycle
// --------------------------------------------------

onMounted(() => {
  window.addEventListener(
    'keydown',
    onKeydown
  )
})

onBeforeUnmount(() => {
  window.removeEventListener(
    'keydown',
    onKeydown
  )
})
</script>

<template>
  <Teleport to="body">
    <div
      v-if="open"
      :class="{ dark: darkMode }"
      :dir="resolvedDirection"
      class="fixed inset-0 z-[200] flex items-center justify-center bg-slate-950/45 p-3 backdrop-blur-[2px]"
      @mousedown.self="close"
    >
      <div
        class="flex max-h-[92vh] w-full max-w-5xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl"
        role="dialog"
        aria-modal="true"
      >
        <!-- Header -->
        <div
          class="flex shrink-0 items-center justify-between border-b border-border px-4 py-3"
        >
          <div
            class="min-w-0 text-sm font-semibold text-label"
          >
            {{ label || 'Field' }}
          </div>

          <div class="flex items-center gap-2">
            <button
              type="button"
              class="flex h-8 w-8 items-center justify-center rounded-lg border border-border text-muted transition-colors hover:bg-hover hover:text-input focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
              :title="directionToggleTitle"
              :aria-label="directionToggleTitle"
              :aria-pressed="directionOverride !== null"
              @click="toggleDirection"
            >
              <svg
                v-if="resolvedIsRtl"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="1.8"
                stroke-linecap="round"
                stroke-linejoin="round"
                class="h-4 w-4"
                aria-hidden="true"
              >
                <path d="M4 6h16M4 10h11M4 14h16M4 18h11" />
              </svg>
              <svg
                v-else
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="1.8"
                stroke-linecap="round"
                stroke-linejoin="round"
                class="h-4 w-4"
                aria-hidden="true"
              >
                <path d="M4 6h16M9 10h11M4 14h16M9 18h11" />
              </svg>
            </button>

            <button
              type="button"
              class="flex h-8 w-8 items-center justify-center rounded-lg text-muted transition-colors hover:bg-hover hover:text-input"
              title="Close"
              aria-label="Close"
              @click="close"
            >
              ×
            </button>
          </div>
        </div>

        <!-- Content -->
        <div
          class="min-h-0 flex-1 overflow-y-auto p-4"
        >
          <div
            v-if="isMarkdown && isEditable"
            class="mb-3 flex items-center gap-2"
            role="tablist"
            aria-label="Markdown editor mode"
          >
            <button
              type="button"
              class="rounded-lg px-3 py-1.5 text-xs font-medium transition-colors"
              :class="markdownPreview ? 'bg-primary text-white' : 'bg-hover text-label'"
              role="tab"
              :aria-selected="markdownPreview"
              @click="markdownPreview = true"
            >
              {{ language === 'fa' ? 'پیش‌نمایش' : 'Preview' }}
            </button>
            <button
              type="button"
              class="rounded-lg px-3 py-1.5 text-xs font-medium transition-colors"
              :class="!markdownPreview ? 'bg-primary text-white' : 'bg-hover text-label'"
              role="tab"
              :aria-selected="!markdownPreview"
              @click="markdownPreview = false"
            >
              {{ language === 'fa' ? 'ویرایش Markdown' : 'Edit Markdown' }}
            </button>
          </div>

          <textarea
            v-if="isEditable && (!isMarkdown || !markdownPreview)"
            v-model="localValue"
            :dir="resolvedDirection"
            class="min-h-[55vh] w-full resize-y rounded-xl border border-border bg-input p-3 text-start text-sm leading-6 text-input outline-none focus:border-primary"
            spellcheck="false"
            autofocus
          />

          <article
            v-else-if="isMarkdown"
            :dir="resolvedDirection"
            class="markdown-content min-h-[55vh] w-full break-words rounded-xl border border-border bg-input p-5 text-start text-sm leading-7 text-input"
            v-html="renderedMarkdown"
          />

          <div
            v-else
            :dir="resolvedDirection"
            class="min-h-[55vh] w-full whitespace-pre-wrap break-words rounded-xl border border-border bg-input p-3 text-start text-sm leading-6 text-input"
          >
            {{ displayValue }}
          </div>
        </div>

        <!-- Footer -->
        <div
          class="flex shrink-0 items-center justify-end gap-2 border-t border-border px-4 py-3"
        >
          <button
            type="button"
            class="rounded-lg border border-border px-4 py-2 text-sm text-label transition-colors hover:bg-hover"
            @click="close"
          >
            {{ language === 'fa'
              ? 'بستن'
              : 'Close'
            }}
          </button>

          <button
            v-if="isEditable"
            type="button"
            class="rounded-lg px-4 py-2 text-sm font-medium text-white transition-colors"
            style="background:var(--color-primary)"
            @click="save"
          >
            {{ language === 'fa'
              ? 'ذخیره'
              : 'Save'
            }}
          </button>
        </div>
      </div>
    </div>
  </Teleport>
</template>

<style scoped>
.markdown-content :deep(h1),
.markdown-content :deep(h2),
.markdown-content :deep(h3),
.markdown-content :deep(h4) {
  margin: 1.1em 0 0.55em;
  font-weight: 700;
  line-height: 1.35;
}

.markdown-content :deep(h1) { font-size: 1.45rem; }
.markdown-content :deep(h2) { font-size: 1.25rem; }
.markdown-content :deep(h3) { font-size: 1.1rem; }

.markdown-content :deep(p) { margin: 0.65em 0; }
.markdown-content :deep(ul) { list-style: disc; padding-inline-start: 1.5rem; margin: 0.65em 0; }
.markdown-content :deep(ol) { list-style: decimal; padding-inline-start: 1.5rem; margin: 0.65em 0; }
.markdown-content :deep(blockquote) {
  border-inline-start: 3px solid var(--color-primary);
  margin: 0.8em 0;
  padding-inline-start: 0.9rem;
  color: var(--color-muted);
}
.markdown-content :deep(pre) {
  overflow-x: auto;
  border: 1px solid var(--color-border);
  border-radius: 0.65rem;
  padding: 0.9rem;
  background: var(--color-panel);
  direction: ltr;
  text-align: left;
}
.markdown-content :deep(code) {
  border-radius: 0.25rem;
  background: var(--color-hover);
  padding: 0.1rem 0.25rem;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
}
.markdown-content :deep(pre code) { background: transparent; padding: 0; }
.markdown-content :deep(table) { width: 100%; border-collapse: collapse; margin: 0.8em 0; }
.markdown-content :deep(th),
.markdown-content :deep(td) { border: 1px solid var(--color-border); padding: 0.45rem 0.65rem; text-align: start; }
.markdown-content :deep(th) { background: var(--color-hover); font-weight: 700; }
.markdown-content :deep(a) { color: var(--color-primary); text-decoration: underline; }
.markdown-content :deep(hr) { border-color: var(--color-border); margin: 1rem 0; }
</style>

<!--
Important Learning Points:
1. The component is completely metadata-independent.
2. No field-specific option is required.
3. Editability is determined only by the existing field mode.
4. Mode matching is case-insensitive.
5. View/list/delete modes are rendered as read-only content.
6. Insert/update/edit modes use a large textarea editor.
7. Long content has independent vertical scrolling.
8. The component detects the first strong text direction and uses browser bidirectional auto-layout for mixed content.
9. Field-level is_rtl metadata is used only when content has no strong direction.
10. Manual RTL/LTR override takes precedence over automatic detection.
11. Escape closes the viewer/editor.
12. Ctrl+Enter saves editable content.
13. The component is reusable by both Dynamic Grid and Dynamic Form.
-->