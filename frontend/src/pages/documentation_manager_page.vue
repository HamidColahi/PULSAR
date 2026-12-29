<!--
File: frontend/src/pages/documentation_manager_page.vue
Description: Permission-controlled Markdown documentation browser and editor
Modified: 2026-12-14 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->

<script setup>
import {
  computed,
  onMounted,
  onUnmounted,
  ref,
  watch
} from 'vue'
import {
  onBeforeRouteLeave,
  onBeforeRouteUpdate,
  useRoute,
  useRouter
} from 'vue-router'
import { marked } from 'marked'
import DOMPurify from 'dompurify'
import hljs from 'highlight.js/lib/common'
import 'highlight.js/styles/github-dark.css'

import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'
import { language, languageMeta } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const route = useRoute()
const router = useRouter()
const { translate } = useTranslation()

const labels = ref({})

const markdownDirectionOverride = ref(null)

const markdownDocumentIsRtl = computed(() => {
  if (selectedPath.value.toLowerCase().endsWith('_fa.md')) return true
  if (selectedPath.value.toLowerCase().endsWith('.md')) return false
  return languageMeta.value?.is_rtl === true
})

const markdownIsRtl = computed(
  () => markdownDirectionOverride.value ?? markdownDocumentIsRtl.value
)

const markdownDirectionTitle = computed(() => {
  const key = markdownIsRtl.value
    ? 'documentation.switchToLtr'
    : 'documentation.switchToRtl'
  return labels.value[key] || labelFallbacks[key]
})

function toggleMarkdownDirection() {
  markdownDirectionOverride.value = !markdownIsRtl.value
}

const labelFallbacks = {
  'documentation.manager': 'PULSAR Documentation',
  'documentation.back': 'Back to PULSAR',
  'documentation.subtitle': 'Browse and maintain repository documentation and product campaign materials.',
  'documentation.documents': 'Documents',
  'documentation.search': 'Search documents...',
  'documentation.markdownFiles': 'Markdown files',
  'documentation.editorAccess': 'Editor access',
  'documentation.readOnlyAccess': 'Read-only access',
  'documentation.loadingTree': 'Loading documentation...',
  'documentation.noMarkdownFiles': 'No Markdown files found.',
  'documentation.edit': 'Edit',
  'documentation.cancel': 'Cancel',
  'documentation.save': 'Save',
  'documentation.saving': 'Saving...',
  'documentation.gitHistory': 'Git History',
  'documentation.hideHistory': 'Hide History',
  'documentation.recentRevisions': 'Recent Git revisions',
  'documentation.gitUnavailable': 'Git history is unavailable in this runtime.',
  'documentation.loadingHistory': 'Loading history...',
  'documentation.loadingDocument': 'Loading document...',
  'documentation.selectDocument': 'Select a Markdown document from the left panel.',
  'documentation.markdownSource': 'Markdown Source',
  'documentation.livePreview': 'Live Preview',
  'documentation.unsavedDiscardFile': 'This document has unsaved changes. Discard them and open another file?',
  'documentation.unsavedDiscardEdit': 'Discard all unsaved changes to this document?',
  'documentation.unsavedLeavePage': 'Leave this page and discard unsaved documentation changes?',
  'documentation.saveSuccess': 'Documentation saved to the repository working tree.',
  'documentation.reloadConflict': 'This file was changed elsewhere after it was opened. Reload it before saving to avoid overwriting another change.',
  'documentation.reloadFile': 'Reload file',
  'documentation.loadTreeError': 'Unable to load the documentation tree.',
  'documentation.loadFileError': 'Unable to read this Markdown document.',
  'documentation.saveError': 'Unable to save the documentation file.',
  'documentation.switchToLtr': 'Switch Markdown direction to LTR',
  'documentation.switchToRtl': 'Switch Markdown direction to RTL'
}

async function loadTranslations() {
  const entries = await Promise.all(
    Object.keys(labelFallbacks).map(async key => {
      const value = await translate(key, language.value)
      return [key, value && value !== key ? value : labelFallbacks[key]]
    })
  )
  labels.value = Object.fromEntries(entries)
}

watch(language, loadTranslations, { immediate: true })

const tree = ref([])
const expandedDirectories = ref(new Set(['docs', 'product-campaign']))
const searchText = ref('')
const selectedPath = ref('')
const documentContent = ref('')
const savedContent = ref('')
const documentHash = ref('')
const gitStatus = ref(null)
const isEditing = ref(false)
const canEdit = ref(false)
const loadingTree = ref(false)
const loadingDocument = ref(false)
const saving = ref(false)
const errorMessage = ref('')
const conflictDetected = ref(false)
const successMessage = ref('')
const historyOpen = ref(false)
const historyAvailable = ref(false)
const historyItems = ref([])
const selectedRevision = ref('')
const revisionDiff = ref('')
const loadingHistory = ref(false)
const previewAssetUrls = ref({})
const previewAssetObjectUrls = ref([])
let assetLoadTimer = null
let assetRequestVersion = 0

