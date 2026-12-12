<!--
File: frontend/src/views/profile.vue
Description: Authenticated personal identity and contact editor.
Modified: 2026-12-12 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen px-4 pb-10 pt-20">
    <TopControls pageTitleKey="profile_identity_page" />
    <main class="mx-auto w-full max-w-4xl space-y-4">
      <div class="flex justify-start">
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
      <section class="pulsar-surface overflow-hidden">
        <header class="border-b border-border bg-panel-alt px-6 py-5">
          <div class="pulsar-section-label">{{ t('identity.account', 'Account') }}</div>
          <h1 class="mt-1 text-xl font-bold text-label">{{ t('identity.title', 'Personal Identity') }}</h1>
          <p class="mt-1 text-xs text-muted">{{ t('identity.subtitle', 'Maintain your own personal account identity.') }}</p>
        </header>
        <form class="grid grid-cols-1 gap-4 p-6 md:grid-cols-2" @submit.prevent="saveIdentity">
          <label class="text-xs font-semibold text-label md:col-span-2">
            {{ t('identity.email', 'Account email') }}
            <input :value="workspace?.email || ''" class="pulsar-field mt-1 opacity-70" type="email" disabled />
            <span class="mt-1 block font-normal text-muted">{{ t('identity.email.notice', 'Email is used for authentication and cannot be changed here.') }}</span>
          </label>
          <label class="text-xs font-semibold text-label md:col-span-2">
            {{ t('identity.full_name', 'Full name') }}
            <input v-model="fullName" class="pulsar-field mt-1" maxlength="100" minlength="2" required autocomplete="name" />
          </label>
          <label class="text-xs font-semibold text-label">
            {{ t('identity.first_name', 'First name') }}
            <input v-model="identity.first_name" class="pulsar-field mt-1" maxlength="150" autocomplete="given-name" />
          </label>
          <label class="text-xs font-semibold text-label">
            {{ t('identity.last_name', 'Last name') }}
            <input v-model="identity.last_name" class="pulsar-field mt-1" maxlength="150" autocomplete="family-name" />
          </label>
          <label class="text-xs font-semibold text-label">
            {{ t('identity.birth_date', 'Date of birth') }}
            <input v-model="identity.birth_date" class="pulsar-field mt-1" type="date" />
          </label>
          <label class="text-xs font-semibold text-label">
            {{ t('identity.national_id', 'National ID') }}
            <input v-model="identity.national_id" class="pulsar-field mt-1" maxlength="40" autocomplete="off" />
          </label>
          <label class="text-xs font-semibold text-label md:col-span-2">
            {{ t('identity.description', 'Additional information') }}
            <textarea v-model="identity.description" class="pulsar-field mt-1 min-h-24" maxlength="4000" />
          </label>
          <div class="flex flex-wrap items-center justify-between gap-3 md:col-span-2">
            <p v-if="identityMessage" class="text-xs" :class="identitySaved ? 'text-emerald-600' : 'text-rose-600'" role="status">{{ identityMessage }}</p>
            <button type="submit" class="ms-auto rounded-xl bg-button px-5 py-2.5 text-sm font-semibold text-button disabled:opacity-50" :disabled="savingIdentity || !fullName.trim()">
              {{ savingIdentity ? t('identity.saving', 'Saving...') : t('identity.save', 'Save identity') }}
            </button>
          </div>
        </form>
      </section>

      <section class="pulsar-surface p-6">
        <div class="mb-4">
          <h2 class="text-base font-bold text-label">{{ t('identity.contacts_title', 'Addresses and contact methods') }}</h2>
          <p class="mt-1 text-xs text-muted">{{ t('identity.contacts_subtitle', 'Manage multiple addresses and communication channels.') }}</p>
        </div>
        <div class="space-y-4">
          <div class="rounded-xl border border-border p-4">
            <div class="mb-3 flex items-center justify-between gap-2">
              <h3 class="text-sm font-semibold text-label">{{ t('identity.addresses', 'Addresses') }}</h3>
              <button type="button" class="rounded-lg bg-primary/10 px-3 py-1.5 text-xs font-semibold text-primary" @click="addAddress">{{ t('identity.add_address', 'Add address') }}</button>
            </div>
            <div v-for="(address, index) in contactData.addresses" :key="address._key" class="mb-3 grid grid-cols-1 gap-2 border-b border-border pb-3 last:mb-0 last:border-0 last:pb-0 sm:grid-cols-2">
              <input v-model="address.label" class="pulsar-field" :placeholder="t('identity.address_label', 'Address label')" />
              <input v-model="address.country" class="pulsar-field" :placeholder="t('identity.country', 'Country')" />
              <input v-model="address.region" class="pulsar-field" :placeholder="t('identity.region', 'State / Province')" />
              <input v-model="address.city" class="pulsar-field" :placeholder="t('identity.city', 'City')" />
              <input v-model="address.postal_code" class="pulsar-field" :placeholder="t('identity.postal_code', 'Postal code')" />
              <div class="flex items-center gap-2">
                <label class="flex flex-1 items-center gap-2 text-xs text-label"><input v-model="address.is_primary" type="checkbox" />{{ t('identity.primary', 'Primary') }}</label>
                <button type="button" class="text-xs font-semibold text-rose-600" @click="removeAddress(index)">{{ t('identity.remove', 'Remove') }}</button>
              </div>
              <textarea v-model="address.address" class="pulsar-field min-h-20 sm:col-span-2" :placeholder="t('identity.address_text', 'Street address')" />
            </div>
            <p v-if="!contactData.addresses.length" class="text-xs text-muted">{{ t('identity.no_addresses', 'No addresses added.') }}</p>
          </div>
          <div class="rounded-xl border border-border p-4">
            <div class="mb-3 flex items-center justify-between gap-2">
              <h3 class="text-sm font-semibold text-label">{{ t('identity.communication', 'Communication channels') }}</h3>
              <button type="button" class="rounded-lg bg-primary/10 px-3 py-1.5 text-xs font-semibold text-primary" @click="addContact">{{ t('identity.add_contact', 'Add contact') }}</button>
            </div>
            <div v-for="(item, index) in contactData.contacts" :key="item._key" class="mb-3 grid grid-cols-1 gap-2 border-b border-border pb-3 last:mb-0 last:border-0 last:pb-0 sm:grid-cols-3">
              <select v-model="item.type" class="pulsar-field">
                <option value="PHONE">{{ t('identity.phone', 'Phone') }}</option>
                <option value="MOBILE">{{ t('identity.mobile', 'Mobile') }}</option>
                <option value="EMAIL">{{ t('identity.email_contact', 'Email') }}</option>
                <option value="WEBSITE">{{ t('identity.website', 'Website') }}</option>
                <option value="OTHER">{{ t('identity.other', 'Other') }}</option>
              </select>
              <input v-model="item.value" class="pulsar-field" :placeholder="t('identity.contact_value', 'Contact value')" />
              <div class="flex items-center gap-2">
                <label class="flex flex-1 items-center gap-2 text-xs text-label"><input v-model="item.is_primary" type="checkbox" />{{ t('identity.primary', 'Primary') }}</label>
                <button type="button" class="text-xs font-semibold text-rose-600" @click="removeContact(index)">{{ t('identity.remove', 'Remove') }}</button>
              </div>
              <input v-model="item.label" class="pulsar-field sm:col-span-3" :placeholder="t('identity.contact_label', 'Label (optional)')" />
            </div>
            <p v-if="!contactData.contacts.length" class="text-xs text-muted">{{ t('identity.no_contacts', 'No contact methods added.') }}</p>
          </div>
        </div>
        <div class="mt-4 flex flex-wrap items-center justify-between gap-3">
          <p v-if="contactMessage" class="text-xs" :class="contactSaved ? 'text-emerald-600' : 'text-rose-600'" role="status">{{ contactMessage }}</p>
          <button type="button" class="ms-auto rounded-xl bg-button px-5 py-2.5 text-sm font-semibold text-button disabled:opacity-50" :disabled="savingContacts" @click="saveContacts">
            {{ savingContacts ? t('identity.saving', 'Saving...') : t('identity.save_contacts', 'Save addresses and contacts') }}
          </button>
        </div>
      </section>

      <section v-if="workspace" class="pulsar-surface p-5">
        <h2 class="text-sm font-bold text-label">{{ t('identity.profile_context', 'Profile context') }}</h2>
        <div class="mt-2 text-sm font-semibold text-label">{{ workspace.profile_title }}</div>
        <div class="mt-1 text-xs text-muted">{{ t('identity.profile_role', 'Your profile role') }}: {{ workspace.profile_role }}</div>
      </section>
    </main>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref, watch } from 'vue'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'

