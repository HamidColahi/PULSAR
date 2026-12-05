<!--
 File: frontend/src/pages/login_page.vue
 Description: Localized login page with metadata-driven language direction
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->

<script setup>
// -------------------------------------------------------------
// Imports
// -------------------------------------------------------------
import { ref, onMounted, watch, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/authStore.js'
import {
  language,
  languageMeta,
  darkMode
} from '@/stores/uiStore.js'
import captcha from '@/components/captcha.vue'
import TopControls from '@/components/top_controls.vue'
import LoginCosmosBackground from '@/components/auth/LoginCosmosBackground.vue'
import { useTranslation } from '@/composables/useTranslation.js'
import axios from '@/utils/axiosInstance'

// -------------------------------------------------------------
// State and store bindings
// -------------------------------------------------------------
const pageTitleKey = ref('login_page')
const router = useRouter()
const auth = useAuthStore()
const email = ref('')
const password = ref('')
const errorMessage = ref('')
const captchaRef = ref(null)

// -------------------------------------------------------------
// Language Direction
// -------------------------------------------------------------
const isRtl = computed(() => {
  return languageMeta.value?.is_rtl === true
})

// -------------------------------------------------------------
// Translation composable setup
// -------------------------------------------------------------
const { translate } = useTranslation()

// List of translation item_codes used in this page
const itemKeys = [
  'login.title',
  'login.email.label',
  'login.password.label',
  'login.button.submit',
  'login.error.invalid_credentials',
  'login.error.missing_fields',
  'login.error.captcha',
  'login.register.prompt'
]

// Reactive translations object to store fetched translated strings
const translations = ref({})

// -------------------------------------------------------------
// Load translations for current language and form context
// Uses fallback: if translation missing, show the item_code itself.
// -------------------------------------------------------------
async function loadTranslations() {
  const lang = language.value
  const result = {}

  for (const key of itemKeys) {
    try {
      result[key] =
        await translate(
          key,
          lang,
          'login_page'
        )
    } catch {
      result[key] = key
    }
  }

  translations.value = result
}

// -------------------------------------------------------------
// Reset form inputs and captcha widget
// -------------------------------------------------------------
function resetForm() {
  email.value = ''
  password.value = ''
  errorMessage.value = ''

  if (captchaRef.value?.reset) {
    captchaRef.value.reset()
  }
}

// -------------------------------------------------------------
// Handle login form submission with validation & error handling
// -------------------------------------------------------------
async function submitLogin() {
  errorMessage.value = ''

  // Validate captcha correctness before proceeding
  if (!captchaRef.value?.isCorrect()) {
    errorMessage.value =
      translations.value[
        'login.error.captcha'
      ] || 'Invalid captcha'

    return
  }

  // Validate required fields
  if (
    !email.value.trim() ||
    !password.value.trim()
  ) {
    errorMessage.value =
      translations.value[
        'login.error.missing_fields'
      ] ||
      'Please enter email and password.'

    return
  }

  try {
    // Call backend login API
    const res = await fetch(
      axios.defaults.baseURL +
        'auth/login',
      {
        method: 'POST',
        headers: {
          'Content-Type':
            'application/json'
        },
        body: JSON.stringify({
          email: email.value,
          password: password.value
        })
      }
    )

    // Handle failed login attempt
    if (!res.ok) {
      throw new Error(
        translations.value[
          'login.error.invalid_credentials'
        ] ||
        'Invalid credentials'
      )
    }

    // Success: store token, fetch user profile, and redirect to dashboard
    const data = await res.json()

    auth.login(data.access_token)

    await auth.fetchUser()

    router.push('/dashboard')

  } catch (error) {
    errorMessage.value =
      error.message
  }
}

// -------------------------------------------------------------
// Navigate to registration page with captcha check
// -------------------------------------------------------------
function goToRegister() {
  errorMessage.value = ''

  if (!captchaRef.value?.isCorrect()) {
    errorMessage.value =
      translations.value[
        'login.error.captcha'
      ] || 'Invalid captcha'

    return
  }

  router.push('/profile/create')
}

// -------------------------------------------------------------
// Initialize translation loading & reset form on mount
// Also reload translations when global language changes.
// -------------------------------------------------------------
onMounted(() => {
  loadTranslations()
  resetForm()
})

watch(language, () => {
  loadTranslations()
})
</script>

<template>
  <div
    :class="{ dark: darkMode }"
    class="pulsar-shell pulsar-login-page relative isolate flex min-h-screen items-center overflow-hidden bg-slate-950 px-4 py-20"
  >
    <LoginCosmosBackground />

    <TopControls :pageTitleKey="pageTitleKey" />

    <main dir="ltr" class="relative z-10 mx-auto grid w-full max-w-7xl grid-cols-1 items-center gap-8 lg:grid-cols-[minmax(360px,440px)_minmax(0,1fr)] lg:gap-12">
      <section
        v-if="Object.keys(translations).length > 0"
        :dir="isRtl ? 'rtl' : 'ltr'"
        class="login-glass-panel order-2 mx-auto w-full max-w-[440px] overflow-hidden rounded-3xl lg:order-1"
        :aria-label="translations['login.title']"
      >
        <div class="border-b border-white/10 bg-white/[0.035] px-7 py-7 text-center sm:px-9">
          <img
            src="@/assets/logo/Pulsar.png"
            alt="PULSAR"
            class="mx-auto mb-5 h-11 w-auto object-contain drop-shadow-[0_0_18px_rgba(103,232,249,.25)]"
          />

          <h1 class="text-2xl font-bold tracking-tight text-white sm:text-[1.7rem]">
            {{ translations['login.title'] }}
          </h1>

          <p class="mt-2 text-[11px] font-medium tracking-[0.18em] text-cyan-100/60">
            PULSAR ENTERPRISE PLATFORM
          </p>
        </div>

        <form @submit.prevent="submitLogin" class="space-y-5 px-7 py-7 sm:px-9 sm:py-8">
          <div>
            <label for="email" :class="isRtl ? 'text-right' : 'text-left'" class="mb-2 block text-xs font-semibold text-slate-200">
              {{ translations['login.email.label'] }}
            </label>
            <input
              id="email"
              v-model="email"
              type="email"
              :placeholder="translations['login.email.label']"
              :dir="isRtl ? 'rtl' : 'ltr'"
              class="pulsar-field"
              autocomplete="username"
              required
            />
          </div>

          <div>
            <label for="password" :class="isRtl ? 'text-right' : 'text-left'" class="mb-2 block text-xs font-semibold text-slate-200">
              {{ translations['login.password.label'] }}
            </label>
            <input
              id="password"
              v-model="password"
              type="password"
              placeholder="••••••••"
              :dir="isRtl ? 'rtl' : 'ltr'"
              class="pulsar-field"
              autocomplete="current-password"
              required
            />
          </div>

          <captcha ref="captchaRef" />

          <button
            type="submit"
            class="login-submit-button w-full rounded-xl px-5 py-3 text-sm font-bold text-white transition duration-300 hover:-translate-y-0.5 hover:brightness-110 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-cyan-200"
          >
            {{ translations['login.button.submit'] }}
          </button>

          <p
            v-if="errorMessage"
            class="rounded-xl border border-red-300/20 bg-red-400/10 px-4 py-3 text-center text-xs font-medium text-red-200"
            role="alert"
          >
            {{ errorMessage }}
          </p>

          <div class="border-t border-white/10 pt-5 text-center">
            <button
              @click="goToRegister"
              type="button"
              class="text-xs font-semibold text-cyan-200 transition hover:text-white"
            >
              {{ translations['login.register.prompt'] }}
            </button>
          </div>
        </form>
      </section>

      <div v-else class="order-2 mx-auto text-sm text-slate-300/70 lg:order-1">
        Loading translations...
      </div>

      <section class="login-cosmic-presence relative order-1 hidden min-h-[570px] items-center justify-center lg:order-2 lg:flex" aria-hidden="true">
        <div class="cosmic-presence-ring cosmic-presence-ring-a"></div>
        <div class="cosmic-presence-ring cosmic-presence-ring-b"></div>
        <div class="cosmic-presence-glow"></div>
        <div class="cosmic-presence-label absolute bottom-10 right-10 flex items-center gap-3">
          <span class="h-1.5 w-1.5 rounded-full bg-cyan-300 shadow-[0_0_14px_3px_rgba(103,232,249,.8)]"></span>
          <span class="text-[10px] font-semibold tracking-[0.34em] text-cyan-100/45">PULSAR</span>
        </div>
      </section>
    </main>
  </div>
</template>

<style scoped>
.pulsar-login-page {
  background: #050817;
}
.login-glass-panel {
  border: 1px solid rgba(186, 230, 253, .17);
  background: linear-gradient(145deg, rgba(15, 23, 55, .84), rgba(8, 13, 35, .76));
  box-shadow:
    0 28px 90px -38px rgba(0, 0, 0, .9),
    0 0 50px -32px rgba(34, 211, 238, .48),
    inset 0 1px rgba(255, 255, 255, .09);
  backdrop-filter: blur(28px);
  -webkit-backdrop-filter: blur(28px);
}
.login-submit-button {
  background: linear-gradient(105deg, #0891b2 0%, #4f46e5 54%, #7c3aed 100%);
  box-shadow: 0 10px 28px -12px rgba(34, 211, 238, .72), inset 0 1px rgba(255,255,255,.25);
}
.login-cosmic-presence {
  isolation: isolate;
}
.cosmic-presence-glow {
  position: absolute;
  width: min(76%, 620px);
  aspect-ratio: 1;
  border-radius: 50%;
  background: radial-gradient(circle, rgba(34, 211, 238, .11), rgba(99, 102, 241, .07) 36%, transparent 70%);
  filter: blur(12px);
}
.cosmic-presence-ring {
  position: absolute;
  width: min(72%, 570px);
  aspect-ratio: 1;
  border: 1px solid rgba(165, 243, 252, .12);
  border-radius: 50%;
  box-shadow: 0 0 45px rgba(99, 102, 241, .07), inset 0 0 45px rgba(34, 211, 238, .035);
}
.cosmic-presence-ring-a { transform: rotateX(68deg) rotate(-18deg); }
.cosmic-presence-ring-b {
  width: min(84%, 660px);
  border-color: rgba(196, 181, 253, .1);
  transform: rotateX(68deg) rotate(54deg);
}
.cosmic-presence-label {
  text-shadow: 0 0 18px rgba(103, 232, 249, .35);
}
@media (max-width: 1023px) {
  .login-glass-panel {
    max-width: 440px;
  }
}
</style>
