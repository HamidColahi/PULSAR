<!--
 File: frontend/src/components/common/ExternalWebComponent.vue
 Description: Secure metadata-driven host for registered external Web Components
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
 Last Modified: 2026-12-10 (Asia/Baku)
-->
<template>
  <div
    ref="host"
    class="external-web-component min-w-0 w-full"
    :style="containerStyle"
    :data-component-key="component.component_key"
  />
</template>

<script setup>
import { computed, onMounted, onBeforeUnmount, ref, watch } from 'vue'

const moduleLoads = new Map()

function isAllowedModuleUrl(value) {
  if (typeof value !== 'string' || !value.trim()) return false

  if (/^https:\/\//i.test(value)) {
    try {
      return new URL(value).protocol === 'https:'
    } catch {
      return false
    }
  }

  if (!value.startsWith('/') || value.startsWith('//')) return false

  try {
    const resolved = new URL(value, window.location.origin)
    const hasTraversalSegment = value.split('/').some(segment => segment === '.' || segment === '..')
    return (
      resolved.origin === window.location.origin &&
      resolved.pathname === value &&
      !hasTraversalSegment
    )
  } catch {
    return false
  }
}

function loadModule(definition) {
  const key = definition.module_url
  if (moduleLoads.has(key)) return moduleLoads.get(key)

  const promise = new Promise((resolve, reject) => {
    const script = document.createElement('script')
    script.type = 'module'
    script.src = definition.module_url
    script.integrity = definition.integrity
    script.crossOrigin = 'anonymous'
    script.onload = () => resolve()
    script.onerror = () => reject(new Error('External component module failed integrity or network loading.'))
    document.head.appendChild(script)
  })
  moduleLoads.set(key, promise)
  return promise
}

const props = defineProps({
  component: { type: Object, required: true },
  runtimeContext: { type: Object, default: () => ({}) }
})

const emit = defineEmits(['component-event', 'component-error'])
const host = ref(null)
let element = null
let active = false

const containerStyle = computed(() => ({
  minHeight: props.component.min_height || undefined,
  height: props.component.height || undefined
}))

function applyProperties() {
  if (!element) return
  const values = props.component.properties || {}
  for (const [key, value] of Object.entries(values)) {
    if (/^[A-Za-z][A-Za-z0-9_]*$/.test(key)) {
      element[key] = value
    }
  }
  element.runtimeContext = { ...props.runtimeContext }
  element.pageContext = {
    pageKey: props.component.page_key || null,
    placement: props.component.placement || 'PAGE'
  }
}

function handleCustomEvent(event) {
  emit('component-event', {
    componentKey: props.component.component_key,
    eventName: event.type,
    detail: event.detail ?? null
  })
}

async function mountComponent() {
  const definition = props.component
  if (!host.value || !definition?.tag_name || !definition?.module_url) return

  try {
    if (!isAllowedModuleUrl(definition.module_url)) {
      throw new Error('External component module must use HTTPS or a safe same-origin root-relative path.')
    }
    if (!definition.integrity || !/^sha(256|384|512)-/.test(definition.integrity)) {
      throw new Error('External component requires a valid Subresource Integrity hash.')
    }
    if (!customElements.get(definition.tag_name)) {
      await loadModule(definition)
    }
    if (!customElements.get(definition.tag_name)) {
      throw new Error(`Module did not register custom element: ${definition.tag_name}`)
    }
    if (!active || !host.value) return

    element = document.createElement(definition.tag_name)
    const attributes = definition.attributes || {}
    for (const [name, value] of Object.entries(attributes)) {
      if (/^(on|srcdoc$)/i.test(name)) continue
      if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') {
        element.setAttribute(name, String(value))
      }
    }

    for (const eventName of definition.events || []) {
      if (/^[a-z][a-z0-9-]*$/.test(eventName)) {
        element.addEventListener(eventName, handleCustomEvent)
      }
    }
    host.value.replaceChildren(element)
    applyProperties()
  } catch (error) {
    console.error('ExternalWebComponent: module initialization failed', error)
    emit('component-error', {
      componentKey: definition.component_key,
      message: error?.message || 'External component initialization failed'
    })
  }
}

watch(() => [props.component, props.runtimeContext], applyProperties, { deep: true })

onMounted(() => {
  active = true
  mountComponent()
})

onBeforeUnmount(() => {
  active = false
  if (element) {
    for (const eventName of props.component.events || []) {
      element.removeEventListener(eventName, handleCustomEvent)
    }
    element.remove()
    element = null
  }
})
</script>
