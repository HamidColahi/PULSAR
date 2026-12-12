<!--
File: frontend/src/pages/profile_governance_page.vue
Description: Profile administrator workspace for member roles and access requests.
Modified: 2026-12-12 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'

const { translate } = useTranslation()
const translations = ref({})
const workspace = ref(null)
const members = ref([])
const requests = ref([])
const profileIdentity = reactive({
  organization_name: '', legal_national_id: '', economic_code: '',
  registration_number: '', registration_date: '', description: '', media_data: {}
})
const profileContact = reactive({ addresses: [], contacts: [] })
const identitySaving = ref(false)
const identityMessage = ref('')
const identitySaved = ref(false)
const contactSaving = ref(false)
const contactMessage = ref('')
const contactSaved = ref(false)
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
  'common.back_to_dashboard',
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
  'profile.governance.remove_error', 'profile.governance.submit_error',
  'profile.identity.title', 'profile.identity.organization_name',
  'profile.identity.legal_national_id', 'profile.identity.economic_code',
  'profile.identity.registration_number', 'profile.identity.registration_date',
  'profile.identity.description', 'profile.identity.save', 'profile.identity.success',
  'profile.identity.error', 'profile.identity.contacts', 'profile.identity.addresses',
  'profile.identity.add_address', 'profile.identity.country', 'profile.identity.region',
  'profile.identity.city', 'profile.identity.postal_code', 'profile.identity.address_text',
  'profile.identity.add_contact', 'profile.identity.contact_type', 'profile.identity.contact_value',
  'profile.identity.primary', 'profile.identity.remove', 'profile.identity.save_contacts',
  'profile.identity.contacts_success', 'profile.identity.contacts_error'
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
    await Promise.all([loadMembers(), loadRequests(), loadProfileIdentity()])
  } catch (error) {
    errorMessage.value = error?.response?.data?.detail || t('profile.governance.load_error', 'Unable to load profile governance information.')
  } finally {
    loading.value = false
  }
}


async function loadProfileIdentity() {
  const [identityResponse, contactResponse] = await Promise.all([
    axios.get(`/profile/${workspace.value.profile_id}/identity`),
    axios.get(`/profile/${workspace.value.profile_id}/contact`)
  ])
  Object.assign(profileIdentity, identityResponse.data || {})
  profileIdentity.registration_date = profileIdentity.registration_date || ''
  const data = contactResponse.data?.c_contact_data || { addresses: [], contacts: [] }
  profileContact.addresses = Array.isArray(data.addresses) ? data.addresses : []
  profileContact.contacts = Array.isArray(data.contacts) ? data.contacts : []
}

