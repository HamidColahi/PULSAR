<!--
 File: frontend/src/components/auth/LoginCosmosBackground.vue
 Description: Animated deep-space login backdrop with a prominent rotating pulsar
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
import { onMounted, ref } from 'vue'

const rotation = ref(0)

onMounted(() => {
  const step = 18 + Math.round(Math.random() * 20)

  try {
    const previous = Number(sessionStorage.getItem('pulsarLoginRotation')) || 0
    rotation.value = (previous + step) % 360
    sessionStorage.setItem('pulsarLoginRotation', String(rotation.value))
  } catch {
    rotation.value = step
  }
})
</script>

<template>
  <div class="login-cosmos pointer-events-none absolute inset-0 overflow-hidden" aria-hidden="true">
    <div class="cosmos-base absolute inset-0"></div>
    <div class="cosmos-nebula cosmos-nebula-a"></div>
    <div class="cosmos-nebula cosmos-nebula-b"></div>
    <div class="cosmos-nebula cosmos-nebula-c"></div>

    <svg class="cosmos-starfield absolute inset-0 h-full w-full" viewBox="0 0 1600 1000" preserveAspectRatio="xMidYMid slice" fill="none">
      <defs>
        <radialGradient id="login-pulsar-core">
          <stop offset="0" stop-color="#fff" />
          <stop offset=".12" stop-color="#f0fdff" />
          <stop offset=".28" stop-color="#a5f3fc" />
          <stop offset=".52" stop-color="#67e8f9" stop-opacity=".9" />
          <stop offset=".76" stop-color="#8b5cf6" stop-opacity=".42" />
          <stop offset="1" stop-color="#8b5cf6" stop-opacity="0" />
        </radialGradient>
        <linearGradient id="login-beam" x1="0" y1="0" x2="1" y2="0">
          <stop stop-color="#67e8f9" stop-opacity="0" />
          <stop offset=".5" stop-color="#cffafe" />
          <stop offset="1" stop-color="#a78bfa" stop-opacity="0" />
        </linearGradient>
        <linearGradient id="login-spiral-a" x1="380" y1="180" x2="1120" y2="740" gradientUnits="userSpaceOnUse">
          <stop stop-color="#22d3ee" stop-opacity="0" />
          <stop offset=".35" stop-color="#67e8f9" stop-opacity=".8" />
          <stop offset=".7" stop-color="#a78bfa" stop-opacity=".8" />
          <stop offset="1" stop-color="#c4b5fd" stop-opacity="0" />
        </linearGradient>
        <linearGradient id="login-spiral-b" x1="360" y1="760" x2="1150" y2="150" gradientUnits="userSpaceOnUse">
          <stop stop-color="#818cf8" stop-opacity="0" />
          <stop offset=".42" stop-color="#a78bfa" stop-opacity=".75" />
          <stop offset=".78" stop-color="#22d3ee" stop-opacity=".7" />
          <stop offset="1" stop-color="#22d3ee" stop-opacity="0" />
        </linearGradient>
        <filter id="login-glow" x="-100%" y="-100%" width="300%" height="300%">
          <feGaussianBlur stdDeviation="16" result="blur" />
          <feMerge><feMergeNode in="blur" /><feMergeNode in="SourceGraphic" /></feMerge>
        </filter>
        <filter id="login-soft-glow" x="-100%" y="-100%" width="300%" height="300%">
          <feGaussianBlur stdDeviation="42" />
        </filter>
      </defs>

      <g class="login-distant-stars" fill="#e0f2fe">
        <circle cx="92" cy="104" r="1.5"/><circle cx="208" cy="312" r="1.1"/><circle cx="335" cy="82" r="1.4"/>
        <circle cx="455" cy="245" r="1"/><circle cx="565" cy="120" r="1.2"/><circle cx="708" cy="75" r="1.1"/>
        <circle cx="830" cy="190" r="1.5"/><circle cx="970" cy="95" r="1"/><circle cx="1125" cy="155" r="1.4"/>
        <circle cx="1290" cy="92" r="1.2"/><circle cx="1480" cy="180" r="1.5"/><circle cx="1540" cy="390" r="1"/>
        <circle cx="80" cy="560" r="1.2"/><circle cx="230" cy="780" r="1.5"/><circle cx="390" cy="650" r="1"/>
        <circle cx="520" cy="890" r="1.3"/><circle cx="720" cy="760" r="1"/><circle cx="890" cy="920" r="1.4"/>
        <circle cx="1060" cy="810" r="1.2"/><circle cx="1230" cy="930" r="1.1"/><circle cx="1430" cy="760" r="1.5"/>
        <circle cx="1510" cy="610" r="1.2"/><circle cx="1350" cy="480" r="1"/><circle cx="1160" cy="570" r="1.3"/>
        <circle cx="980" cy="420" r="1"/><circle cx="790" cy="520" r="1.4"/><circle cx="610" cy="430" r="1.1"/>
        <circle cx="300" cy="460" r="1.2"/><circle cx="145" cy="900" r="1"/><circle cx="1380" cy="300" r="1.3"/>
      </g>

      <g class="login-twinkle-stars" fill="#fff">
        <circle cx="180" cy="190" r="2.2" class="twinkle twinkle-a"/>
        <circle cx="390" cy="380" r="1.8" class="twinkle twinkle-b"/>
        <circle cx="670" cy="240" r="2.1" class="twinkle twinkle-c"/>
        <circle cx="920" cy="310" r="1.8" class="twinkle twinkle-a"/>
        <circle cx="1270" cy="250" r="2.4" class="twinkle twinkle-b"/>
        <circle cx="1450" cy="520" r="2" class="twinkle twinkle-c"/>
        <circle cx="1080" cy="700" r="2.1" class="twinkle twinkle-a"/>
        <circle cx="760" cy="850" r="1.9" class="twinkle twinkle-b"/>
        <circle cx="470" cy="740" r="2.2" class="twinkle twinkle-c"/>
        <circle cx="110" cy="690" r="1.8" class="twinkle twinkle-a"/>
      </g>

      <!-- The orbital galaxy and its luminous spiral arms rotate as one system. -->
      <g class="login-galaxy-system" :style="{ transform: `rotate(${rotation}deg)` }">
        <ellipse cx="1120" cy="500" rx="440" ry="148" transform="rotate(-24 1120 500)" stroke="url(#login-spiral-a)" stroke-width="2.2" opacity=".8"/>
        <ellipse cx="1120" cy="500" rx="365" ry="112" transform="rotate(32 1120 500)" stroke="url(#login-spiral-b)" stroke-width="1.8" opacity=".78"/>
        <ellipse cx="1120" cy="500" rx="290" ry="82" transform="rotate(-55 1120 500)" stroke="url(#login-spiral-a)" stroke-width="1.4" opacity=".7"/>
        <path d="M1120 500 C1270 315 1460 340 1490 465 C1522 600 1340 690 1200 590 C1055 486 1010 365 865 390 C760 408 725 515 790 585" stroke="url(#login-spiral-a)" stroke-width="36" stroke-linecap="round" opacity=".13" filter="url(#login-soft-glow)"/>
        <path d="M1120 500 C1270 315 1460 340 1490 465 C1522 600 1340 690 1200 590 C1055 486 1010 365 865 390 C760 408 725 515 790 585" stroke="url(#login-spiral-a)" stroke-width="3" stroke-linecap="round" opacity=".85"/>
        <path d="M1120 500 C955 650 770 625 735 510 C695 380 900 315 1040 410 C1185 510 1235 630 1380 605 C1490 585 1520 470 1440 390" stroke="url(#login-spiral-b)" stroke-width="30" stroke-linecap="round" opacity=".12" filter="url(#login-soft-glow)"/>
        <path d="M1120 500 C955 650 770 625 735 510 C695 380 900 315 1040 410 C1185 510 1235 630 1380 605 C1490 585 1520 470 1440 390" stroke="url(#login-spiral-b)" stroke-width="2.6" stroke-linecap="round" opacity=".82"/>
        <g fill="#e0f2fe">
          <circle cx="830" cy="360" r="3"/><circle cx="900" cy="690" r="2.2"/><circle cx="1350" cy="300" r="2.5"/>
          <circle cx="1480" cy="640" r="3"/><circle cx="1190" cy="730" r="2"/><circle cx="1030" cy="290" r="2"/>
          <circle cx="1550" cy="500" r="2.2"/><circle cx="690" cy="500" r="2"/>
        </g>
      </g>

      <!-- A prominent pulsar, intentionally offset beside the login card. -->
      <g class="login-pulsar" transform="translate(1110 500)">
        <circle r="250" fill="#6366f1" opacity=".08" filter="url(#login-soft-glow)"/>
        <circle r="155" fill="#22d3ee" opacity=".09" filter="url(#login-soft-glow)"/>
        <g class="pulsar-beams" filter="url(#login-glow)">
          <path d="M0 0 L-460 -125 L-460 125 Z" fill="#67e8f9" opacity=".055"/>
          <path d="M0 0 L-460 -125 M0 0 L-460 125" stroke="#a5f3fc" stroke-width="2" opacity=".48"/>
          <path d="M0 0 L460 -105 L460 105 Z" fill="#a78bfa" opacity=".055"/>
          <path d="M0 0 L460 -105 M0 0 L460 105" stroke="#c4b5fd" stroke-width="2" opacity=".45"/>
          <path d="M-330 0 H330" stroke="url(#login-beam)" stroke-width="2.2" opacity=".75"/>
          <path d="M0 -245 V245" stroke="url(#login-beam)" stroke-width="1.5" opacity=".35"/>
        </g>
        <circle r="100" fill="url(#login-pulsar-core)" opacity=".18"/>
        <circle r="62" fill="url(#login-pulsar-core)" opacity=".42"/>
        <circle r="35" fill="url(#login-pulsar-core)"/>
        <circle r="12" fill="#fff" filter="url(#login-glow)"/>
        <circle r="5" fill="#fff"/>
        <ellipse rx="76" ry="19" transform="rotate(-24)" stroke="#cffafe" stroke-width="1.5" opacity=".75"/>
        <ellipse rx="92" ry="27" transform="rotate(28)" stroke="#c4b5fd" stroke-width="1.2" opacity=".55"/>
      </g>
    </svg>

    <div class="cosmos-vignette absolute inset-0"></div>
  </div>
