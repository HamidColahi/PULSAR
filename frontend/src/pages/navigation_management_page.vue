<!--
File: frontend/src/pages/navigation_management_page.vue
Description: Metadata-driven navigation group and page assignment manager
Modified: 2026-12-13 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'

const router = useRouter()
const { translate } = useTranslation()
const groups = ref([])
const items = ref([])
const pages = ref([])
const loading = ref(false)
const saving = ref(false)
const savingItemIds = ref(new Set())
const errorMessage = ref('')
const successMessage = ref('')
const searchQuery = ref('')
const groupEditorOpen = ref(false)
const itemEditorOpen = ref(false)
const editingGroupId = ref(null)
const editingItemId = ref(null)
const labels = ref({})
const pageTranslations = ref({})
const groupTranslations = ref({})
const isPersian = computed(() => String(language.value || '').toLowerCase().startsWith('fa'))

const fallback = computed(() => isPersian.value ? {
  title: 'مدیریت ناوبری',
  subtitle: 'گروه‌های ناوبری و انتساب صفحات پویا را بدون تغییر کد برنامه مدیریت کنید.',
  back: 'بازگشت به داشبورد',
  groups: 'گروه‌های ناوبری',
  items: 'انتساب صفحات',
  addGroup: 'افزودن گروه',
  editGroup: 'ویرایش گروه',
  addPage: 'انتساب صفحه',
  editPage: 'ویرایش انتساب',
  code: 'کد گروه',
  titleField: 'عنوان',
  icon: 'آیکون',
  parent: 'گروه والد',
  root: 'گروه اصلی',
  order: 'ترتیب نمایش',
  state: 'وضعیت',
  active: 'فعال',
  inactive: 'غیرفعال',
  page: 'صفحه پویا',
  group: 'گروه مقصد',
  search: 'جستجوی گروه‌ها، صفحات یا کلید صفحه...',
  save: 'ذخیره',
  cancel: 'انصراف',
  refresh: 'بارگذاری مجدد',
  emptyGroups: 'هنوز گروه ناوبری تعریف نشده است.',
  emptyItems: 'صفحه ریشه‌ای برای نمایش یافت نشد.',
  moveGroup: 'تغییر گروه',
  savingGroup: 'در حال انتقال...',
  confirmDeactivate: 'این مورد ناوبری غیرفعال شود؟',
  saved: 'اطلاعات ناوبری با موفقیت ذخیره شد.',
  accessDenied: 'دسترسی مدیریت ناوبری برای حساب شما فعال نیست.',
  chooseGroup: 'یک گروه فعال انتخاب کنید.',
  choosePage: 'یک صفحه انتخاب کنید.',
  groupCodeHint: 'فقط حروف بزرگ انگلیسی، عدد و زیرخط'
} : {
  title: 'Navigation Management',
  subtitle: 'Configure navigation groups and assign dynamic pages without changing application code.',
  back: 'Back to Dashboard',
  groups: 'Navigation Groups',
  items: 'Page Assignments',
  addGroup: 'Add Group',
  editGroup: 'Edit Group',
  addPage: 'Assign Page',
  editPage: 'Edit Assignment',
  code: 'Group Code',
  titleField: 'Title',
  icon: 'Icon',
  parent: 'Parent Group',
  root: 'Root Group',
  order: 'Display Order',
  state: 'State',
  active: 'Active',
  inactive: 'Inactive',
  page: 'Dynamic Page',
  group: 'Target Group',
  search: 'Search groups, pages or page keys...',
  save: 'Save',
  cancel: 'Cancel',
  refresh: 'Refresh',
  emptyGroups: 'No navigation groups are defined.',
  emptyItems: 'No root-page assignments match this search.',
  moveGroup: 'Change group',
  savingGroup: 'Moving...',
  confirmDeactivate: 'Deactivate this navigation entry?',
  saved: 'Navigation metadata saved successfully.',
  accessDenied: 'Navigation management access is not granted.',
  chooseGroup: 'Choose an active group.',
  choosePage: 'Choose a page.',
  groupCodeHint: 'Uppercase English letters, numbers and underscores only'
})
const text = key => labels.value[key] || fallback.value[key] || key

