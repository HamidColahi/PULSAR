<!--
 File: frontend/src/components/navigation/NavigationGroup.vue
 Description: Recursive metadata-driven navigation group renderer
 Author: MHKolahi@gmail.com
 In collaboration with GPT4 Chat Assistant: Bahram
-->
<script setup>
defineOptions({ name: 'NavigationGroup' })

defineProps({
  group: { type: Object, required: true },
  expandedGroups: { type: Object, required: true },
  pageTitle: { type: Function, required: true },
  translate: { type: Function, required: true },
  goToPage: { type: Function, required: true },
  toggleFavorite: { type: Function, required: true },
  toggleGroup: { type: Function, required: true }
})
</script>

<template>
  <section class="mb-1">
    <button
      type="button"
      class="pulsar-nav-group-trigger flex w-full items-center gap-2 rounded-lg px-2.5 py-2 text-start text-xs font-bold uppercase tracking-wide text-muted transition hover:bg-primary/5 hover:text-label"
      :aria-expanded="expandedGroups[group.group_id] !== false"
      @click="toggleGroup(group.group_id)"
    >
      <span class="min-w-0 flex-1 truncate">
        {{ translate('navigation.group.' + group.group_code, group.title) }}
      </span>
      <span class="text-[10px]">{{ group.items.length }}</span>
      <svg
        class="h-3.5 w-3.5 transition-transform"
        :class="{ 'rotate-180': expandedGroups[group.group_id] !== false }"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        stroke-width="2"
      >
        <path d="m6 9 6 6 6-6" />
      </svg>
    </button>

    <div v-if="expandedGroups[group.group_id] !== false" class="space-y-0.5 ps-2">
      <div
        v-for="item in group.items"
        :key="item.page_key"
        class="pulsar-nav-item group flex items-center gap-1 rounded-lg transition hover:bg-primary/10"
      >
        <button
          type="button"
          class="min-w-0 flex-1 truncate px-2.5 py-2 text-start text-sm text-label hover:text-primary"
          @click="goToPage(item)"
        >
          {{ pageTitle(item) }}
        </button>
        <button
          v-if="!item.is_action"
          type="button"
          class="rounded-md p-1.5 text-muted hover:text-amber-500"
          :title="item.is_favorite ? translate('navigation.remove_favorite', 'Remove favorite') : translate('navigation.add_favorite', 'Add favorite')"
          :aria-label="item.is_favorite ? translate('navigation.remove_favorite', 'Remove favorite') : translate('navigation.add_favorite', 'Add favorite')"
          @click="toggleFavorite(item)"
        >
          <svg
            class="h-3.5 w-3.5"
            viewBox="0 0 24 24"
            :fill="item.is_favorite ? 'currentColor' : 'none'"
            stroke="currentColor"
            stroke-width="1.8"
          >
            <path d="m12 2.8 2.8 5.7 6.3.9-4.6 4.5 1.1 6.3-5.6-3-5.6 3 1.1-6.3L3 9.4l6.3-.9L12 2.8Z" />
          </svg>
        </button>
      </div>

      <div v-for="child in group.children" :key="child.group_id" class="ms-2 border-s border-border ps-2">
        <NavigationGroup
          :group="child"
          :expanded-groups="expandedGroups"
          :page-title="pageTitle"
          :translate="translate"
          :go-to-page="goToPage"
          :toggle-favorite="toggleFavorite"
          :toggle-group="toggleGroup"
        />
      </div>
    </div>
  </section>
</template>
