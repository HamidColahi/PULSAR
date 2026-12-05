<!--
 File: frontend/src/components/navigation/PulsarNavigationHero.vue
 Description: Animated PULSAR-inspired navigation hero with compact workspace metrics
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { computed, onMounted, ref, watch } from 'vue'

const props = defineProps({
  title: { type: String, default: 'Navigate your universe' },
  subtitle: { type: String, default: 'One platform. Connected possibilities.' },
  stats: { type: Array, default: () => [] },
  active: { type: Boolean, default: true }
})

const rotation = ref(0)
const orbitStyle = computed(() => ({
  transform: `rotate(${rotation.value}deg)`
}))

function advanceRotation() {
  const step = 24 + Math.round(Math.random() * 22)

  try {
    const previous = Number(sessionStorage.getItem('pulsarNavigationRotation')) || 0
    rotation.value = (previous + step) % 360
    sessionStorage.setItem('pulsarNavigationRotation', String(rotation.value))
  } catch {
    rotation.value = (rotation.value + step) % 360
  }
}

onMounted(() => {
  if (props.active) advanceRotation()
})

watch(() => props.active, isActive => {
  if (isActive) advanceRotation()
})
</script>

<template>
  <section class="pulsar-navigation-hero relative isolate mb-5 overflow-hidden rounded-2xl sm:rounded-3xl" aria-label="PULSAR navigation workspace">
    <div class="hero-nebula absolute inset-0"></div>
    <div class="hero-grid absolute inset-0"></div>

    <svg class="hero-cosmos pointer-events-none absolute inset-y-0 end-0 h-full w-[78%] sm:w-[66%]" viewBox="0 0 1000 360" fill="none" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs>
        <radialGradient id="hero-core">
          <stop offset="0" stop-color="#fff" />
          <stop offset=".12" stop-color="#d9fbff" />
          <stop offset=".3" stop-color="#67e8f9" />
          <stop offset=".62" stop-color="#8b5cf6" stop-opacity=".85" />
          <stop offset="1" stop-color="#8b5cf6" stop-opacity="0" />
        </radialGradient>
        <linearGradient id="hero-arm-a" x1="180" y1="80" x2="850" y2="310" gradientUnits="userSpaceOnUse">
          <stop stop-color="#22d3ee" stop-opacity="0" />
          <stop offset=".38" stop-color="#67e8f9" stop-opacity=".75" />
          <stop offset=".72" stop-color="#a78bfa" stop-opacity=".65" />
          <stop offset="1" stop-color="#c4b5fd" stop-opacity="0" />
        </linearGradient>
        <linearGradient id="hero-arm-b" x1="160" y1="300" x2="850" y2="40" gradientUnits="userSpaceOnUse">
          <stop stop-color="#818cf8" stop-opacity="0" />
          <stop offset=".45" stop-color="#a78bfa" stop-opacity=".7" />
          <stop offset=".78" stop-color="#22d3ee" stop-opacity=".55" />
          <stop offset="1" stop-color="#22d3ee" stop-opacity="0" />
        </linearGradient>
        <filter id="hero-glow" x="-100%" y="-100%" width="300%" height="300%">
          <feGaussianBlur stdDeviation="9" result="blur" />
          <feMerge><feMergeNode in="blur" /><feMergeNode in="SourceGraphic" /></feMerge>
        </filter>
        <filter id="hero-soft-glow" x="-100%" y="-100%" width="300%" height="300%">
          <feGaussianBlur stdDeviation="22" />
        </filter>
      </defs>

      <g class="hero-rotating-system" :style="orbitStyle">
        <ellipse cx="620" cy="180" rx="340" ry="104" transform="rotate(-23 620 180)" stroke="url(#hero-arm-a)" stroke-width="2.2" opacity=".8" />
        <ellipse cx="620" cy="180" rx="290" ry="78" transform="rotate(31 620 180)" stroke="url(#hero-arm-b)" stroke-width="1.8" opacity=".75" />
        <ellipse cx="620" cy="180" rx="230" ry="55" transform="rotate(-52 620 180)" stroke="url(#hero-arm-a)" stroke-width="1.2" opacity=".65" />
        <path d="M620 180 C735 65 875 88 900 166 C928 254 780 300 676 236 C570 171 531 93 422 110 C340 123 310 201 365 249" stroke="url(#hero-arm-a)" stroke-width="18" stroke-linecap="round" opacity=".2" filter="url(#hero-soft-glow)" />
        <path d="M620 180 C735 65 875 88 900 166 C928 254 780 300 676 236 C570 171 531 93 422 110 C340 123 310 201 365 249" stroke="url(#hero-arm-a)" stroke-width="2.5" stroke-linecap="round" opacity=".85" />
        <path d="M620 180 C500 280 365 267 340 190 C312 105 459 55 563 119 C669 183 710 267 817 249 C900 235 930 159 875 111" stroke="url(#hero-arm-b)" stroke-width="15" stroke-linecap="round" opacity=".18" filter="url(#hero-soft-glow)" />
        <path d="M620 180 C500 280 365 267 340 190 C312 105 459 55 563 119 C669 183 710 267 817 249 C900 235 930 159 875 111" stroke="url(#hero-arm-b)" stroke-width="2" stroke-linecap="round" opacity=".8" />
        <g fill="#dbeafe">
          <circle cx="376" cy="111" r="2.4" /><circle cx="432" cy="270" r="1.8" />
          <circle cx="790" cy="83" r="2.1" /><circle cx="879" cy="245" r="2.6" />
          <circle cx="704" cy="292" r="1.7" /><circle cx="535" cy="64" r="1.5" />
          <circle cx="948" cy="177" r="1.8" /><circle cx="292" cy="185" r="1.6" />
          <circle cx="602" cy="42" r="1.3" /><circle cx="733" cy="320" r="1.4" />
        </g>
      </g>

      <g class="hero-pulsar" filter="url(#hero-glow)">
        <path d="M620 180 L350 93 L350 267 Z" fill="#22d3ee" opacity=".08" />
        <path d="M620 180 L350 93 M620 180 L350 267" stroke="#67e8f9" stroke-width="2" opacity=".6" />
        <path d="M620 180 L850 118 L850 242 Z" fill="#a78bfa" opacity=".08" />
        <path d="M620 180 L850 118 M620 180 L850 242" stroke="#a78bfa" stroke-width="1.5" opacity=".45" />
        <circle cx="620" cy="180" r="58" fill="url(#hero-core)" opacity=".34" />
        <circle cx="620" cy="180" r="24" fill="url(#hero-core)" />
        <circle cx="620" cy="180" r="7" fill="#fff" />
        <path d="M606 180 Q620 165 634 180 Q620 195 606 180Z" fill="#ecfeff" opacity=".9" />
      </g>

      <g fill="#fff">
        <circle cx="130" cy="65" r="1.6" class="hero-star star-a" /><circle cx="240" cy="285" r="1.2" class="hero-star star-b" />
        <circle cx="320" cy="45" r="1.3" class="hero-star star-c" /><circle cx="930" cy="55" r="1.7" class="hero-star star-b" />
        <circle cx="970" cy="300" r="1.2" class="hero-star star-a" /><circle cx="80" cy="230" r="1.4" class="hero-star star-c" />
        <circle cx="180" cy="155" r="1" class="hero-star star-b" /><circle cx="845" cy="330" r="1.2" class="hero-star star-c" />
        <circle cx="520" cy="320" r="1.1" class="hero-star star-a" /><circle cx="760" cy="28" r="1" class="hero-star star-b" />
      </g>
    </svg>

    <div class="hero-content relative z-10 flex min-h-[190px] flex-col justify-between p-5 sm:min-h-[205px] sm:p-7">
      <div class="max-w-[62%] sm:max-w-[54%]">
        <div dir="ltr" class="mb-2 flex items-center justify-start gap-2 text-left text-[9px] font-bold uppercase tracking-[0.28em] text-cyan-200/80">
          <span class="h-1.5 w-1.5 rounded-full bg-cyan-300 shadow-[0_0_10px_2px_rgba(103,232,249,.8)]"></span>
          PULSAR
        </div>
        <h1 class="text-xl font-semibold leading-tight tracking-tight text-white sm:text-3xl">{{ title }}</h1>
        <p class="mt-2 max-w-sm text-[11px] leading-relaxed text-slate-200/75 sm:text-sm">{{ subtitle }}</p>
      </div>

      <div class="flex flex-wrap gap-2 pt-4">
        <div v-for="stat in stats" :key="stat.label" class="hero-stat inline-flex items-center gap-2 rounded-full px-3 py-1.5 backdrop-blur-md">
          <span class="text-sm font-bold tabular-nums text-white">{{ stat.value }}</span>
          <span class="text-[10px] font-medium text-cyan-50/75">{{ stat.label }}</span>
        </div>
      </div>
    </div>
  </section>