const groupForm = ref({ group_code: '', title: '', icon: 'folder', parent_group_id: null, ordering: 100, state: 'active' })
const itemForm = ref({ page_key: '', group_id: null, title: '', icon: 'file-text', ordering: 100, state: 'active' })

const activeGroups = computed(() => groups.value.filter(group => group.c_state === 'active'))
const filteredGroups = computed(() => {
  const query = searchQuery.value.trim().toLocaleLowerCase()
  if (!query) return groups.value
  return groups.value.filter(group =>
    `${group.c_group_code} ${groupTitle(group)} ${group.c_title} ${group.c_state}`.toLocaleLowerCase().includes(query)
  )
})
const filteredItems = computed(() => {
  const query = searchQuery.value.trim().toLocaleLowerCase()
  if (!query) return items.value
  return items.value.filter(item => [
    item.page_key, pageTitle(item), item.physical_page_title, item.c_title, item.group_title, item.c_state
  ].filter(Boolean).join(' ').toLocaleLowerCase().includes(query))
})
const assignedPageKeys = computed(() => new Set(items.value.map(item => item.page_key)))

function pageTitle(page) {
  const translated = pageTranslations.value[page.page_key]
  return translated && translated !== page.page_key
    ? translated
    : (page.physical_page_title || page.page_key)
}

function groupTitle(group) {
  if (!group) return ''
  return groupTranslations.value[group.c_group_code] || group.c_title || group.c_group_code
}

async function loadGroupTranslations() {
  const codes = [...new Set(groups.value.map(group => group.c_group_code).filter(Boolean))]
  const entries = await Promise.all(codes.map(async code => {
    const key = `navigation.group.${code}`
    const value = await translate(key, language.value)
    return [code, value && value !== key ? value : null]
  }))
  groupTranslations.value = Object.fromEntries(entries.filter(([, value]) => value))
}

async function loadPageTranslations() {
  const keys = [...new Set([...items.value.map(item => item.page_key), ...pages.value.map(page => page.page_key)].filter(Boolean))]
  const entries = await Promise.all(keys.map(async key => [key, await translate(key, language.value)]))
  pageTranslations.value = Object.fromEntries(entries)
}

async function loadLabels() {
  const keys = ['title', 'subtitle', 'groups', 'items', 'addGroup', 'editGroup', 'addPage', 'editPage',
    'code', 'titleField', 'icon', 'parent', 'root', 'order', 'state', 'active', 'inactive',
    'page', 'group', 'search', 'save', 'cancel', 'refresh', 'emptyGroups', 'emptyItems',
    'confirmDeactivate', 'saved', 'accessDenied', 'chooseGroup', 'choosePage', 'groupCodeHint', 'back', 'moveGroup', 'savingGroup']
  const result = {}
  await Promise.all(keys.map(async key => {
    const translationKey = key === 'title' ? 'navigation.manager.title' :
      key === 'subtitle' ? 'navigation.manager.subtitle' :
      key === 'groups' ? 'navigation.manager.groups' :
      key === 'items' ? 'navigation.manager.items' :
      key === 'addGroup' ? 'navigation.manager.addGroup' :
      key === 'editGroup' ? 'navigation.manager.editGroup' :
      key === 'addPage' ? 'navigation.manager.addPage' :
      key === 'editPage' ? 'navigation.manager.editPage' :
      key === 'code' ? 'navigation.manager.code' :
      key === 'titleField' ? 'navigation.manager.titleField' :
      key === 'icon' ? 'navigation.manager.icon' :
      key === 'parent' ? 'navigation.manager.parent' :
      key === 'root' ? 'navigation.manager.root' :
      key === 'order' ? 'navigation.manager.order' :
      key === 'state' ? 'navigation.manager.state' :
      key === 'active' ? 'navigation.manager.active' :
      key === 'inactive' ? 'navigation.manager.inactive' :
      key === 'page' ? 'navigation.manager.page' :
      key === 'search' ? 'navigation.manager.search' :
      key === 'save' ? 'navigation.manager.save' :
      key === 'cancel' ? 'navigation.manager.cancel' :
      key === 'refresh' ? 'navigation.manager.refresh' :
      key === 'emptyGroups' ? 'navigation.manager.emptyGroups' :
      key === 'emptyItems' ? 'navigation.manager.emptyItems' :
      key === 'confirmDeactivate' ? 'navigation.manager.confirmDeactivate' :
      key === 'saved' ? 'navigation.manager.saved' : ''
    if (!translationKey) return
    const value = await translate(translationKey, language.value)
    if (value && value !== translationKey) result[key] = value
  }))
  labels.value = result
}