const { translate } = useTranslation()
const workspace = ref(null)
const fullName = ref('')
const identity = reactive({ first_name: '', last_name: '', birth_date: '', national_id: '', description: '', media_data: {} })
const contactData = reactive({ addresses: [], contacts: [] })
const translations = ref({})
const savingIdentity = ref(false)
const savingContacts = ref(false)
const identitySaved = ref(false)
const contactSaved = ref(false)
const identityMessage = ref('')
const contactMessage = ref('')

const keys = [
  'identity.account', 'identity.title', 'identity.subtitle', 'identity.email', 'identity.email.notice',
  'identity.full_name', 'identity.first_name', 'identity.last_name', 'identity.birth_date',
  'identity.national_id', 'identity.description', 'identity.saving', 'identity.save',
  'identity.profile_context', 'identity.profile_role', 'identity.success', 'identity.error',
  'identity.contacts_title', 'identity.contacts_subtitle', 'identity.addresses', 'identity.add_address',
  'identity.address_label', 'identity.country', 'identity.region', 'identity.city', 'identity.postal_code',
  'identity.primary', 'identity.remove', 'identity.address_text', 'identity.no_addresses',
  'identity.communication', 'identity.add_contact', 'identity.phone', 'identity.mobile',
  'identity.email_contact', 'identity.website', 'identity.other', 'identity.contact_value',
  'identity.contact_label', 'identity.no_contacts', 'identity.save_contacts',
  'identity.contacts_success', 'identity.contacts_error', 'common.back_to_dashboard'
]
function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : fallback
}
async function loadTranslations() {
  const entries = await Promise.all(keys.map(async key => [key, await translate(key, language.value)]))
  translations.value = Object.fromEntries(entries)
}
function makeKey() { return `row-${Math.random().toString(36).slice(2)}` }
function normalizeRows(rows) { return (Array.isArray(rows) ? rows : []).map(row => ({ ...row, _key: makeKey() })) }
function addAddress() { contactData.addresses.push({ _key: makeKey(), label: '', country: '', region: '', city: '', postal_code: '', address: '', is_primary: false }) }
function removeAddress(index) { contactData.addresses.splice(index, 1) }
function addContact() { contactData.contacts.push({ _key: makeKey(), type: 'MOBILE', value: '', label: '', is_primary: false }) }
function removeContact(index) { contactData.contacts.splice(index, 1) }

