<!-- ===============================================
File: frontend/src/components/support/SupportFeedbackPanel.vue
Description: Minimal asynchronous support and feedback inbox
In collaboration with GPT4 Chat Assistant: Bahram
=============================================== -->
<template>
  <div
    v-if="modelValue"
    class="fixed inset-0 z-[90] flex items-center justify-center bg-black/40 p-3"
    @click.self="close"
  >
    <section class="support-panel flex max-h-[calc(100dvh-1.5rem)] w-full max-w-2xl flex-col overflow-hidden rounded-2xl border border-border bg-panel shadow-2xl">
      <header class="flex items-center justify-between border-b border-border px-5 py-4">
        <div>
          <h2 class="text-base font-semibold text-label">
            {{ isInbox ? tr('support.inbox.title') : tr('support.title') }}
          </h2>
          <p class="mt-1 text-xs text-muted">
            {{ isInbox ? tr('support.inbox.subtitle') : tr('support.subtitle') }}
          </p>
        </div>
        <button class="support-close" type="button"  :aria-label="tr('support.close')" @click="close">×</button>
      </header>

      <div class="min-h-0 flex-1 overflow-y-auto">
      <div v-if="errorMessage" class="mx-5 mt-4 rounded-lg border border-red-300 bg-red-50 px-3 py-2 text-sm text-red-700">
        {{ errorMessage }}
      </div>

      <div v-if="!isInbox" class="flex gap-2 border-b border-border px-5 pt-3">
        <button class="support-tab" :class="{ active: activeTab === 'new' }" @click="activeTab = 'new'">{{ tr('support.new_report') }}</button>
        <button class="support-tab" :class="{ active: activeTab === 'mine' }" @click="loadMine">{{ tr('support.my_reports') }}</button>
      </div>

      <div v-if="!isInbox && activeTab === 'new'" class="space-y-3 p-5">
        <textarea
          v-model="reportText"
          rows="5"
          maxlength="12000"
          class="support-textarea"
           :placeholder="tr('support.report.placeholder')"
          @paste="handlePaste"
        ></textarea>
        <div class="flex flex-wrap items-center justify-between gap-2">
          <div class="text-xs text-muted">{{ tr('support.paste_hint') }}</div>
          <span class="text-xs text-muted">{{ reportText.length }}/12000</span>
        </div>
        <div v-if="captureStatus" class="text-xs text-muted">{{ captureStatus }}</div>
        <div v-if="imagePreview" class="relative inline-block max-w-full">
          <img :src="imagePreview"  :alt="tr('support.attachment_preview')" class="max-h-56 max-w-full rounded-lg border border-border object-contain" />
          <button type="button" class="support-remove-image"  :aria-label="tr('support.remove_image')" @click="clearImage">×</button>
        </div>
        <div class="flex justify-end">
          <button class="support-primary" :disabled="sending || !reportText.trim()" @click="submitReport">
            {{ sending ? tr('support.sending') : tr('support.send_report') }}
            <span aria-hidden="true">➤</span>
          </button>
        </div>
      </div>

      <div v-else-if="!isInbox" class="max-h-[65vh] space-y-2 overflow-y-auto p-5">
        <div v-if="loading" class="py-8 text-center text-sm text-muted">{{ tr('support.loading_reports') }}</div>
        <div v-else-if="!myReports.length" class="py-8 text-center text-sm text-muted">{{ tr('support.no_reports') }}</div>
        <button
          v-for="item in myReports"
          :key="item.request_id"
          type="button"
          class="support-list-item"
          @click="openMyReport(item)"
        >
          <div class="flex items-center justify-between gap-3">
            <strong class="text-sm text-label">#{{ item.request_no }} · {{ statusLabel(item.request_status) }}</strong>
            <span v-if="item.request_status === 'ANSWERED' && !item.seen_at" class="h-2 w-2 rounded-full bg-blue-500"></span>
          </div>
          <p class="mt-1 line-clamp-2 text-left text-sm text-muted">{{ item.report_text }}</p>
          <span class="mt-2 block text-left text-[11px] text-muted">{{ formatDate(item.created_at) }}</span>
        </button>
      </div>

      <div v-if="selectedReport && !isInbox" class="border-t border-border p-5">
        <div class="mb-2 flex items-center justify-between">
          <strong class="text-sm text-label">Report #{{ selectedReport.request_no }}</strong>
          <button class="text-xs text-muted underline" @click="selectedReport = null">{{ tr('support.close_details') }}</button>
        </div>
        <p class="whitespace-pre-wrap text-sm text-label">{{ selectedReport.report_text }}</p>
        <div v-for="item in reportAttachmentUrls" :key="item.attachment_id" class="mt-3">
          <img :src="item.url"  :alt="tr('support.report_attachment')" class="max-h-56 max-w-full rounded-lg border border-border object-contain" />
        </div>
        <div v-if="selectedReport.response_text" class="mt-4 rounded-lg bg-surface p-3">
          <strong class="text-xs text-label">{{ tr('support.response') }}</strong>
          <p class="mt-2 whitespace-pre-wrap text-sm text-label">{{ selectedReport.response_text }}</p>
          <div v-for="item in responseAttachmentUrls" :key="item.attachment_id" class="mt-3">
            <img :src="item.url"  :alt="tr('support.support_attachment')" class="max-h-56 max-w-full rounded-lg border border-border object-contain" />
          </div>
        </div>
        <div v-if="selectedReport.request_status === 'ANSWERED'" class="mt-3 flex justify-end">
          <button class="support-primary" @click="archiveReport">{{ tr('support.archive_report') }}</button>
        </div>
      </div>

      <div v-if="isInbox" class="grid h-full min-h-0 grid-cols-1 md:grid-cols-[minmax(0,0.9fr)_minmax(0,1.1fr)]">
        <div class="h-full min-h-0 space-y-2 overflow-y-auto border-b border-border p-3 md:border-b-0 md:border-r">
          <div v-if="loading" class="py-8 text-center text-sm text-muted">{{ tr('support.inbox.loading') }}</div>
          <div v-else-if="!inbox.length" class="py-8 text-center text-sm text-muted">{{ tr('support.inbox.empty') }}</div>
          <button v-for="item in inbox" :key="item.request_id" class="support-list-item" @click="openInboxReport(item)">
            <strong class="text-xs text-label">#{{ item.request_no }} · {{ statusLabel(item.request_status) }}</strong>
            <p class="mt-1 text-left text-xs text-muted">{{ item.owner_email }}</p>
            <p class="mt-1 line-clamp-2 text-left text-sm text-muted">{{ item.report_text }}</p>
          </button>
        </div>
        <div class="min-h-0 space-y-3 overflow-y-auto p-4">
          <div v-if="!selectedReport" class="flex h-full items-center justify-center text-center text-sm text-muted">{{ tr('support.inbox.select_report') }}</div>
          <template v-else>
            <div>
              <strong class="text-sm text-label">Report #{{ selectedReport.request_no }}</strong>
              <p class="mt-1 text-xs text-muted">{{ selectedReport.owner_email }} · {{ selectedReport.page_key || tr('support.no_page_context') }}</p>
            </div>
            <p class="max-h-40 overflow-y-auto whitespace-pre-wrap rounded-lg bg-surface p-3 text-sm text-label">{{ selectedReport.report_text }}</p>
            <div v-for="item in reportAttachmentUrls" :key="item.attachment_id">
              <img :src="item.url" alt="Report attachment" class="max-h-40 max-w-full rounded-lg border border-border object-contain" />
            </div>
            <div v-if="selectedReport.response_text" class="rounded-lg border border-border p-3">
              <strong class="text-xs text-label">{{ tr('support.response_recorded') }}</strong>
              <p class="mt-2 whitespace-pre-wrap text-sm text-label">{{ selectedReport.response_text }}</p>
              <div v-for="item in responseAttachmentUrls" :key="item.attachment_id" class="mt-2">
                <img :src="item.url" alt="Support attachment" class="max-h-40 max-w-full rounded-lg border border-border object-contain" />
              </div>
            </div>
            <template v-else>
              <textarea v-model="responseText" rows="4" class="support-textarea"  :placeholder="tr('support.response.placeholder')" @paste="handlePaste"></textarea>
              <div v-if="imagePreview" class="relative inline-block max-w-full">
                <img :src="imagePreview"  :alt="tr('support.attachment_preview')" class="max-h-40 max-w-full rounded-lg border border-border object-contain" />
                <button type="button" class="support-remove-image" @click="clearImage">×</button>
              </div>
              <div class="flex justify-end">
                <button class="support-primary" :disabled="sending || !responseText.trim()" @click="submitResponse">
                  {{ sending ? tr('support.sending') : tr('support.send_response') }}
                </button>
              </div>
            </template>
            <div class="flex flex-wrap gap-2 border-t border-border pt-3">
              <button v-if="selectedReport.request_status === 'OPEN'" class="support-secondary" @click="changeStatus('IN_PROGRESS')">{{ tr('support.mark_in_progress') }}</button>
              <button v-if="selectedReport.request_status !== 'CLOSED'" class="support-secondary" @click="changeStatus('CLOSED')">{{ tr('support.close_report') }}</button>
              <button v-if="selectedReport.request_status === 'CLOSED'" class="support-secondary" @click="changeStatus('OPEN')">{{ tr('support.reopen') }}</button>
            </div>
          </template>
        </div>
      </div>
      </div>
    </section>
  </div>