function addProfileAddress() {
  profileContact.addresses.push({ label: '', country: '', region: '', city: '', postal_code: '', address: '', is_primary: false })
}
function addProfileContact() {
  profileContact.contacts.push({ type: 'PHONE', value: '', label: '', is_primary: false })
}
async function saveProfileIdentity() {
  identitySaving.value = true
  identitySaved.value = false
  identityMessage.value = ''
  try {
    await axios.put(`/profile/${workspace.value.profile_id}/identity`, {
      ...profileIdentity,
      registration_date: profileIdentity.registration_date || null,
      first_name: null,
      last_name: null,
      birth_date: null,
      national_id: null
    })
    identitySaved.value = true
    identityMessage.value = t('profile.identity.success', 'Organization identity saved successfully.')
  } catch (error) {
    identityMessage.value = error?.response?.data?.detail || t('profile.identity.error', 'Unable to save organization identity.')
  } finally {
    identitySaving.value = false
  }
}
async function saveProfileContacts() {
  contactSaving.value = true
  contactSaved.value = false
  contactMessage.value = ''
  try {
    await axios.put(`/profile/${workspace.value.profile_id}/contact`, {
      addresses: profileContact.addresses,
      contacts: profileContact.contacts
    })
    contactSaved.value = true
    contactMessage.value = t('profile.identity.contacts_success', 'Profile addresses and contacts saved successfully.')
  } catch (error) {
    contactMessage.value = error?.response?.data?.detail || t('profile.identity.contacts_error', 'Unable to save profile addresses and contacts.')
  } finally {
    contactSaving.value = false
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
        <div class="mb-4 flex justify-start">
          <router-link
            to="/dashboard"
            class="inline-flex items-center gap-2 rounded-xl border border-border bg-panel px-3 py-2 text-sm font-semibold text-label transition hover:bg-panel-alt focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
            :aria-label="t('common.back_to_dashboard', 'Back to dashboard')"
            :title="t('common.back_to_dashboard', 'Back to dashboard')"
          >
            <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <path d="M19 12H5" />
              <path d="m12 19-7-7 7-7" />
            </svg>
            <span>{{ t('common.back_to_dashboard', 'Back to dashboard') }}</span>
          </router-link>
        </div>
        <h1 class="text-xl font-bold text-label">{{ t('profile.governance.title', 'Profile Administration') }}</h1>
        <p class="mt-1 text-sm text-muted">{{ t('profile.governance.subtitle', 'Manage profile administrators and submit access requests for members.') }}</p>
      </header>

      <div v-if="loading" class="pulsar-surface p-5 text-sm text-muted">{{ t('profile.governance.loading', 'Loading...') }}</div>
      <div v-else-if="errorMessage" class="mb-4 rounded-xl border border-rose-500/30 bg-rose-500/10 p-4 text-sm text-rose-600" role="alert">
        {{ errorMessage }}
      </div>
      <template v-else-if="workspace?.is_profile_admin">

        <section class="pulsar-surface mb-4 p-4 sm:p-5">
          <div class="mb-4">
            <h2 class="text-base font-bold text-label">{{ t('profile.identity.title', 'Organization identity') }}</h2>
            <p class="mt-1 text-xs text-muted">{{ workspace.profile_title }}</p>
          </div>
          <form class="grid grid-cols-1 gap-3 md:grid-cols-2" @submit.prevent="saveProfileIdentity">
            <label class="text-xs font-semibold text-label md:col-span-2">
              {{ t('profile.identity.organization_name', 'Legal organization name') }}
              <input v-model="profileIdentity.organization_name" class="pulsar-field mt-1" maxlength="300" />
            </label>
            <label class="text-xs font-semibold text-label">
              {{ t('profile.identity.legal_national_id', 'Legal national ID') }}
              <input v-model="profileIdentity.legal_national_id" class="pulsar-field mt-1" maxlength="40" />
            </label>
            <label class="text-xs font-semibold text-label">
              {{ t('profile.identity.economic_code', 'Economic code') }}
              <input v-model="profileIdentity.economic_code" class="pulsar-field mt-1" maxlength="60" />
            </label>
            <label class="text-xs font-semibold text-label">
              {{ t('profile.identity.registration_number', 'Registration number') }}
              <input v-model="profileIdentity.registration_number" class="pulsar-field mt-1" maxlength="80" />
            </label>
            <label class="text-xs font-semibold text-label">
              {{ t('profile.identity.registration_date', 'Registration date') }}
              <input v-model="profileIdentity.registration_date" class="pulsar-field mt-1" type="date" />
            </label>
            <label class="text-xs font-semibold text-label md:col-span-2">
              {{ t('profile.identity.description', 'Organization description') }}
              <textarea v-model="profileIdentity.description" class="pulsar-field mt-1 min-h-24" maxlength="4000" />
            </label>
            <div class="flex flex-wrap items-center justify-between gap-3 md:col-span-2">
              <p v-if="identityMessage" class="text-xs" :class="identitySaved ? 'text-emerald-600' : 'text-rose-600'" role="status">{{ identityMessage }}</p>
              <button type="submit" class="ms-auto rounded-xl bg-button px-4 py-2 text-sm font-semibold text-button disabled:opacity-50" :disabled="identitySaving">
                {{ identitySaving ? t('profile.governance.loading', 'Saving...') : t('profile.identity.save', 'Save organization identity') }}
              </button>
            </div>
          </form>
        </section>

        <section class="pulsar-surface mb-4 p-4 sm:p-5">
          <div class="mb-3 flex flex-wrap items-center justify-between gap-2">
            <h2 class="text-base font-bold text-label">{{ t('profile.identity.contacts', 'Organization addresses and contacts') }}</h2>
            <div class="flex gap-2">
              <button type="button" class="rounded-lg bg-primary/10 px-3 py-1.5 text-xs font-semibold text-primary" @click="addProfileAddress">{{ t('profile.identity.add_address', 'Add address') }}</button>
              <button type="button" class="rounded-lg bg-primary/10 px-3 py-1.5 text-xs font-semibold text-primary" @click="addProfileContact">{{ t('profile.identity.add_contact', 'Add contact') }}</button>
            </div>
          </div>
          <h3 class="mb-2 text-xs font-semibold text-label">{{ t('profile.identity.addresses', 'Addresses') }}</h3>
          <div v-for="(address, index) in profileContact.addresses" :key="'address-' + index" class="mb-3 grid grid-cols-1 gap-2 border-b border-border pb-3 sm:grid-cols-2">
            <input v-model="address.label" class="pulsar-field" :placeholder="t('profile.identity.label', 'Label')" />
            <input v-model="address.country" class="pulsar-field" :placeholder="t('profile.identity.country', 'Country')" />
            <input v-model="address.region" class="pulsar-field" :placeholder="t('profile.identity.region', 'State / Province')" />
            <input v-model="address.city" class="pulsar-field" :placeholder="t('profile.identity.city', 'City')" />
            <input v-model="address.postal_code" class="pulsar-field" :placeholder="t('profile.identity.postal_code', 'Postal code')" />
            <label class="flex items-center gap-2 text-xs text-label"><input v-model="address.is_primary" type="checkbox" />{{ t('profile.identity.primary', 'Primary') }}</label>
            <textarea v-model="address.address" class="pulsar-field min-h-20 sm:col-span-2" :placeholder="t('profile.identity.address_text', 'Street address')" />
            <button type="button" class="text-start text-xs font-semibold text-rose-600 sm:col-span-2" @click="profileContact.addresses.splice(index, 1)">{{ t('profile.identity.remove', 'Remove') }}</button>
          </div>
          <h3 class="mb-2 mt-4 text-xs font-semibold text-label">{{ t('profile.identity.communication', 'Communication channels') }}</h3>
          <div v-for="(item, index) in profileContact.contacts" :key="'contact-' + index" class="mb-3 grid grid-cols-1 gap-2 border-b border-border pb-3 sm:grid-cols-3">
            <select v-model="item.type" class="pulsar-field">
              <option value="PHONE">{{ t('identity.phone', 'Phone') }}</option><option value="MOBILE">{{ t('identity.mobile', 'Mobile') }}</option><option value="EMAIL">{{ t('identity.email_contact', 'Email') }}</option><option value="WEBSITE">{{ t('identity.website', 'Website') }}</option><option value="OTHER">{{ t('identity.other', 'Other') }}</option>
            </select>
            <input v-model="item.value" class="pulsar-field" :placeholder="t('profile.identity.contact_value', 'Contact value')" />
            <label class="flex items-center gap-2 text-xs text-label"><input v-model="item.is_primary" type="checkbox" />{{ t('profile.identity.primary', 'Primary') }}</label>
            <button type="button" class="text-start text-xs font-semibold text-rose-600 sm:col-span-3" @click="profileContact.contacts.splice(index, 1)">{{ t('profile.identity.remove', 'Remove') }}</button>
          </div>
          <div class="mt-3 flex flex-wrap items-center justify-between gap-3">
            <p v-if="contactMessage" class="text-xs" :class="contactSaved ? 'text-emerald-600' : 'text-rose-600'" role="status">{{ contactMessage }}</p>
            <button type="button" class="ms-auto rounded-xl bg-button px-4 py-2 text-sm font-semibold text-button disabled:opacity-50" :disabled="contactSaving" @click="saveProfileContacts">
              {{ contactSaving ? t('profile.governance.loading', 'Saving...') : t('profile.identity.save_contacts', 'Save addresses and contacts') }}
            </button>
          </div>
        </section>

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