async function loadIdentity() {
  const [workspaceResponse, identityResponse, contactResponse] = await Promise.all([
    axios.get('/profile/workspace'),
    axios.get('/profile/identity/me'),
    axios.get('/profile/identity/me/contact')
  ])
  workspace.value = workspaceResponse.data
  fullName.value = workspaceResponse.data?.full_name || ''
  Object.assign(identity, identityResponse.data || {})
  identity.birth_date = identity.birth_date || ''
  const data = contactResponse.data?.c_contact_data || { addresses: [], contacts: [] }
  contactData.addresses = normalizeRows(data.addresses)
  contactData.contacts = normalizeRows(data.contacts)
}

async function saveIdentity() {
  savingIdentity.value = true
  identitySaved.value = false
  identityMessage.value = ''
  try {
    await axios.patch('/profile/identity', { full_name: fullName.value.trim() })
    await axios.put('/profile/identity/me', {
      ...identity,
      birth_date: identity.birth_date || null,
      organization_name: null,
      legal_national_id: null,
      economic_code: null,
      registration_number: null,
      registration_date: null
    })
    identitySaved.value = true
    identityMessage.value = t('identity.success', 'Personal identity updated successfully.')
    if (workspace.value) workspace.value.full_name = fullName.value.trim()
  } catch (error) {
    identityMessage.value = error?.response?.data?.detail || t('identity.error', 'Unable to update personal identity.')
  } finally {
    savingIdentity.value = false
  }
}

async function saveContacts() {
  savingContacts.value = true
  contactSaved.value = false
  contactMessage.value = ''
  try {
    const clean = rows => rows.map(({ _key, ...row }) => row)
    await axios.put('/profile/identity/me/contact', {
      addresses: clean(contactData.addresses),
      contacts: clean(contactData.contacts)
    })
    contactSaved.value = true
    contactMessage.value = t('identity.contacts_success', 'Addresses and contacts saved successfully.')
  } catch (error) {
    contactMessage.value = error?.response?.data?.detail || t('identity.contacts_error', 'Unable to save addresses and contacts.')
  } finally {
    savingContacts.value = false
  }
}

watch(language, loadTranslations)
onMounted(async () => {
  await loadTranslations()
  try { await loadIdentity() } catch (error) {
    identityMessage.value = error?.response?.data?.detail || t('identity.error', 'Unable to load personal identity.')
  }
})
</script>