</template>

<script setup>
import { computed, nextTick, onBeforeUnmount, ref, watch } from 'vue'
import html2canvas from 'html2canvas'
import axios from '@/utils/axiosInstance'
import { useTranslation } from '@/composables/useTranslation'

const props = defineProps({
  modelValue: { type: Boolean, default: false },
  mode: { type: String, default: 'user' },
  pageKey: { type: String, default: '' },
  pageTitle: { type: String, default: '' },
  pageContext: { type: Object, default: () => ({}) }
})
const emit = defineEmits(['update:modelValue'])

const { translate, currentLanguage } = useTranslation()
const translations = ref({})
let translationLoadVersion = 0

const translationKeys = [
  'support.title', 'support.inbox.title', 'support.subtitle', 'support.inbox.subtitle',
  'support.close', 'support.new_report', 'support.my_reports', 'support.report.placeholder',
  'support.paste_hint', 'support.sending', 'support.send_report', 'support.loading_reports',
  'support.no_reports', 'support.close_details', 'support.response', 'support.archive_report',
  'support.inbox.loading', 'support.inbox.empty', 'support.inbox.select_report',
  'support.response_recorded', 'support.response.placeholder', 'support.send_response',
  'support.mark_in_progress', 'support.close_report', 'support.reopen',
  'support.attachment_preview', 'support.remove_image', 'support.report_attachment',
  'support.support_attachment', 'support.no_page_context', 'support.status.OPEN', 'support.status.IN_PROGRESS',
  'support.status.ANSWERED', 'support.status.CLOSED',
  'support.screenshot.unavailable',
  'support.screenshot.preparing',
  'support.screenshot.encoding_failed',
  'support.screenshot.too_large',
  'support.screenshot.prepared',
  'support.image.invalid_type',
  'support.image.too_large',
  'support.error.send_report',
  'support.error.load_reports',
  'support.error.open_report',
  'support.error.archive_report',
  'support.error.load_inbox',
  'support.error.send_response',
  'support.error.change_status'
]