async function loadCatalog() {
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await axios.get('/navigation/admin/catalog')
    groups.value = Array.isArray(response.data?.groups) ? response.data.groups : []
    items.value = Array.isArray(response.data?.items) ? response.data.items : []
    pages.value = Array.isArray(response.data?.pages) ? response.data.pages : []
    await Promise.all([loadPageTranslations(), loadGroupTranslations()])
  } catch (error) {
    groups.value = []
    items.value = []
    pages.value = []
    errorMessage.value = error?.response?.status === 403
      ? text('accessDenied')
      : (error?.response?.data?.detail || error?.message || 'Unable to load navigation metadata.')
  } finally {
    loading.value = false
  }
}

function openNewGroup() {
  editingGroupId.value = null
  groupForm.value = { group_code: '', title: '', icon: 'folder', parent_group_id: null, ordering: 100, state: 'active' }
  groupEditorOpen.value = true
  itemEditorOpen.value = false
  errorMessage.value = ''
  successMessage.value = ''
}

function editGroup(group) {
  editingGroupId.value = group.c_group_id
  groupForm.value = {
    group_code: group.c_group_code || '',
    title: group.c_title || '',
    icon: group.c_icon || 'folder',
    parent_group_id: group.c_parent_group_id ?? null,
    ordering: Number(group.c_order ?? 100),
    state: group.c_state || 'active'
  }
  groupEditorOpen.value = true
  itemEditorOpen.value = false
  errorMessage.value = ''
  successMessage.value = ''
}

function openNewItem() {
  if (!activeGroups.value.length) {
    errorMessage.value = text('chooseGroup')
    return
  }
  editingItemId.value = null
  itemForm.value = { page_key: '', group_id: activeGroups.value[0].c_group_id, title: '', icon: 'file-text', ordering: 100, state: 'active' }
  itemEditorOpen.value = true
  groupEditorOpen.value = false
  errorMessage.value = ''
  successMessage.value = ''
}

function editItem(item) {
  editingItemId.value = item.c_navigation_item_id
  itemForm.value = {
    page_key: item.page_key,
    group_id: item.c_group_id,
    title: item.c_title || '',
    icon: item.c_icon || 'file-text',
    ordering: Number(item.c_order ?? 100),
    state: item.c_state || 'active'
  }
  itemEditorOpen.value = true
  groupEditorOpen.value = false
  errorMessage.value = ''
  successMessage.value = ''
}

async function saveGroup() {
  if (!groupForm.value.group_code.trim() || !groupForm.value.title.trim()) return
  saving.value = true
  errorMessage.value = ''
  try {
    const payload = {
      ...groupForm.value,
      group_code: groupForm.value.group_code.trim().toUpperCase(),
      title: groupForm.value.title.trim(),
      icon: groupForm.value.icon.trim() || 'folder',
      parent_group_id: groupForm.value.parent_group_id || null,
      ordering: Number(groupForm.value.ordering)
    }
    if (editingGroupId.value) await axios.put(`/navigation/admin/groups/${editingGroupId.value}`, payload)
    else await axios.post('/navigation/admin/groups', payload)
    groupEditorOpen.value = false
    successMessage.value = text('saved')
    await loadCatalog()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || error?.message || 'Unable to save navigation group.'
  } finally {
    saving.value = false
  }
}

