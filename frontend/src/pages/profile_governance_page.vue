<!--
File: frontend/src/pages/profile_governance_page.vue
Description: Profile administrator workspace for member roles and access requests.
Modified: 2026-12-12 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'

const { translate } = useTranslation()
const translations = ref({})
const workspace = ref(null)
const members = ref([])
const requests = ref([])
const loading = ref(false)
const saving = ref(false)
const errorMessage = ref('')
const successMessage = ref('')

const selectedMemberId = ref('')
const requestType = ref('PAGE_ACCESS')
const pageKey = ref('')
const permissionCode = ref('')
const requestReason = ref('')
const requestedAccess = ref({
  view: true,
  insert: false,
  update: false,
  delete: false
})

const memberOptions = computed(() => members.value.filter(member => member.state === 'active'))
const hasRequestedAccess = computed(() => Object.values(requestedAccess.value).some(Boolean))

const translationKeys = [
  'profile.governance.title', 'profile.governance.subtitle',
  'profile.governance.members', 'profile.governance.appoint',
  'profile.governance.remove', 'profile.governance.role',
  'profile.governance.email', 'profile.governance.access_requests',
  'profile.governance.new_request', 'profile.governance.target_member',
  'profile.governance.request_type', 'profile.governance.page_access',
  'profile.governance.permission', 'profile.governance.page_key',
  'profile.governance.permission_code', 'profile.governance.reason',
  'profile.governance.submit', 'profile.governance.status',
  'profile.governance.no_members', 'profile.governance.no_requests',
  'profile.governance.forbidden', 'profile.governance.load_error',
  'profile.governance.success', 'profile.governance.view',
  'profile.governance.insert', 'profile.governance.update',
  'profile.governance.delete', 'profile.governance.renderer',
  'profile.governance.menu_notice', 'profile.governance.loading',
  'profile.governance.select_member', 'profile.governance.appoint_error',
  'profile.governance.remove_error', 'profile.governance.submit_error'
]

async function loadTranslations() {
  const entries = await Promise.all(
    translationKeys.map(async key => [key, await translate(key, language.value)])
  )
  translations.value = Object.fromEntries(entries)
}

function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : fallback
}

async function loadWorkspace() {
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await axios.get('/profile/workspace')
    workspace.value = response.data
    if (!workspace.value?.is_profile_admin) {
      errorMessage.value = t('profile.governance.forbidden', 'Only profile administrators can manage profile membership and access requests.')
      return
    }
    await Promise.all([loadMembers(), loadRequests()])
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.governance.load_error', 'Unable to load profile governance information.')
  } finally {
    loading.value = false
  }
}

async function loadMembers() {
  const response = await axios.get(`/profile/${workspace.value.profile_id}/members`)
  members.value = response.data || []
}

async function loadRequests() {
  const response = await axios.get(`/profile/${workspace.value.profile_id}/access-requests`)
  requests.value = response.data || []
}

async function appointAdministrator() {
  if (!selectedMemberId.value) return
  saving.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    await axios.post(
      `/profile/${workspace.value.profile_id}/administrators`,
      null,
      { params: { target_user_id: selectedMemberId.value } }
    )
    successMessage.value = t('profile.governance.success', 'Profile administrator assignment updated.')
    selectedMemberId.value = ''
    await loadMembers()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.governance.appoint_error', 'Unable to appoint administrator.')
  } finally {
    saving.value = false
  }
}

async function removeAdministrator(userId) {
  saving.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    await axios.delete(`/profile/${workspace.value.profile_id}/administrators/${userId}`)
    successMessage.value = t('profile.governance.success', 'Profile administrator assignment updated.')
    await loadMembers()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.governance.remove_error', 'Unable to remove administrator.')
  } finally {
    saving.value = false
  }
}

async function submitAccessRequest() {
  if (!selectedMemberId.value || !requestReason.value.trim()) return
  saving.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const payload = {
      target_user_id: selectedMemberId.value,
      request_type: requestType.value,
      page_key: requestType.value === 'PAGE_ACCESS' ? pageKey.value.trim() : null,
      permission_code: requestType.value === 'PERMISSION' ? permissionCode.value.trim() : null,
      requested_access: requestType.value === 'PAGE_ACCESS'
        ? Object.fromEntries(Object.entries(requestedAccess.value).filter(([, enabled]) => enabled))
        : {},
      reason: requestReason.value.trim()
    }
    await axios.post(`/profile/${workspace.value.profile_id}/access-requests`, payload)
    successMessage.value = t('profile.governance.success', 'Access request submitted for commercial system review.')
    requestReason.value = ''
    pageKey.value = ''
    permissionCode.value = ''
    await loadRequests()
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.governance.submit_error', 'Unable to submit access request.')
  } finally {
    saving.value = false
  }
}