async function loadTranslations() {
  const version = ++translationLoadVersion
  const entries = await Promise.all(translationKeys.map(async key => [key, await translate(key, currentLanguage.value)]))
  if (version === translationLoadVersion) translations.value = Object.fromEntries(entries)
}

function tr(key) {
  return translations.value[key] || key
}

watch(currentLanguage, loadTranslations, { immediate: true })

const isInbox = computed(() => props.mode === 'inbox')
const activeTab = ref('new')
const reportText = ref('')
const responseText = ref('')
const selectedReport = ref(null)
const myReports = ref([])
const inbox = ref([])
const imageFile = ref(null)
const imagePreview = ref('')
const sending = ref(false)
const loading = ref(false)
const errorMessage = ref('')
const attachmentUrls = ref([])
const reportAttachmentUrls = computed(() => attachmentUrls.value.filter(item => item.request_id))
const responseAttachmentUrls = computed(() => attachmentUrls.value.filter(item => item.response_id))
const captureStatus = ref('')

function close() {
  emit('update:modelValue', false)
}
function clearImage() {
  if (imagePreview.value) URL.revokeObjectURL(imagePreview.value)
  imagePreview.value = ''
  imageFile.value = null
}
function clearAttachmentUrls() {
  attachmentUrls.value.forEach(item => URL.revokeObjectURL(item.url))
  attachmentUrls.value = []
}
async function loadAttachmentUrls(items = []) {
  clearAttachmentUrls()
  const images = (items || []).filter(item => item.content_type?.startsWith('image/'))
  for (const item of images) {
    try {
      const response = await axios.get(`/support/attachments/${item.attachment_id}`, { responseType: 'blob' })
      attachmentUrls.value.push({
        attachment_id: item.attachment_id,
        request_id: item.request_id,
        response_id: item.response_id,
        url: URL.createObjectURL(response.data)
      })
    } catch {
      // Keep the report readable if an optional attachment is unavailable.
    }
  }
}
async function capturePageScreenshot() {
  if (isInbox.value || imageFile.value) return
  if (!document.querySelector('.pulsar-shell')) {
    captureStatus.value = tr('support.screenshot.unavailable')
    return
  }
  captureStatus.value = tr('support.screenshot.preparing')
  try {
    await nextTick()
    const root = document.querySelector('.pulsar-shell')
    const canvas = await html2canvas(root, {
      backgroundColor: null,
      scale: Math.min(window.devicePixelRatio || 1, 1.5),
      useCORS: true,
      ignoreElements: element =>
        element.closest?.('.support-panel') ||
        element.closest?.('.pulsar-header') ||
        element.matches?.('input, textarea, select, [contenteditable="true"]')
    })
    const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/jpeg', 0.72))
    if (!blob) throw new Error(tr('support.screenshot.encoding_failed'))
    if (blob.size > 8 * 1024 * 1024) throw new Error(tr('support.screenshot.too_large'))
    setImage(new File([blob], 'page-screenshot.jpg', { type: 'image/jpeg' }))
    captureStatus.value = tr('support.screenshot.prepared')
  } catch {
    captureStatus.value = tr('support.screenshot.unavailable')
  }
}
function setImage(file) {
  if (!file || !file.type?.startsWith('image/')) return
  if (!['image/png', 'image/jpeg', 'image/webp'].includes(file.type)) {
    errorMessage.value = tr('support.image.invalid_type')
    return
  }
  if (file.size > 8 * 1024 * 1024) {
    errorMessage.value = tr('support.image.too_large')
    return
  }
  clearImage()
  imageFile.value = file
  imagePreview.value = URL.createObjectURL(file)
  errorMessage.value = ''
}
function handlePaste(event) {
  const items = [...(event.clipboardData?.items || [])]
  const imageItem = items.find(item => item.type.startsWith('image/'))
  if (!imageItem) return
  const file = imageItem.getAsFile()
  if (file) {
    event.preventDefault()
    setImage(file)
  }
}
function formatDate(value) {
  if (!value) return ''
  const locale = currentLanguage.value === 'fa' ? 'fa-IR' : currentLanguage.value || undefined
  return new Date(value).toLocaleString(locale)
}