async function saveItem() {
  if (!itemForm.value.page_key) {
    errorMessage.value = text('choosePage')
    return
  }
  if (!itemForm.value.group_id) {
    errorMessage.value = text('chooseGroup')
    return
  }
  saving.value = true
  errorMessage.value = ''
  try {
    const payload = {
      ...itemForm.value,
      title: itemForm.value.title.trim() || null,
      icon: itemForm.value.icon.trim() || 'file-text',
      ordering: Number(itemForm.value.ordering)
    }
    if (editingItemId.value) await axios.put(`/navigation/admin/items/${editingItemId.value}`, payload)
    else await axios.post('/navigation/admin/items', payload)
    itemEditorOpen.value = false
    successMessage.value = text('saved')
    await loadCatalog()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || error?.message || 'Unable to save page assignment.'
  } finally {
    saving.value = false
  }
}

async function deactivateGroup(group) {
  if (!window.confirm(text('confirmDeactivate'))) return
  errorMessage.value = ''
  try {
    await axios.delete(`/navigation/admin/groups/${group.c_group_id}`)
    successMessage.value = text('saved')
    await loadCatalog()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || error?.message || 'Unable to deactivate group.'
  }
}

async function changeItemGroup(item, rawGroupId) {
  const groupId = Number(rawGroupId)
  if (!groupId || groupId === Number(item.c_group_id)) return
  const nextSaving = new Set(savingItemIds.value)
  nextSaving.add(item.c_navigation_item_id)
  savingItemIds.value = nextSaving
  errorMessage.value = ''
  successMessage.value = ''
  try {
    await axios.patch(`/navigation/admin/items/${item.c_navigation_item_id}/group`, {
      group_id: groupId
    })
    successMessage.value = text('saved')
    await loadCatalog()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || error?.message || 'Unable to move page to the selected group.'
    await loadCatalog()
  } finally {
    const remaining = new Set(savingItemIds.value)
    remaining.delete(item.c_navigation_item_id)
    savingItemIds.value = remaining
  }
}

async function deactivateItem(item) {
  if (!window.confirm(text('confirmDeactivate'))) return
  errorMessage.value = ''
  try {
    await axios.delete(`/navigation/admin/items/${item.c_navigation_item_id}`)
    successMessage.value = text('saved')
    await loadCatalog()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || error?.message || 'Unable to deactivate page assignment.'
  }
}