</template>

<style scoped>
.pulsar-navigation-hero {
  min-height: 190px;
  background: #080d27;
  box-shadow: 0 18px 48px -30px rgba(34, 211, 238, .45);
  isolation: isolate;
}
.hero-nebula {
  background:
    radial-gradient(ellipse at 78% 48%, rgba(99, 102, 241, .32), transparent 34%),
    radial-gradient(ellipse at 58% 110%, rgba(8, 145, 178, .2), transparent 42%),
    linear-gradient(112deg, #080d27 0%, #11143b 48%, #17113b 100%);
}
.hero-grid {
  opacity: .14;
  background-image: radial-gradient(rgba(165, 180, 252, .6) .65px, transparent .65px);
  background-size: 19px 19px;
  mask-image: linear-gradient(90deg, transparent, #000 55%, #000);
}
.hero-cosmos {
  opacity: .94;
  mask-image: linear-gradient(90deg, transparent 0%, #000 25%);
}
.hero-rotating-system {
  transform-box: view-box;
  transform-origin: 620px 180px;
  transition: transform 1.65s cubic-bezier(.16, 1, .3, 1);
}
.hero-pulsar {
  transform-origin: 620px 180px;
  animation: pulsar-breathe 5.5s ease-in-out infinite;
}
.hero-star {
  animation: star-twinkle 3.8s ease-in-out infinite alternate;
}
.star-b { animation-delay: -1.2s; }
.star-c { animation-delay: -2.4s; }
.hero-stat {
  border: 1px solid rgba(165, 243, 252, .2);
  background: linear-gradient(120deg, rgba(34, 211, 238, .13), rgba(139, 92, 246, .2));
  box-shadow: inset 0 1px rgba(255,255,255,.07), 0 5px 18px rgba(2, 6, 23, .12);
}
@keyframes pulsar-breathe {
  0%, 100% { opacity: .88; }
  50% { opacity: 1; }
}
@keyframes star-twinkle {
  from { opacity: .3; transform: scale(.75); }
  to { opacity: 1; transform: scale(1.35); }
}
@media (prefers-reduced-motion: reduce) {
  .hero-rotating-system { transition: none; }
  .hero-pulsar, .hero-star { animation: none; }
}
</style>