watch(documentContent, value => {
  if (!isEditing.value || !selectedPath.value) return
  if (assetLoadTimer !== null) {
    window.clearTimeout(assetLoadTimer)
  }
  assetLoadTimer = window.setTimeout(() => {
    void loadPreviewAssets(value)
  }, 350)
})

const isDirty = computed(
  () => documentContent.value !== savedContent.value
)

const selectedFileName = computed(
  () => selectedPath.value.split('/').pop() || ''
)

const flattenedFiles = computed(() => {
  const result = []

  function visit(nodes, depth = 0, ancestors = []) {
    for (const node of nodes || []) {
      const item = {
        ...node,
        depth,
        ancestors
      }
      result.push(item)

      if (node.type === 'directory') {
        visit(node.children, depth + 1, [...ancestors, node.path])
      }
    }
  }

  visit(tree.value)
  return result
})

const markdownFileCount = computed(() =>
  flattenedFiles.value.filter(item => item.type === 'file' && item.editable).length
)

const visibleFiles = computed(() => {
  const allItems = flattenedFiles.value
  const query = searchText.value.trim().toLowerCase()

  if (!query) {
    return allItems.filter(item =>
      item.ancestors.every(path => expandedDirectories.value.has(path))
    )
  }

  const matchingFiles = allItems.filter(item =>
    item.type === 'file' && item.path.toLowerCase().includes(query)
  )
  const visiblePaths = new Set(matchingFiles.map(item => item.path))

  for (const item of matchingFiles) {
    for (const ancestor of item.ancestors) {
      visiblePaths.add(ancestor)
    }
  }

  return allItems.filter(item => visiblePaths.has(item.path))
})

