<!--
File: Pulsar/frontend/src/components/common/function_result_action_toolbar.vue
Description: Shared actions for metadata-driven Function result presentation.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <div class="result-action-toolbar" role="toolbar">
    <button v-if="actionEnabled('copy')" type="button" class="result-action" :title="labels.copy" :aria-label="labels.copy" @click="copyResult">
      <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg>
    </button>
    <button v-if="actionEnabled('print')" type="button" class="result-action" :title="labels.print" :aria-label="labels.print" @click="printResult">
      <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 9V3h12v6M6 18H4a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2M6 14h12v7H6z"/></svg>
    </button>
    <button v-if="showRawToggle && actionEnabled('raw_json')" type="button" class="result-action json-action" :class="{ active: modelValue }" :aria-pressed="modelValue" :title="labels.rawJson" @click="$emit('update:modelValue', !modelValue)">JSON</button>
  </div>
</template>
<script setup>
import { ref, watch } from 'vue'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  data: { type: [Object, Array, String, Number, Boolean], default: null },
  title: { type: String, default: '' },
  displayType: { type: String, default: 'json' },
  copyText: { type: String, default: '' },
  modelValue: { type: Boolean, default: false },
  showRawToggle: { type: Boolean, default: true },
  actions: { type: [Array, Object], default: null },
  presentation: { type: Object, default: () => ({}) }
})
defineEmits(['update:modelValue'])
const { translate, currentLanguage } = useTranslation()
const labels = ref({ copy: 'Copy result', print: 'Print result', rawJson: 'Raw JSON' })
watch(currentLanguage, async language => {
  const keys = {
    copy: 'pulsar.function_result.copy_result',
    print: 'pulsar.function_result.print_result',
    rawJson: 'pulsar.function_result.raw_json'
  }
  const entries = await Promise.all(Object.entries(keys).map(async ([name, key]) => [name, await translate(key, language)]))
  if (language === currentLanguage.value) {
    labels.value = Object.fromEntries(entries.map(([name, value]) => {
      const fallback = { copy: 'Copy result', print: 'Print result', rawJson: 'Raw JSON' }[name]
      return [name, !value || value === keys[name] ? fallback : value]
    }))
  }
}, { immediate: true })

function actionEnabled(action) {
  const configured = props.actions ?? props.presentation?.toolbar?.actions ?? props.presentation?.actions
  if (Array.isArray(configured)) return configured.includes(action)
  if (configured && typeof configured === 'object' && Object.prototype.hasOwnProperty.call(configured, action)) {
    return configured[action] === true
  }
  return true
}

function valueText(value) {
  if (value === null || value === undefined) return ''
  return typeof value === 'object' ? JSON.stringify(value, null, 2) : String(value)
}
function columnsFor(rows) {
  const configured = props.presentation?.columns
  return Array.isArray(configured) && configured.length
    ? configured.map(column => typeof column === 'string' ? column : column.field).filter(Boolean)
    : [...new Set(rows.flatMap(row => Object.keys(row || {})))]
}
function tableText(rows) {
  const columns = columnsFor(rows)
  return [columns.join('\t'), ...rows.map(row => columns.map(key => valueText(row?.[key]).replace(/[\r\n]+/g, ' ')).join('\t'))].join('\n')
}
function serializedResult() {
  if (props.copyText) return props.copyText
  const rows = Array.isArray(props.data) ? props.data : [props.data]
  if (props.displayType === 'table' && rows.length && rows.every(row => row && typeof row === 'object' && !Array.isArray(row))) return tableText(rows)
  if (props.displayType === 'text' || props.displayType === 'value') return valueText(props.data)
  return JSON.stringify(props.data, null, 2)
}
async function copyResult() {
  const value = serializedResult()
  try {
    if (navigator.clipboard?.writeText) {
      await navigator.clipboard.writeText(value)
      return
    }
  } catch {
    // Continue with the compatibility clipboard path.
  }
  const field = document.createElement('textarea')
  field.value = value
  field.setAttribute('readonly', '')
  field.style.position = 'fixed'
  field.style.opacity = '0'
  document.body.appendChild(field)
  field.select()
  const copied = document.execCommand('copy')
  field.remove()
  if (!copied) console.error('Function result could not be copied.')
}
function escapeHtml(value) {
  return String(value ?? '').replace(/[&<>"']/g, character => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
  })[character])
}
function printResult() {
  const popup = window.open('', '_blank', 'width=1100,height=800')
  if (!popup) {
    window.print()
    return
  }
  const rows = Array.isArray(props.data) ? props.data : [props.data]
  const isTable = props.displayType === 'table' && rows.every(row => row && typeof row === 'object' && !Array.isArray(row))
  const columns = isTable ? columnsFor(rows) : []
  const printableText = (props.copyText || valueText(props.data))\n    .replace(/^#{1,6}\\s+/gm, '')\n    .replace(/\\*\\*(.*?)\\*\\*/g, '$1')\n    .replace(/^\\s*[-*]\\s+/gm, '• ')\n  const content = isTable\n    ? '<table><thead><tr>' + columns.map(column => '<th>' + escapeHtml(column) + '</th>').join('') + '</tr></thead><tbody>' +
      rows.map(row => '<tr>' + columns.map(column => '<td>' + escapeHtml(valueText(row?.[column])) + '</td>').join('') + '</tr>').join('') + '</tbody></table>'
    : '<pre>' + escapeHtml(printableText) + '</pre>'
  popup.document.open()
  popup.document.write('<!doctype html><html><head><meta charset="utf-8"><title>' + escapeHtml(props.title || 'Function result') + '</title><style>body{font:13px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;color:#172033;padding:24px;direction:auto}pre{white-space:pre-wrap;overflow-wrap:anywhere;font:inherit}table{width:100%;border-collapse:collapse;table-layout:auto}th,td{padding:8px;border:1px solid #dbe2ea;text-align:start;vertical-align:top;overflow-wrap:anywhere}th{background:#eef2f7}tr:nth-child(even){background:#f8fafc}@page{margin:15mm}thead{display:table-header-group}tr{break-inside:avoid}</style></head><body><h1>' + escapeHtml(props.title || 'Function result') + '</h1>' + content + '</body></html>')
  popup.document.close()
  popup.focus()
  popup.print()
}
</script>
<style scoped>
.result-action-toolbar{display:inline-flex;align-items:center;gap:.35rem;flex-wrap:wrap}
.result-action{display:inline-flex;align-items:center;justify-content:center;min-width:2rem;height:2rem;padding:.35rem .55rem;border:1px solid var(--border-color,#cbd5e1);border-radius:.5rem;background:var(--surface-secondary,#f8fafc);color:var(--text-secondary,#475569);font-size:.7rem;font-weight:700;cursor:pointer;transition:all .15s ease}
.result-action:hover,.result-action.active{border-color:var(--chart-color,#2563eb);background:var(--hover-background,#eff6ff);color:var(--chart-color,#1d4ed8)}
.result-action svg{width:1rem;height:1rem;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
.result-action:focus-visible{outline:2px solid var(--chart-color,#2563eb);outline-offset:2px}
@media print{.result-action-toolbar{display:none!important}}
</style>