</template>

<style scoped>
.login-cosmos {
  z-index: 0;
  background: #050817;
}
.cosmos-base {
  background:
    radial-gradient(ellipse at 74% 47%, rgba(49, 46, 129, .34), transparent 34%),
    radial-gradient(ellipse at 22% 78%, rgba(8, 145, 178, .18), transparent 35%),
    linear-gradient(118deg, #050817 0%, #0b1030 46%, #111033 100%);
}
.cosmos-nebula {
  position: absolute;
  width: 58vw;
  height: 36vw;
  min-width: 420px;
  min-height: 300px;
  border-radius: 50%;
  filter: blur(72px);
  opacity: .24;
  mix-blend-mode: screen;
}
.cosmos-nebula-a {
  top: 8%;
  right: 2%;
  transform: rotate(-25deg);
  background: linear-gradient(115deg, #0891b2, #6366f1 48%, #a855f7);
}
.cosmos-nebula-b {
  bottom: -16%;
  left: 18%;
  transform: rotate(28deg);
  background: linear-gradient(100deg, #312e81, #0e7490, #7c3aed);
  opacity: .19;
}
.cosmos-nebula-c {
  top: 36%;
  left: 38%;
  width: 34vw;
  height: 22vw;
  background: linear-gradient(90deg, #164e63, #7c3aed);
  opacity: .13;
}
.cosmos-starfield {
  opacity: .92;
}
.login-galaxy-system {
  transform-box: view-box;
  transform-origin: 1120px 500px;
  transition: transform 1.9s cubic-bezier(.16, 1, .3, 1);
}
.login-pulsar {
  animation: pulsar-radiance 5.2s ease-in-out infinite;
  transform-box: fill-box;
  transform-origin: center;
}
.pulsar-beams {
  animation: beam-breathe 6.5s ease-in-out infinite;
}
.twinkle {
  animation: star-twinkle 4.2s ease-in-out infinite alternate;
}
.twinkle-b { animation-delay: -1.4s; }
.twinkle-c { animation-delay: -2.7s; }
.cosmos-vignette {
  background:
    linear-gradient(90deg, rgba(5, 8, 23, .62), transparent 52%, rgba(5, 8, 23, .06)),
    radial-gradient(ellipse at center, transparent 38%, rgba(2, 6, 23, .5) 100%);
}
@keyframes pulsar-radiance {
  0%, 100% { opacity: .86; }
  50% { opacity: 1; }
}
@keyframes beam-breathe {
  0%, 100% { opacity: .72; }
  50% { opacity: 1; }
}
@keyframes star-twinkle {
  from { opacity: .25; transform: scale(.7); }
  to { opacity: 1; transform: scale(1.45); }
}
@media (max-width: 1023px) {
  .login-pulsar { opacity: .62; }
  .cosmos-vignette {
    background: linear-gradient(180deg, rgba(5, 8, 23, .18), rgba(5, 8, 23, .58));
  }
}
@media (prefers-reduced-motion: reduce) {
  .login-galaxy-system { transition: none; }
  .login-pulsar, .pulsar-beams, .twinkle { animation: none; }
}
</style>