function statusLabel(status) {
  return tr(`support.status.${String(status || '').toUpperCase()}`) || status
}
async function submitReport() {
  sending.value = true
  errorMessage.value = ''
  try {
    const form = new FormData()
    form.append('report_text', reportText.value.trim())
    form.append('page_key', props.pageKey)
    form.append('page_title', props.pageTitle)
    form.append('page_context', JSON.stringify(props.pageContext || {}))
    if (imageFile.value) form.append('image', imageFile.value, imageFile.value.name || 'pasted-image.png')
    await axios.post('/support/requests', form)
    reportText.value = ''
    clearImage()
    activeTab.value = 'mine'
    await loadMine()
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.send_report')
  } finally {
    sending.value = false
  }
}
async function loadMine() {
  activeTab.value = 'mine'
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await axios.get('/support/requests')
    myReports.value = response.data || []
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.load_reports')
  } finally {
    loading.value = false
  }
}
async function openMyReport(item) {
  try {
    const response = await axios.get(`/support/requests/${item.request_id}`)
    selectedReport.value = response.data
    await loadAttachmentUrls(response.data.attachments)
    if (response.data.response_id && !item.seen_at) {
      await axios.post(`/support/requests/${item.request_id}/seen`)
      await loadMine()
    }
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.open_report')
  }
}
async function archiveReport() {
  if (!selectedReport.value) return
  try {
    await axios.post(`/support/requests/${selectedReport.value.request_id}/archive`)
    selectedReport.value = null
    await loadMine()
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.archive_report')
  }
}
async function loadInbox() {
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await axios.get('/support/inbox')
    inbox.value = response.data || []
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.load_inbox')
  } finally {
    loading.value = false
  }
}
async function openInboxReport(item) {
  try {
    const response = await axios.get(`/support/requests/${item.request_id}`)
    selectedReport.value = response.data
    await loadAttachmentUrls(response.data.attachments)
    responseText.value = ''
    clearImage()
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.open_report')
  }
}
async function submitResponse() {
  sending.value = true
  errorMessage.value = ''
  try {
    const form = new FormData()
    form.append('response_text', responseText.value.trim())
    if (imageFile.value) form.append('image', imageFile.value, imageFile.value.name || 'support-image.png')
    await axios.post(`/support/requests/${selectedReport.value.request_id}/response`, form)
    responseText.value = ''
    clearImage()
    await openInboxReport(selectedReport.value)
    await loadInbox()
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.send_response')
  } finally {
    sending.value = false
  }
}
async function changeStatus(status) {
  try {
    await axios.patch(`/support/requests/${selectedReport.value.request_id}/status`, { request_status: status })
    await openInboxReport(selectedReport.value)
    await loadInbox()
  } catch (error) {
    errorMessage.value = error.response?.data?.detail || tr('support.error.change_status')
  }
}
watch(() => props.modelValue, open => {
  if (!open) {
    selectedReport.value = null
    errorMessage.value = ''
    clearImage()
    clearAttachmentUrls()
    return
  }
  if (isInbox.value) loadInbox()
  else {
    captureStatus.value = ''
    void capturePageScreenshot()
  }
})
onBeforeUnmount(() => {
  clearImage()
  clearAttachmentUrls()
})
</script>