function toggleDirectory(path) {
  const next = new Set(expandedDirectories.value)
  if (next.has(path)) {
    next.delete(path)
  } else {
    next.add(path)
  }
  expandedDirectories.value = next
}
function resolveRelativePath(href) {
  const rawPath = String(href || '').split(/[?#]/, 1)[0]
  if (!rawPath) return null

  let decoded
  try {
    decoded = decodeURIComponent(rawPath)
  } catch {
    return null
  }

  const parts = selectedPath.value.split('/').slice(0, -1)
  for (const part of decoded.split('/')) {
    if (!part || part === '.') continue
    if (part === '..') {
      if (!parts.length) return null
      parts.pop()
    } else {
      parts.push(part)
    }
  }

  return parts.join('/')
}

function isExternalHref(href) {
  return /^(https?:|mailto:|tel:|\/\/|data:)/i.test(String(href || ''))
}

const renderedMarkdown = computed(() => {
  if (!documentContent.value) return ''

  const renderer = new marked.Renderer()
  const defaultLink = renderer.link.bind(renderer)
  const defaultImage = renderer.image.bind(renderer)
  const headingSlugs = new Map()

  renderer.heading = token => {
    const baseSlug = String(token.text || '')
      .normalize('NFKC')
      .toLowerCase()
      .trim()
      .replace(/[^\p{L}\p{N}]+/gu, '-')
      .replace(/^-|-$/g, '') || `section-${token.depth}`
    const occurrence = headingSlugs.get(baseSlug) || 0
    headingSlugs.set(baseSlug, occurrence + 1)
    const slug = occurrence ? `${baseSlug}-${occurrence + 1}` : baseSlug
    const headingText = renderer.parser.parseInline(token.tokens || [])

    return `<h${token.depth} id="${slug}">${headingText}</h${token.depth}>`
  }

  renderer.link = token => {
    let href = token.href || ''

    if (!isExternalHref(href) && !href.startsWith('#')) {
      const resolvedPath = resolveRelativePath(href)
      if (resolvedPath?.toLowerCase().endsWith('.md')) {
        const suffix = href.slice(String(token.href || '').split(/[?#]/, 1)[0].length)
        href = router.resolve({
          name: 'documentation-manager',
          query: { file: resolvedPath }
        }).href + suffix
      } else if (resolvedPath) {
        const renderedText = renderer.parser.parseInline(token.tokens || [])
        return `<a href="#" data-documentation-asset="${encodeURIComponent(resolvedPath)}">${renderedText}</a>`
      }
    }

    return defaultLink({
      ...token,
      href
    })
  }

  renderer.image = token => {
    let href = token.href || ''

    if (!isExternalHref(href)) {
      const resolvedPath = resolveRelativePath(href)
      href = resolvedPath
        ? (previewAssetUrls.value[resolvedPath] || '')
        : ''
    }

    return defaultImage({
      ...token,
      href
    })
  }

  renderer.code = token => {
    const languageName = String(token.lang || '').trim().split(/\\s+/, 1)[0].toLowerCase()
    const source = String(token.text || '')
    const highlighted = languageName && hljs.getLanguage(languageName)
      ? hljs.highlight(source, { language: languageName, ignoreIllegals: true }).value
      : hljs.highlightAuto(source).value
    const languageClass = languageName.replace(/[^a-z0-9_-]/g, '')
    const className = languageClass ? `hljs language-${languageClass}` : 'hljs'

    return `<pre><code class="${className}">${highlighted}</code></pre>`
  }

  const html = marked.parse(documentContent.value, {
    gfm: true,
    breaks: false,
    html: false,
    renderer
  })

  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    ALLOWED_URI_REGEXP: /^(?:(?:(?:f|ht)tps?|mailto|tel|callto|sms|cid|xmpp|matrix|blob):|[^a-z]|[a-z+.-]+(?:[^a-z+.-:]|$))/i
  })
})

async function loadPermissions() {
  try {
    const response = await axios.get('/permissions/me')
    const grants = new Set(
      (response.data || [])
        .filter(item => item.is_effective === true)
        .map(item => item.permission_code)
    )

    canEdit.value = grants.has('DOCUMENTATION.EDIT')
  } catch {
    canEdit.value = false
  }
}

async function loadTree() {
  loadingTree.value = true
  errorMessage.value = ''

  try {
    const response = await axios.get('/documentation/tree')
    tree.value = response.data?.items || []

    const requestedPath = String(route.query.file || '')
    const markdownFiles = flattenedFiles.value.filter(
      item => item.type === 'file' && item.editable
    )
    const readmePath = 'docs/README.md'
    const initialPath = markdownFiles.some(
      item => item.path === requestedPath
    )
      ? requestedPath
      : markdownFiles.some(item => item.path === readmePath)
        ? readmePath
        : markdownFiles[0]?.path || ''

    if (initialPath) {
      if (route.query.file !== initialPath) {
        await router.replace({
          name: 'documentation-manager',
          query: { file: initialPath }
        })
      } else {
        await loadDocument(initialPath)
      }
    }
  } catch (error) {
    errorMessage.value =
      error.response?.data?.detail || labels.value['documentation.loadTreeError'] || labelFallbacks['documentation.loadTreeError']
  } finally {
    loadingTree.value = false
  }
}

function cancelScheduledAssetLoad() {
  if (assetLoadTimer !== null) {
    window.clearTimeout(assetLoadTimer)
    assetLoadTimer = null
  }
}

function clearPreviewAssets() {
  assetRequestVersion += 1
  for (const objectUrl of previewAssetObjectUrls.value) {
    URL.revokeObjectURL(objectUrl)
  }
  previewAssetObjectUrls.value = []
  previewAssetUrls.value = {}
}

async function loadPreviewAssets(markdown) {
  clearPreviewAssets()
  const requestVersion = assetRequestVersion
  const tokens = marked.lexer(markdown || '')
  const assetPaths = new Set()

  marked.walkTokens(tokens, token => {
    if (token.type !== 'image' || !token.href || isExternalHref(token.href)) {
      return
    }

    const resolvedPath = resolveRelativePath(token.href)
    if (resolvedPath && /\.(png|jpe?g|webp|gif)$/i.test(resolvedPath)) {
      assetPaths.add(resolvedPath)
    }
  })

  const entries = await Promise.all(
    [...assetPaths].map(async assetPath => {
      try {
        const response = await axios.get('/documentation/asset', {
          params: { path: assetPath },
          responseType: 'blob'
        })
        const objectUrl = URL.createObjectURL(response.data)
        if (requestVersion !== assetRequestVersion) {
          URL.revokeObjectURL(objectUrl)
          return null
        }
        previewAssetObjectUrls.value.push(objectUrl)
        return [assetPath, objectUrl]
      } catch {
        return null
      }
    })
  )

  if (requestVersion === assetRequestVersion) {
    previewAssetUrls.value = Object.fromEntries(
      entries.filter(Boolean)
    )
  }
}

async function openDocumentationAsset(path) {
  const targetWindow = window.open('about:blank', '_blank')
  if (!targetWindow) {
    errorMessage.value = 'The browser blocked the new tab. Allow pop-ups and try again.'
    return
  }
  targetWindow.opener = null

  try {
    const response = await axios.get('/documentation/asset', {
      params: { path },
      responseType: 'blob'
    })
    const objectUrl = URL.createObjectURL(response.data)
    targetWindow.location.href = objectUrl
  } catch (error) {
    targetWindow.close()
    errorMessage.value =
      error.response?.data?.detail || 'Unable to open this documentation asset.'
  }
}

function handlePreviewClick(event) {
  const link = event.target?.closest?.('a[data-documentation-asset]')
  if (!link) return

  event.preventDefault()
  const encodedPath = link.getAttribute('data-documentation-asset')
  if (!encodedPath) return

  try {
    void openDocumentationAsset(decodeURIComponent(encodedPath))
  } catch {
    errorMessage.value = 'The documentation asset link is invalid.'
  }
}

async function loadDocument(path) {
  if (!path) return
  if (path !== selectedPath.value) markdownDirectionOverride.value = null

  cancelScheduledAssetLoad()
  loadingDocument.value = true
  errorMessage.value = ''
  conflictDetected.value = false
  successMessage.value = ''
  historyOpen.value = false
  revisionDiff.value = ''

  try {
    const response = await axios.get('/documentation/file', {
      params: { path }
    })

    selectedPath.value = response.data.path
    await loadPreviewAssets(response.data.content)
    documentContent.value = response.data.content
    savedContent.value = response.data.content
    documentHash.value = response.data.sha256
    conflictDetected.value = false
    gitStatus.value = response.data.git_status
    isEditing.value = false
  } catch (error) {
    errorMessage.value =
      error.response?.data?.detail || labels.value['documentation.loadFileError'] || labelFallbacks['documentation.loadFileError']
  } finally {
    loadingDocument.value = false
  }
}

async function selectDocument(path) {
  if (path === selectedPath.value) return

  const selectedFile = visibleFiles.value.find(item => item.path === path)
  if (!selectedFile || selectedFile.type !== 'file') return
  if (!selectedFile.editable) {
    void openDocumentationAsset(path)
    return
  }

  await router.push({
    name: 'documentation-manager',
    query: { file: path }
  })
}

watch(
  () => route.query.file,
  async path => {
    if (
      typeof path === 'string' &&
      path &&
      path !== selectedPath.value
    ) {
      await loadDocument(path)
    }
  }
)

function startEditing() {
  if (canEdit.value && selectedPath.value) {
    isEditing.value = true
    successMessage.value = ''
  }
}

function cancelEditing() {
  if (isDirty.value && !window.confirm(
    labels.value['documentation.unsavedDiscardEdit'] || labelFallbacks['documentation.unsavedDiscardEdit']
  )) {
    return
  }

  documentContent.value = savedContent.value
  isEditing.value = false
  cancelScheduledAssetLoad()
  void loadPreviewAssets(savedContent.value)
  errorMessage.value = ''
}

async function saveDocument() {
  if (!canEdit.value || !isDirty.value || saving.value) return

  saving.value = true
  errorMessage.value = ''
  successMessage.value = ''

  try {
    const response = await axios.put('/documentation/file', {
      path: selectedPath.value,
      content: documentContent.value,
      expected_sha256: documentHash.value
    })

    documentHash.value = response.data.sha256
    gitStatus.value = response.data.git_status
    savedContent.value = documentContent.value
    cancelScheduledAssetLoad()
    await loadPreviewAssets(documentContent.value)
    isEditing.value = false
    successMessage.value = labels.value['documentation.saveSuccess'] || labelFallbacks['documentation.saveSuccess']
  } catch (error) {
    if (error.response?.status === 409) {
      conflictDetected.value = true
      errorMessage.value =
        labels.value['documentation.reloadConflict'] || labelFallbacks['documentation.reloadConflict']
    } else {
      errorMessage.value =
        error.response?.data?.detail || labels.value['documentation.saveError'] || labelFallbacks['documentation.saveError']
    }
  } finally {
    saving.value = false
  }
}

async function reloadDocument() {
  if (!selectedPath.value) return

  if (isDirty.value && !window.confirm(
    labels.value['documentation.unsavedDiscardEdit'] || labelFallbacks['documentation.unsavedDiscardEdit']
  )) {
    return
  }

  await loadDocument(selectedPath.value)
}

async function toggleHistory() {
  historyOpen.value = !historyOpen.value
  revisionDiff.value = ''

  if (!historyOpen.value || !selectedPath.value) return

  loadingHistory.value = true
  try {
    const response = await axios.get('/documentation/history', {
      params: { path: selectedPath.value }
    })
    historyAvailable.value = response.data?.available === true
    historyItems.value = response.data?.items || []
  } catch {
    historyAvailable.value = false
    historyItems.value = []
  } finally {
    loadingHistory.value = false
  }
}

async function compareRevision(commit) {
  selectedRevision.value = commit
  revisionDiff.value = ''

  try {
    const response = await axios.get('/documentation/diff', {
      params: {
        path: selectedPath.value,
        commit
      }
    })
    revisionDiff.value = response.data?.diff || 'No differences.'
  } catch (error) {
    revisionDiff.value =
      error.response?.data?.detail || 'Unable to compare this revision.'
  }
}

function handleEditorKeydown(event) {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 's') {
    event.preventDefault()
    void saveDocument()
  }
}

onBeforeRouteUpdate((to, from) => {
  if (
    to.query.file !== from.query.file &&
    isDirty.value &&
    !window.confirm(labels.value['documentation.unsavedDiscardFile'] || labelFallbacks['documentation.unsavedDiscardFile'])
  ) {
    return false
  }
  return true
})

onBeforeRouteLeave(() => {
  if (!isDirty.value) return true
  return window.confirm(labels.value['documentation.unsavedLeavePage'] || labelFallbacks['documentation.unsavedLeavePage'])
})

onMounted(async () => {
  await loadPermissions()
  await loadTree()
})

onUnmounted(() => {
  cancelScheduledAssetLoad()
  clearPreviewAssets()
})
</script>

<template>
  <div class="pulsar-shell min-h-screen">
    <TopControls page-title-key="documentation.manager" />

    <main class="mx-auto w-full max-w-[1800px] px-3 pb-8 pt-[88px] sm:px-5">
      <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
        <div class="flex items-center gap-3">
          <button
            type="button"
            class="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border text-label transition hover:border-focus hover:bg-panel-hover"
            :title="labels['documentation.back'] || labelFallbacks['documentation.back']"
            :aria-label="labels['documentation.back'] || labelFallbacks['documentation.back']"
            @click="router.push({ name: 'dashboard_page' })"
          >
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" class="h-4 w-4">
              <path d="M15 18l-6-6 6-6" stroke-linecap="round" stroke-linejoin="round" />
              <path d="M9 12h11" stroke-linecap="round" />
            </svg>
          </button>
          <div class="min-w-0">
            <h2 class="text-lg font-semibold text-label">{{ labels['documentation.manager'] || labelFallbacks['documentation.manager'] }}</h2>
            <p class="mt-1 text-xs text-muted">
              {{ labels['documentation.subtitle'] || labelFallbacks['documentation.subtitle'] }}
            </p>
          </div>
        </div>
        <div class="flex items-center gap-2 text-xs">
          <span v-if="canEdit" class="rounded-lg border border-border px-2.5 py-1.5 text-muted">
            {{ labels['documentation.editorAccess'] || labelFallbacks['documentation.editorAccess'] }}
          </span>
          <span v-else class="rounded-lg border border-border px-2.5 py-1.5 text-muted">
            {{ labels['documentation.readOnlyAccess'] || labelFallbacks['documentation.readOnlyAccess'] }}
          </span>
        </div>
      </div>

      <div
        v-if="errorMessage"
        class="mb-3 rounded-xl border border-red-500/30 bg-red-500/5 px-4 py-3 text-sm text-red-600"
        role="alert"
      >
        {{ errorMessage }}
        <button
          v-if="conflictDetected"
          type="button"
          class="ml-3 underline underline-offset-2"
          @click="reloadDocument"
        >
          {{ labels['documentation.reloadFile'] || labelFallbacks['documentation.reloadFile'] }}
        </button>
      </div>

      <div
        v-if="successMessage"
        class="mb-3 rounded-xl border border-emerald-500/30 bg-emerald-500/5 px-4 py-3 text-sm text-emerald-700"
        role="status"
      >
        {{ successMessage }}
      </div>

      <div class="grid min-h-[72vh] grid-cols-1 gap-3 xl:grid-cols-[300px_minmax(0,1fr)]">
        <aside class="pulsar-surface flex min-h-[320px] flex-col overflow-hidden">
          <div class="border-b border-border p-3">
            <div class="mb-2 flex items-center justify-between">
              <h3 class="text-sm font-semibold text-label">{{ labels['documentation.documents'] || labelFallbacks['documentation.documents'] }}</h3>
              <span class="text-[10px] text-muted">{{ markdownFileCount }} {{ labels['documentation.markdownFiles'] || labelFallbacks['documentation.markdownFiles'] }}</span>
            </div>
            <input
              v-model="searchText"
              type="search"
              :placeholder="labels['documentation.search'] || labelFallbacks['documentation.search']"
              class="w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label outline-none focus:border-focus"
            />
          </div>

          <div class="min-h-0 flex-1 overflow-y-auto p-2">
            <div v-if="loadingTree" class="p-4 text-xs text-muted">
              {{ labels['documentation.loadingTree'] || labelFallbacks['documentation.loadingTree'] }}
            </div>
            <template v-for="file in visibleFiles" :key="file.path">
              <button
                v-if="file.type === 'directory'"
                type="button"
                class="mb-1 flex w-full items-center gap-2 rounded-lg px-2 py-2 text-start text-xs font-semibold text-muted transition hover:bg-panel-hover hover:text-label"
                :style="{ paddingInlineStart: (8 + file.depth * 12) + 'px' }"
                :aria-expanded="expandedDirectories.has(file.path)"
                :aria-label="(expandedDirectories.has(file.path) ? 'Collapse ' : 'Expand ') + file.name"
                @click="toggleDirectory(file.path)"
              >
                <svg
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  stroke-width="1.8"
                  class="h-3.5 w-3.5 shrink-0 transition-transform"
                  :class="expandedDirectories.has(file.path) ? 'rotate-90' : ''"
                >
                  <path d="m9 5 7 7-7 7" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" class="h-4 w-4 shrink-0">
                  <path v-if="expandedDirectories.has(file.path)" d="M3.5 7h6l2 2H20v10H4z" />
                  <path v-else d="M3.5 6.5h6l2 2H20v10H4z" />
                </svg>
                <span class="min-w-0 flex-1 truncate">{{ file.name }}</span>
                <span class="text-[9px] font-normal text-muted">{{ file.children?.length || 0 }}</span>
              </button>
              <button
                v-else
                type="button"
                class="mb-1 flex w-full items-center gap-2 rounded-lg px-2 py-2 text-start text-xs transition hover:bg-panel-hover"
                :class="selectedPath === file.path ? 'bg-primary/10 text-primary' : 'text-label'"
                :style="{ paddingInlineStart: (8 + file.depth * 12) + 'px' }"
                :title="file.path"
                @click="selectDocument(file.path)"
              >
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" class="h-4 w-4 shrink-0">
                  <path d="M6 3.5h8l4 4v13H6z" />
                  <path d="M14 3.5v4h4M9 12h6M9 16h6" />
                </svg>
                <span class="min-w-0 flex-1 truncate">{{ file.name }}</span>
                <span v-if="!file.editable" class="text-[9px] text-muted">{{ file.format.toUpperCase() }}</span>
                <span v-if="selectedPath === file.path && isDirty" class="h-2 w-2 rounded-full bg-amber-500"></span>
              </button>
            </template>
            <div v-if="!loadingTree && visibleFiles.length === 0" class="p-4 text-xs text-muted">
              {{ labels['documentation.noMarkdownFiles'] || labelFallbacks['documentation.noMarkdownFiles'] }}
            </div>
          </div>
        </aside>

        <section class="pulsar-surface flex min-w-0 flex-col overflow-hidden">
          <div class="flex flex-wrap items-center justify-between gap-3 border-b border-border p-3">
            <div class="min-w-0">
              <div class="truncate text-sm font-semibold text-label">
                {{ selectedFileName || labels['documentation.selectDocument'] || labelFallbacks['documentation.selectDocument'] }}
                <span v-if="isDirty" class="ml-1 text-amber-600">●</span>
              </div>
              <div class="mt-1 truncate text-[10px] text-muted">
                {{ selectedPath }}
              </div>
            </div>

            <div class="flex flex-wrap items-center gap-1.5">
              <button
                v-if="selectedPath && selectedPath.toLowerCase().endsWith('.md')"
                type="button"
                class="inline-flex h-8 w-8 items-center justify-center rounded-lg border border-border text-label transition hover:border-focus hover:bg-panel-hover focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
                :title="markdownDirectionTitle"
                :aria-label="markdownDirectionTitle"
                :aria-pressed="markdownDirectionOverride !== null"
                @click="toggleMarkdownDirection"
              >
                <svg
                  v-if="markdownIsRtl"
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

              <span
                v-if="gitStatus"
                class="rounded-md border border-border px-2 py-1 text-[10px] text-muted"
              >
                Git: {{ gitStatus }}
              </span>

              <button
                v-if="canEdit && !isEditing && selectedPath"
                type="button"
                class="rounded-lg border border-border px-3 py-2 text-xs font-medium text-label hover:border-focus"
                @click="startEditing"
              >
                {{ labels['documentation.edit'] || labelFallbacks['documentation.edit'] }}
              </button>

              <button
                v-if="isEditing"
                type="button"
                class="rounded-lg border border-border px-3 py-2 text-xs font-medium text-label hover:border-focus"
                @click="cancelEditing"
              >
                {{ labels['documentation.cancel'] || labelFallbacks['documentation.cancel'] }}
              </button>

              <button
                v-if="isEditing"
                type="button"
                class="rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white disabled:opacity-50"
                :disabled="!isDirty || saving"
                @click="saveDocument"
              >
                {{ saving ? (labels['documentation.saving'] || labelFallbacks['documentation.saving']) : (labels['documentation.save'] || labelFallbacks['documentation.save']) }}
              </button>

              <button
                v-if="selectedPath"
                type="button"
                class="rounded-lg border border-border px-3 py-2 text-xs text-label hover:border-focus"
                @click="toggleHistory"
              >
                {{ historyOpen ? (labels['documentation.hideHistory'] || labelFallbacks['documentation.hideHistory']) : (labels['documentation.gitHistory'] || labelFallbacks['documentation.gitHistory']) }}
              </button>
            </div>
          </div>

          <div v-if="loadingDocument" class="p-8 text-center text-sm text-muted">
            {{ labels['documentation.loadingDocument'] || labelFallbacks['documentation.loadingDocument'] }}
          </div>

          <div v-else-if="!selectedPath" class="p-8 text-center text-sm text-muted">
            {{ labels['documentation.selectDocument'] || labelFallbacks['documentation.selectDocument'] }}
          </div>

          <template v-else>
            <div v-if="historyOpen" class="border-b border-border bg-panel/40 p-3">
              <div class="mb-2 text-xs font-semibold text-label">{{ labels['documentation.recentRevisions'] || labelFallbacks['documentation.recentRevisions'] }}</div>
              <div v-if="loadingHistory" class="text-xs text-muted">{{ labels['documentation.loadingHistory'] || labelFallbacks['documentation.loadingHistory'] }}</div>
              <div v-else-if="!historyAvailable" class="text-xs text-muted">
                {{ labels['documentation.gitUnavailable'] || labelFallbacks['documentation.gitUnavailable'] }}
              </div>
              <div v-else class="flex max-h-36 flex-wrap gap-2 overflow-y-auto">
                <button
                  v-for="item in historyItems"
                  :key="item.commit"
                  type="button"
                  class="rounded-lg border border-border px-2.5 py-2 text-start hover:border-focus"
                  :class="selectedRevision === item.commit ? 'border-primary bg-primary/5' : ''"
                  @click="compareRevision(item.commit)"
                >
                  <span class="block text-[10px] font-semibold text-label">{{ item.commit.slice(0, 10) }}</span>
                  <span class="block max-w-56 truncate text-[10px] text-muted">{{ item.subject }}</span>
                  <span class="block text-[9px] text-muted">{{ item.date }}</span>
                </button>
              </div>
              <pre v-if="revisionDiff" class="mt-3 max-h-64 overflow-auto rounded-lg bg-gray-950 p-3 text-[11px] leading-5 text-gray-100">{{ revisionDiff }}</pre>
            </div>

            <div
              v-if="isEditing"
              class="grid min-h-[60vh] flex-1 grid-cols-1 2xl:grid-cols-2"
            >
              <div class="flex min-h-[420px] min-w-0 flex-col border-b border-border 2xl:border-b-0 2xl:border-e">
                <div class="border-b border-border px-3 py-2 text-[10px] font-semibold uppercase tracking-wide text-muted">
                  {{ labels['documentation.markdownSource'] || labelFallbacks['documentation.markdownSource'] }}
                </div>
                <textarea
                  v-model="documentContent"
                  spellcheck="false"
                  class="min-h-[420px] flex-1 resize-y bg-transparent p-4 font-mono text-xs leading-6 text-label outline-none"
                  :dir="markdownIsRtl ? 'rtl' : 'ltr'"
                  @keydown="handleEditorKeydown"
                ></textarea>
              </div>
              <div class="min-w-0 overflow-y-auto">
                <div class="border-b border-border px-3 py-2 text-[10px] font-semibold uppercase tracking-wide text-muted">
                  {{ labels['documentation.livePreview'] || labelFallbacks['documentation.livePreview'] }}
                </div>
                <article
                  class="markdown-preview p-5"
                  :dir="markdownIsRtl ? 'rtl' : 'ltr'"
                  v-html="renderedMarkdown"
                  @click="handlePreviewClick"
                ></article>
              </div>
            </div>

            <div v-else class="min-h-[60vh] flex-1 overflow-y-auto">
              <article
                class="markdown-preview p-5 sm:p-8"
                :dir="markdownIsRtl ? 'rtl' : 'ltr'"
                v-html="renderedMarkdown"
                @click="handlePreviewClick"
              ></article>
            </div>
          </template>
        </section>
      </div>
    </main>
  </div>
</template>

<style scoped>
.markdown-preview {
  color: var(--color-label, inherit);
  font-size: 0.925rem;
  line-height: 1.9;
  overflow-wrap: anywhere;
  text-rendering: optimizeLegibility;
}

.markdown-preview :deep(h1) {
  color: var(--color-primary);
  letter-spacing: -0.02em;
}

.markdown-preview :deep(h2) {
  color: var(--color-primary);
  border-bottom-color: color-mix(in srgb, var(--color-primary) 28%, var(--color-border));
}

.markdown-preview :deep(h3) {
  color: var(--color-label);
}

.markdown-preview :deep(p),
.markdown-preview :deep(li),
.markdown-preview :deep(th),
.markdown-preview :deep(td),
.markdown-preview :deep(blockquote) {
  unicode-bidi: plaintext;
}

.markdown-preview :deep(code) {
  direction: ltr;
  unicode-bidi: isolate;
  text-align: left;
}

.markdown-preview :deep(pre),
.markdown-preview :deep(pre code) {
  direction: ltr;
  unicode-bidi: isolate;
  text-align: left;
}

.markdown-preview :deep(pre) {
  border-color: color-mix(in srgb, var(--color-primary) 25%, #374151);
  box-shadow: inset 3px 0 0 color-mix(in srgb, var(--color-primary) 65%, transparent);
}

.markdown-preview :deep(h1),
.markdown-preview :deep(h2),
.markdown-preview :deep(h3),
.markdown-preview :deep(h4) {
  margin: 1.5em 0 0.65em;
  font-weight: 700;
  line-height: 1.35;
}

.markdown-preview :deep(h1) {
  font-size: 1.65rem;
}

.markdown-preview :deep(h2) {
  font-size: 1.35rem;
  border-bottom: 1px solid color-mix(in srgb, var(--color-primary) 28%, var(--color-border));
  padding-bottom: 0.35em;
}

.markdown-preview :deep(h3) {
  font-size: 1.1rem;
}

.markdown-preview :deep(p),
.markdown-preview :deep(ul),
.markdown-preview :deep(ol),
.markdown-preview :deep(blockquote),
.markdown-preview :deep(table),
.markdown-preview :deep(pre) {
  margin: 0.9em 0;
}

.markdown-preview :deep(ul) {
  list-style: disc;
  padding-inline-start: 1.5rem;
}

.markdown-preview :deep(ol) {
  list-style: decimal;
  padding-inline-start: 1.5rem;
}

.markdown-preview :deep(a) {
  color: var(--color-primary);
  text-decoration: underline;
}

.markdown-preview :deep(code) {
  border-radius: 0.3rem;
  background: var(--color-panel);
  padding: 0.12rem 0.3rem;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  font-size: 0.85em;
}

.markdown-preview :deep(pre) {
  overflow-x: auto;
  border: 1px solid var(--color-border);
  border-radius: 0.75rem;
  background: #111827;
  padding: 1rem;
  color: #f9fafb;
}

.markdown-preview :deep(pre code) {
  background: transparent;
  padding: 0;
  font-size: 0.82rem;
  line-height: 1.75;
}

.markdown-preview :deep(pre code.hljs) {
  background: transparent;
}

.markdown-preview :deep(blockquote) {
  border-inline-start: 3px solid var(--color-primary);
  padding-inline-start: 1rem;
  color: var(--color-muted);
}

.markdown-preview :deep(table) {
  width: 100%;
  border-collapse: collapse;
  display: block;
  overflow-x: auto;
}

.markdown-preview :deep(th),
.markdown-preview :deep(td) {
  border: 1px solid var(--color-border);
  padding: 0.5rem 0.75rem;
  text-align: start;
}

.markdown-preview :deep(th) {
  background: var(--color-panel);
  font-weight: 700;
}

.markdown-preview :deep(img) {
  max-width: 100%;
  height: auto;
  border-radius: 0.5rem;
}

.markdown-preview :deep(hr) {
  border: 0;
  border-top: 1px solid var(--color-border);
  margin: 1.5rem 0;
}
</style>