watch(language, loadTranslations)

onMounted(async () => {
  await loadTranslations()
  await loadWorkspace()
})
</script>

<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen">
    <TopControls pageTitleKey="profile_governance_page" />
    <main class="mx-auto w-full max-w-[1250px] px-3 pb-10 pt-20 sm:px-5">
      <header class="mb-5">
        <h1 class="text-xl font-bold text-label">{{ t('profile.governance.title', 'Profile Administration') }}</h1>
        <p class="mt-1 text-sm text-muted">{{ t('profile.governance.subtitle', 'Manage profile administrators and submit access requests for members.') }}</p>
      </header>

      <div v-if="loading" class="pulsar-surface p-5 text-sm text-muted">{{ t('profile.governance.loading', 'Loading...') }}</div>
      <div v-else-if="errorMessage" class="mb-4 rounded-xl border border-rose-500/30 bg-rose-500/10 p-4 text-sm text-rose-600" role="alert">
        {{ errorMessage }}
      </div>
      <template v-else-if="workspace?.is_profile_admin">
        <div v-if="successMessage" class="mb-4 rounded-xl border border-emerald-500/30 bg-emerald-500/10 p-3 text-sm text-emerald-600" role="status">
          {{ successMessage }}
        </div>

        <section class="pulsar-surface mb-4 p-4 sm:p-5">
          <div class="mb-3 flex items-center justify-between gap-3">
            <h2 class="text-base font-bold text-label">{{ t('profile.governance.members', 'Profile Members') }}</h2>
            <span class="text-xs text-muted">{{ members.length }}</span>
          </div>
          <div v-if="memberOptions.length" class="mb-4 flex flex-wrap gap-2">
            <select v-model="selectedMemberId" class="pulsar-field min-w-[220px] flex-1">
              <option value="" disabled>{{ t('profile.governance.appoint', 'Select a member to appoint') }}</option>
              <option v-for="member in memberOptions.filter(item => item.role_code === 'MEMBER')" :key="member.user_id" :value="member.user_id">
                {{ member.full_name || member.email }}
              </option>
            </select>
            <button type="button" class="rounded-xl bg-button px-4 py-2 text-sm font-semibold text-button disabled:opacity-50" :disabled="saving || !selectedMemberId" @click="appointAdministrator">
              {{ t('profile.governance.appoint', 'Appoint administrator') }}
            </button>
          </div>
          <div v-if="members.length" class="overflow-x-auto">
            <table class="w-full min-w-[520px] text-start text-sm">
              <thead class="text-xs text-muted">
                <tr class="border-b border-border">
                  <th class="px-2 py-2 text-start">{{ t('profile.governance.email', 'Member') }}</th>
                  <th class="px-2 py-2 text-start">{{ t('profile.governance.role', 'Role') }}</th>
                  <th class="px-2 py-2 text-end"> </th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="member in members" :key="member.user_id" class="border-b border-border/70">
                  <td class="px-2 py-3">
                    <div class="font-medium text-label">{{ member.full_name || member.email }}</div>
                    <div class="text-xs text-muted">{{ member.email }}</div>
                  </td>
                  <td class="px-2 py-3 text-label">{{ member.role_code }}</td>
                  <td class="px-2 py-3 text-end">
                    <button v-if="member.role_code === 'ADMIN'" type="button" class="text-xs font-semibold text-rose-600 disabled:opacity-50" :disabled="saving" @click="removeAdministrator(member.user_id)">
                      {{ t('profile.governance.remove', 'Remove admin') }}
                    </button>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
          <p v-else class="text-sm text-muted">{{ t('profile.governance.no_members', 'No profile members found.') }}</p>
        </section>

        <section class="pulsar-surface mb-4 p-4 sm:p-5">
          <h2 class="mb-3 text-base font-bold text-label">{{ t('profile.governance.new_request', 'Request application access') }}</h2>
          <div class="grid grid-cols-1 gap-3 md:grid-cols-2">
            <label class="text-xs font-semibold text-label">
              {{ t('profile.governance.target_member', 'Target member') }}
              <select v-model="selectedMemberId" class="pulsar-field mt-1">
                <option value="" disabled>{{ t('profile.governance.select_member', 'Select member') }}</option>
                <option v-for="member in memberOptions" :key="member.user_id" :value="member.user_id">
                  {{ member.full_name || member.email }}
                </option>
              </select>
            </label>
            <label class="text-xs font-semibold text-label">
              {{ t('profile.governance.request_type', 'Request type') }}
              <select v-model="requestType" class="pulsar-field mt-1">
                <option value="PAGE_ACCESS">{{ t('profile.governance.page_access', 'Page access') }}</option>
                <option value="PERMISSION">{{ t('profile.governance.permission', 'System permission') }}</option>
              </select>
            </label>
            <label v-if="requestType === 'PAGE_ACCESS'" class="text-xs font-semibold text-label md:col-span-2">
              {{ t('profile.governance.page_key', 'Page key') }}
              <input v-model="pageKey" class="pulsar-field mt-1" maxlength="255" placeholder="page_key" />
            </label>
            <label v-else class="text-xs font-semibold text-label md:col-span-2">
              {{ t('profile.governance.permission_code', 'Permission code') }}
              <input v-model="permissionCode" class="pulsar-field mt-1" maxlength="150" placeholder="PERMISSION.CODE" />
            </label>
          </div>
          <div v-if="requestType === 'PAGE_ACCESS'" class="my-3 flex flex-wrap gap-x-5 gap-y-2">
            <label v-for="action in ['view', 'insert', 'update', 'delete']" :key="action" class="flex items-center gap-2 text-xs text-label">
              <input v-model="requestedAccess[action]" type="checkbox" />
              {{ t(`profile.governance.${action}`, action) }}
            </label>
          </div>
          <label class="block text-xs font-semibold text-label">
            {{ t('profile.governance.reason', 'Business justification') }}
            <textarea v-model="requestReason" class="pulsar-field mt-1 min-h-[90px]" maxlength="8000" />
          </label>
          <div class="mt-3 flex flex-wrap items-center justify-between gap-3">
            <p class="max-w-2xl text-xs text-muted">{{ t('profile.governance.menu_notice', 'This submits a request only. The commercial system administrator decides and applies menu and permission changes.') }}</p>
            <button type="button" class="rounded-xl bg-button px-4 py-2 text-sm font-semibold text-button disabled:opacity-50" :disabled="saving || !selectedMemberId || requestReason.trim().length < 5 || (requestType === 'PAGE_ACCESS' ? (!pageKey.trim() || !hasRequestedAccess) : !permissionCode.trim())" @click="submitAccessRequest">
              {{ t('profile.governance.submit', 'Submit request') }}
            </button>
          </div>
        </section>

        <section class="pulsar-surface p-4 sm:p-5">
          <div class="mb-3 flex items-center justify-between gap-3">
            <h2 class="text-base font-bold text-label">{{ t('profile.governance.access_requests', 'Access requests') }}</h2>
            <span class="text-xs text-muted">{{ requests.length }}</span>
          </div>
          <div v-if="requests.length" class="space-y-2">
            <article v-for="request in requests" :key="request.request_id" class="rounded-xl border border-border p-3">
              <div class="flex flex-wrap items-center justify-between gap-2">
                <span class="text-sm font-semibold text-label">{{ request.target_email }}</span>
                <span class="rounded-full bg-primary/10 px-2.5 py-1 text-xs font-semibold text-primary">{{ request.status }}</span>
              </div>
              <p class="mt-1 text-xs text-muted">{{ request.request_type }} · {{ request.page_key || request.permission_code }}</p>
              <p class="mt-2 text-sm text-label">{{ request.reason }}</p>
              <p v-if="request.admin_note" class="mt-2 text-xs text-muted">{{ request.admin_note }}</p>
            </article>
          </div>
          <p v-else class="text-sm text-muted">{{ t('profile.governance.no_requests', 'No access requests have been submitted.') }}</p>
        </section>
      </template>
    </main>
  </div>
</template>