watch(language, async () => {
  await loadLabels()
  await Promise.all([loadPageTranslations(), loadGroupTranslations()])
})
onMounted(async () => {
  await loadLabels()
  await loadCatalog()
})
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen">
    <TopControls pageTitleKey="navigation.manager.title" />
    <main class="mx-auto w-full max-w-[1500px] px-3 pb-8 pt-20 sm:px-5">
      <header class="pulsar-surface dashboard-panel mb-4 flex flex-wrap items-center justify-between gap-3 p-4 sm:p-5">
        <div class="min-w-0">
          <h1 class="text-lg font-bold text-label">{{ text('title') }}</h1>
          <p class="mt-1 text-xs text-muted">{{ text('subtitle') }}</p>
        </div>
        <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary" @click="router.push('/dashboard')">{{ text('back') }}</button>
      </header>

      <div v-if="errorMessage" class="mb-3 rounded-lg border border-rose-300 bg-rose-50 px-3 py-2 text-xs text-rose-700 dark:border-rose-900/50 dark:bg-rose-950/20 dark:text-rose-300" role="alert">{{ errorMessage }}</div>
      <div v-if="successMessage" class="mb-3 rounded-lg border border-emerald-300 bg-emerald-50 px-3 py-2 text-xs text-emerald-700 dark:border-emerald-900/50 dark:bg-emerald-950/20 dark:text-emerald-300" role="status">{{ successMessage }}</div>
      <input v-model="searchQuery" type="search" class="mb-3 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" :placeholder="text('search')" />

      <section class="pulsar-surface dashboard-panel mb-4 overflow-hidden border-t-4 border-violet-500 p-4 sm:p-5">
        <div class="mb-3 flex flex-wrap items-center justify-between gap-2 rounded-xl bg-gradient-to-r from-violet-500/10 via-indigo-500/5 to-transparent px-3 py-3">
          <div class="flex items-center gap-3">
            <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-violet-500/15 text-violet-600 dark:text-violet-300"><i class="fa-solid fa-layer-group"></i></span>
            <div>
              <h2 class="text-sm font-bold text-violet-700 dark:text-violet-300">{{ text('groups') }}</h2>
              <p class="mt-0.5 text-[10px] text-muted">{{ groups.length }} {{ isPersian ? 'گروه تعریف‌شده' : 'defined groups' }}</p>
            </div>
          </div>
          <div class="flex gap-2">
            <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs font-semibold text-label hover:border-primary" :disabled="loading" @click="loadCatalog">{{ text('refresh') }}</button>
            <button type="button" class="rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white hover:opacity-90" @click="openNewGroup">{{ text('addGroup') }}</button>
          </div>
        </div>

        <div v-if="groupEditorOpen" class="mb-4 rounded-xl border border-primary/40 bg-panel/60 p-4">
          <h3 class="mb-3 text-sm font-semibold text-label">{{ editingGroupId ? text('editGroup') : text('addGroup') }}</h3>
          <div class="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-3">
            <label class="text-xs text-muted">{{ text('code') }}
              <input v-model="groupForm.group_code" maxlength="80" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" placeholder="BUSINESS" />
              <span class="mt-1 block text-[10px]">{{ text('groupCodeHint') }}</span>
            </label>
            <label class="text-xs text-muted">{{ text('titleField') }}
              <input v-model="groupForm.title" maxlength="160" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" />
            </label>
            <label class="text-xs text-muted">{{ text('icon') }}
              <input v-model="groupForm.icon" maxlength="80" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" placeholder="briefcase" />
            </label>
            <label class="text-xs text-muted">{{ text('parent') }}
              <select v-model="groupForm.parent_group_id" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
                <option :value="null">{{ text('root') }}</option>
                <option v-for="group in filteredGroups" :key="group.c_group_id" :value="group.c_group_id" :disabled="group.c_group_id === editingGroupId">{{ groupTitle(group) }} · {{ group.c_group_code }}</option>
              </select>
            </label>
            <label class="text-xs text-muted">{{ text('order') }}
              <input v-model.number="groupForm.ordering" type="number" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" />
            </label>
            <label class="text-xs text-muted">{{ text('state') }}
              <select v-model="groupForm.state" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
                <option value="active">{{ text('active') }}</option><option value="inactive">{{ text('inactive') }}</option>
              </select>
            </label>
          </div>
          <div class="mt-3 flex justify-end gap-2">
            <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label" @click="groupEditorOpen = false">{{ text('cancel') }}</button>
            <button type="button" class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white disabled:opacity-50" :disabled="saving || !groupForm.group_code.trim() || !groupForm.title.trim()" @click="saveGroup">{{ text('save') }}</button>
          </div>
        </div>

        <div v-if="loading" class="py-6 text-center text-xs text-muted">...</div>
        <div v-else-if="!filteredGroups.length" class="rounded-lg bg-panel px-3 py-6 text-center text-xs text-muted">{{ text('emptyGroups') }}</div>
        <div v-else class="overflow-x-auto rounded-lg border border-border">
          <table class="w-full min-w-[700px] text-xs">
            <thead class="bg-panel-alt text-left text-muted"><tr>
              <th class="px-3 py-2">{{ text('code') }}</th><th class="px-3 py-2">{{ text('titleField') }}</th><th class="px-3 py-2">{{ text('parent') }}</th><th class="px-3 py-2">{{ text('icon') }}</th><th class="px-3 py-2">{{ text('order') }}</th><th class="px-3 py-2">{{ text('state') }}</th><th class="px-3 py-2"></th>
            </tr></thead>
            <tbody><tr v-for="group in groups" :key="group.c_group_id" class="border-t border-border">
              <td class="px-3 py-2 font-mono text-muted">{{ group.c_group_code }}</td><td class="px-3 py-2">
                <div class="inline-flex items-center rounded-lg border border-violet-200/70 bg-violet-50/80 px-2.5 py-1.5 font-semibold text-violet-800 dark:border-violet-800/60 dark:bg-violet-950/30 dark:text-violet-200">{{ groupTitle(group) }}</div>
                <div class="mt-1 text-[10px] text-muted">{{ group.c_title }}</div>
              </td>
              <td class="px-3 py-2 text-muted">{{ groupTitle(groups.find(parent => parent.c_group_id === group.c_parent_group_id)) || '—' }}</td>
              <td class="px-3 py-2 text-muted">{{ group.c_icon }}</td><td class="px-3 py-2 text-muted">{{ group.c_order }}</td>
              <td class="px-3 py-2"><span :class="group.c_state === 'active' ? 'text-emerald-600' : 'text-muted'">{{ group.c_state }}</span></td>
              <td class="px-3 py-2 text-right whitespace-nowrap"><button type="button" class="px-2 py-1 text-primary" @click="editGroup(group)">{{ text('editGroup') }}</button><button type="button" class="px-2 py-1 text-rose-500" :disabled="group.c_state !== 'active'" @click="deactivateGroup(group)">{{ text('inactive') }}</button></td>
            </tr></tbody>
          </table>
        </div>
      </section>

      <section class="pulsar-surface dashboard-panel p-4 sm:p-5">
        <div class="mb-3 flex flex-wrap items-center justify-between gap-2 rounded-xl bg-gradient-to-r from-sky-500/10 via-cyan-500/5 to-transparent px-3 py-3">
          <div class="flex items-center gap-3">
            <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-sky-500/15 text-sky-600 dark:text-sky-300"><i class="fa-solid fa-file-lines"></i></span>
            <div>
              <h2 class="text-sm font-bold text-sky-700 dark:text-sky-300">{{ text('items') }}</h2>
              <p class="mt-0.5 text-[10px] text-muted">{{ items.length }} {{ isPersian ? 'صفحه منتسب‌شده' : 'assigned pages' }}</p>
            </div>
          </div>
          <button type="button" class="rounded-lg bg-primary px-3 py-2 text-xs font-semibold text-white hover:opacity-90" @click="openNewItem">{{ text('addPage') }}</button>
        </div>

        <div v-if="itemEditorOpen" class="mb-4 rounded-xl border border-primary/40 bg-panel/60 p-4">
          <h3 class="mb-3 text-sm font-semibold text-label">{{ editingItemId ? text('editPage') : text('addPage') }}</h3>
          <div class="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-3">
            <label class="text-xs text-muted">{{ text('page') }}
              <select v-model="itemForm.page_key" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
                <option value="">—</option>
                <option v-for="page in pages" :key="page.page_key" :value="page.page_key" :disabled="!editingItemId && assignedPageKeys.has(page.page_key)" >{{ pageTitle(page) }} — {{ page.physical_page_title || page.page_key }} · {{ page.page_key }}</option>
              </select>
            </label>
            <label class="text-xs text-muted">{{ text('group') }}
              <select v-model.number="itemForm.group_id" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
                <option :value="null">—</option><option v-for="group in activeGroups" :key="group.c_group_id" :value="group.c_group_id">{{ groupTitle(group) }}</option>
              </select>
            </label>
            <label class="text-xs text-muted">{{ text('titleField') }}
              <input v-model="itemForm.title" maxlength="160" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" />
            </label>
            <label class="text-xs text-muted">{{ text('icon') }}
              <input v-model="itemForm.icon" maxlength="80" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" />
            </label>
            <label class="text-xs text-muted">{{ text('order') }}
              <input v-model.number="itemForm.ordering" type="number" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label" />
            </label>
            <label class="text-xs text-muted">{{ text('state') }}
              <select v-model="itemForm.state" class="mt-1 w-full rounded-lg border border-border bg-panel px-3 py-2 text-xs text-label">
                <option value="active">{{ text('active') }}</option><option value="inactive">{{ text('inactive') }}</option>
              </select>
            </label>
          </div>
          <div class="mt-3 flex justify-end gap-2">
            <button type="button" class="rounded-lg border border-border px-3 py-2 text-xs text-label" @click="itemEditorOpen = false">{{ text('cancel') }}</button>
            <button type="button" class="rounded-lg bg-primary px-4 py-2 text-xs font-semibold text-white disabled:opacity-50" :disabled="saving || !itemForm.page_key || !itemForm.group_id" @click="saveItem">{{ text('save') }}</button>
          </div>
        </div>

        <div v-if="loading" class="py-6 text-center text-xs text-muted">...</div>
        <div v-else-if="!filteredItems.length" class="rounded-lg bg-panel px-3 py-6 text-center text-xs text-muted">{{ text('emptyItems') }}</div>
        <div v-else class="overflow-x-auto rounded-lg border border-border">
          <table class="w-full min-w-[760px] text-xs">
            <thead class="bg-panel-alt text-left text-muted"><tr>
              <th class="px-3 py-2">{{ text('page') }}</th><th class="px-3 py-2">{{ text('group') }}</th><th class="px-3 py-2">{{ text('titleField') }}</th><th class="px-3 py-2">{{ text('icon') }}</th><th class="px-3 py-2">{{ text('order') }}</th><th class="px-3 py-2">{{ text('state') }}</th><th class="px-3 py-2"></th>
            </tr></thead>
            <tbody><tr v-for="item in filteredItems" :key="item.c_navigation_item_id" class="border-t border-border">
              <td class="px-3 py-2">
                <div class="font-semibold text-label">{{ pageTitle(item) }}</div>
                <div class="mt-0.5 text-[11px] text-muted">{{ item.physical_page_title || item.page_key }}</div>
                <div class="mt-1 font-mono text-[10px] text-muted/80">{{ item.page_key }}</div>
              </td>
              <td class="px-3 py-2">
                <select
                  :value="item.c_group_id"
                  :disabled="savingItemIds.has(item.c_navigation_item_id) || !activeGroups.length"
                  class="min-w-[150px] rounded-lg border border-border bg-panel px-2.5 py-2 text-xs font-medium text-label focus:border-primary focus:outline-none focus:ring-2 focus:ring-primary/20 disabled:opacity-60"
                  :aria-label="`${text('moveGroup')}: ${pageTitle(item)}`"
                  @change="changeItemGroup(item, $event.target.value)"
                >
                  <option v-for="group in activeGroups" :key="group.c_group_id" :value="group.c_group_id">{{ groupTitle(group) }}</option>
                </select>
                <span v-if="savingItemIds.has(item.c_navigation_item_id)" class="mt-1 block text-[10px] text-muted">{{ text('savingGroup') }}</span>
              </td><td class="px-3 py-2 text-label">{{ item.c_title || pageTitle(item) }}</td><td class="px-3 py-2 text-muted">{{ item.c_icon }}</td><td class="px-3 py-2 text-muted">{{ item.c_order }}</td>
              <td class="px-3 py-2"><span :class="item.c_state === 'active' ? 'text-emerald-600' : 'text-muted'">{{ item.c_state }}</span></td>
              <td class="px-3 py-2 text-right whitespace-nowrap"><button type="button" class="px-2 py-1 text-primary" @click="editItem(item)">{{ text('editPage') }}</button><button type="button" class="px-2 py-1 text-rose-500" :disabled="item.c_state !== 'active'" @click="deactivateItem(item)">{{ text('inactive') }}</button></td>
            </tr></tbody>
          </table>
        </div>
      </section>
    </main>
  </div>
</template>