<style scoped>
.support-panel { color: var(--color-label); }
.support-close { width: 32px; height: 32px; border-radius: 9px; color: var(--color-muted); font-size: 24px; }
.support-close:hover { background: var(--color-surface); }
.support-tab { padding: 9px 12px; border-bottom: 2px solid transparent; color: var(--color-muted); font-size: 12px; }
.support-tab.active { border-color: var(--pulsar-level-accent); color: var(--color-label); font-weight: 700; }
.support-textarea { width: 100%; resize: vertical; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-surface); padding: 12px; color: var(--color-label); font-size: 13px; outline: none; }
.support-textarea:focus { border-color: var(--pulsar-level-accent); }
.support-primary { display: inline-flex; align-items: center; gap: 8px; border-radius: 10px; background: var(--pulsar-level-accent); padding: 9px 15px; color: white; font-size: 12px; font-weight: 700; }
.support-primary:disabled { cursor: not-allowed; opacity: .5; }
.support-secondary { border: 1px solid var(--color-border); border-radius: 8px; padding: 7px 10px; color: var(--color-muted); font-size: 11px; }
.support-list-item { display: block; width: 100%; border: 1px solid var(--color-border); border-radius: 10px; padding: 11px; text-align: left; }
.support-list-item:hover { border-color: var(--pulsar-level-accent); background: var(--color-surface); }
.support-remove-image { position: absolute; right: 6px; top: 6px; width: 24px; height: 24px; border-radius: 50%; background: rgba(0,0,0,.7); color: white; }
</style>
