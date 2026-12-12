<!--
File: frontend/src/views/profile.vue
Description: Authenticated personal identity editor.
Modified: 2026-12-12 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
-->
<template>
  <div :class="{ dark: darkMode }" class="pulsar-shell min-h-screen px-4 pb-10 pt-20">
    <TopControls pageTitleKey="profile_identity_page" />
    <main class="mx-auto w-full max-w-2xl">
      <section class="pulsar-surface overflow-hidden">
        <header class="border-b border-border bg-panel-alt px-6 py-5">
          <div class="pulsar-section-label">{{ t('identity.account', 'Account') }}</div>
          <h1 class="mt-1 text-xl font-bold text-label">{{ t('identity.title', 'Personal Identity') }}</h1>
          <p class="mt-1 text-xs text-muted">{{ t('identity.subtitle', 'Maintain your own personal account identity.') }}</p>
        </header>
        <form class="space-y-4 p-6" @submit.prevent="saveIdentity">
          <div>
            <label class="mb-1.5 block text-xs font-semibold text-label" for="identity-email">
              {{ t('identity.email', 'Account email') }}
            </label>
            <input id="identity-email" :value="workspace?.email || ''" class="pulsar-field opacity-70" type="email" disabled />
            <p class="mt-1 text-[11px] text-muted">{{ t('identity.email.notice', 'Email is used for authentication and cannot be changed here.') }}</p>
          </div>
          <div>
            <label class="mb-1.5 block text-xs font-semibold text-label" for="identity-full-name">
              {{ t('identity.full_name', 'Full name') }}
            </label>
            <input id="identity-full-name" v-model="fullName" class="pulsar-field" maxlength="100" minlength="2" required autocomplete="name" />
          </div>
          <div class="flex flex-wrap items-center justify-between gap-3">
            <p v-if="message" class="text-xs" :class="saved ? 'text-emerald-600' : 'text-rose-600'" role="status">{{ message }}</p>
            <button type="submit" class="ms-auto rounded-xl bg-button px-5 py-2.5 text-sm font-semibold text-button disabled:opacity-50" :disabled="saving || !fullName.trim()">
              {{ saving ? t('identity.saving', 'Saving...') : t('identity.save', 'Save identity') }}
            </button>
          </div>
        </form>
      </section>
      <section v-if="workspace" class="pulsar-surface mt-4 p-5">
        <h2 class="text-sm font-bold text-label">{{ t('identity.profile_context', 'Profile context') }}</h2>
        <div class="mt-2 text-sm font-semibold text-label">{{ workspace.profile_title }}</div>
        <div class="mt-1 text-xs text-muted">{{ t('identity.profile_role', 'Your profile role') }}: {{ workspace.profile_role }}</div>
      </section>
    </main>
  </div>
</template>

<script setup>
import { onMounted, ref, watch } from 'vue'
import { darkMode, language } from '@/stores/uiStore'
import { useTranslation } from '@/composables/useTranslation'
import TopControls from '@/components/top_controls.vue'
import axios from '@/utils/axiosInstance'

const { translate } = useTranslation()
const workspace = ref(null)
const fullName = ref('')
const translations = ref({})
const saving = ref(false)
const saved = ref(false)
const message = ref('')

const keys = [
  'identity.account', 'identity.title', 'identity.subtitle', 'identity.email',
  'identity.email.notice', 'identity.full_name', 'identity.saving',
  'identity.save', 'identity.profile_context', 'identity.profile_role',
  'identity.success', 'identity.error'
]

function t(key, fallback) {
  const value = translations.value[key]
  return value && value !== key ? value : fallback
}

async function loadTranslations() {
  const entries = await Promise.all(keys.map(async key => [key, await translate(key, language.value)]))
  translations.value = Object.fromEntries(entries)
}

async function loadIdentity() {
  const response = await axios.get('/profile/workspace')
  workspace.value = response.data
  fullName.value = response.data?.full_name || ''
}

async function saveIdentity() {
  saving.value = true
  saved.value = false
  message.value = ''
  try {
    const response = await axios.patch('/profile/identity', { full_name: fullName.value.trim() })
    fullName.value = response.data.full_name
    workspace.value.full_name = response.data.full_name
    saved.value = true
    message.value = t('identity.success', 'Personal identity updated successfully.')
  } catch (error) {
    message.value = error?.response?.data?.detail || t('identity.error', 'Unable to update personal identity.')
  } finally {
    saving.value = false
  }
}

watch(language, loadTranslations)

onMounted(async () => {
  await loadTranslations()
  try {
    await loadIdentity()
  } catch (error) {
    message.value = error?.response?.data?.detail || 'Unable to load personal identity.'
  }
})
</script>
