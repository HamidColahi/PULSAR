<!--
File: PULSAR/frontend/src/components/common/structured_report_renderer.vue
Description: Generic metadata-driven renderer for nested structured Function reports
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
Last Modified: 2026-12-11 (Asia/Baku)
-->
<template>
  <article class="structured-report" :dir="direction">
    <header v-if="headerTitle || headerBadges.length" class="structured-report-header">
      <h2 v-if="headerTitle">{{ translateLabel('header', headerTitle) }}</h2>
      <div v-if="headerBadges.length" class="structured-report-badges">
        <span
          v-for="badge in headerBadges"
          :key="badge.path"
          class="structured-report-badge"
          :class="badgeClass(badge.value)"
        >
          <strong v-if="badge.label">{{ translateLabel(`badge.${badge.path}`, badge.label) }}:</strong>
          {{ formatValue(badge.value) }}
        </span>
      </div>
    </header>

    <section
      v-for="(section, index) in visibleSections"
      :key="section.id || section.key || index"
      class="structured-report-section"
      :class="[`section-${section.type || 'fields'}`, `section-key-${section.key || 'default'}`]"
    >
      <button
        v-if="section.title"
        type="button"
        class="structured-report-section-toggle"
        :aria-expanded="isSectionExpanded(section)"
        @click="toggleSection(section)"
      >
        <span class="structured-report-expand-icon" aria-hidden="true">{{ isSectionExpanded(section) ? '−' : '+' }}</span>
        <span>{{ translateLabel(`section.${section.key}`, section.title) }}</span>
      </button>
      <div v-if="isSectionExpanded(section)" class="structured-report-section-content">

      <dl v-if="section.type === 'fields'" class="structured-report-fields">
        <template
          v-for="field in section.fields || []"
          :key="field.path"
        >
          <dt>{{ translateLabel(`field.${field.path}`, field.label || field.path) }}</dt>
          <dd>
            <span
              v-if="field.display === 'status'"
              class="structured-report-badge"
              :class="badgeClass(resolvePath(resolvePath(data, section.path), field.path))"
            >
              {{ formatValue(resolvePath(resolvePath(data, section.path), field.path)) }}
            </span>
            <div
              v-else-if="field.display === 'markdown'"
              class="structured-report-markdown"
              :dir="markdownDirectionFor(resolvePath(resolvePath(data, section.path), field.path))"
              v-html="renderMarkdown(resolvePath(resolvePath(data, section.path), field.path))"
            ></div>
            <pre v-else-if="isComplex(resolvePath(resolvePath(data, section.path), field.path))">{{ formatValue(resolvePath(resolvePath(data, section.path), field.path)) }}</pre>
            <span v-else>{{ formatValue(resolvePath(resolvePath(data, section.path), field.path)) }}</span>
          </dd>
        </template>
      </dl>

      <ul
        v-else-if="section.type === 'list' || section.type === 'alerts' || section.type === 'actions'"
        class="structured-report-list"
      >
        <li
          v-for="(item, itemIndex) in asArray(resolvePath(data, section.path))"
          :key="(item && (item.id || item.action_code)) || itemIndex"
          :class="{ 'structured-report-alert': section.type === 'alerts' }"
        >
          <template v-if="typeof item === 'string'">
            {{ item }}
          </template>
          <template v-else-if="section.type === 'actions'">
            <strong>{{ item.label || item.title || item.action_code || 'Action' }}</strong>
            <span v-if="item.work_product"> — {{ item.work_product }}</span>
            <span v-if="item.rule_row_no"> (Table 1, Row {{ item.rule_row_no }})</span>
            <p v-if="item.description">{{ item.description }}</p>
          </template>
          <template v-else>
            <strong v-if="item.title">{{ item.title }}</strong>
            <span>{{ item.message || item.description || item.text || formatValue(item) }}</span>
          </template>
        </li>
      </ul>

      <div v-else-if="section.type === 'table'" class="structured-report-table-wrap">
        <table
          class="structured-report-table"
          :class="{ 'structured-report-table-compact': section.compact === true }"
          :style="section.min_width ? { minWidth: `${section.min_width}px` } : null"
        >
          <thead>
            <tr>
              <th v-for="column in section.columns || []" :key="column.path">
                {{ translateLabel(`field.${column.path}`, column.label || column.path) }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="(row, rowIndex) in asArray(resolvePath(data, section.path))"
              :key="row.id || row.row_no || rowIndex"
            >
              <td v-for="column in section.columns || []" :key="column.path">
                <span
                  v-if="column.display === 'status'"
                  class="structured-report-badge"
                  :class="badgeClass(resolvePath(row, column.path))"
                >
                  {{ formatValue(resolvePath(row, column.path)) }}
                </span>
                <span v-else>{{ formatValue(resolvePath(row, column.path)) }}</span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div
        v-else-if="section.type === 'decision_options'"
        class="structured-report-decision-options"
      >
        <template v-if="asArray(resolvePath(data, section.path)).length > 0">
          <p class="structured-report-text">
            {{ translateLabel('selection_notice', 'Select the next PB/SB work items you want the team to create.') }}
          </p>
        </template>
        <p v-else class="structured-report-decision-empty" :dir="String(currentLanguage || '').toLowerCase().startsWith('fa') ? 'rtl' : 'ltr'">
          {{ String(currentLanguage || '').toLowerCase().startsWith('fa')
            ? 'در زمینه این رکورد، گزینه قابل انتخابی برای ایجاد آیتم جدید PB/SB توسط موتور تصمیم‌گیری گزارش نشده است.'
            : 'The decision engine returned no currently selectable PB/SB creation options for this record context.' }}
        </p>
        <div
          v-for="item in asArray(resolvePath(data, section.path))"
          :key="item.option_id || item.action_code"
          class="structured-report-decision-option"
          :class="{ 'is-selected': selectedDecisionOptions.includes(item.action_code) }"
        >
          <div class="structured-report-decision-option-heading">
            <input
              type="checkbox"
              :checked="selectedDecisionOptions.includes(item.action_code)"
              :disabled="props.selectionLoading || !item.selectable || !canSelectDecisionOption(item)"
              :aria-label="item.label || item.work_product || item.action_code"
              @change="toggleDecisionOption(item, $event.target.checked)"
            />
            <button
              type="button"
              class="structured-report-option-toggle"
              :aria-expanded="isOptionExpanded(item)"
              @click="toggleOption(item)"
            >
              <span class="structured-report-expand-icon" aria-hidden="true">{{ isOptionExpanded(item) ? '−' : '+' }}</span>
              <strong>{{ item.label || item.work_product || item.action_code }}</strong>
            </button>
          </div>
          <div v-if="isOptionExpanded(item)" class="structured-report-decision-option-content">
            <span class="structured-report-decision-option-meta">
              {{ item.target_backlog || '—' }}
              <span v-if="item.rule_row_no"> · Table 1, Row {{ item.rule_row_no }}</span>
              <span v-if="item.rp"> · RP {{ item.rp }}</span>
            </span>
            <span v-if="item.description">{{ item.description }}</span>
            <div
              v-if="item.guidance_md || item.guidance_md_fa"
              class="structured-report-markdown structured-report-decision-guidance"
              :dir="markdownDirectionFor(item)"
              v-html="renderMarkdown(item)"
            ></div>
            <span v-if="!item.selectable" class="structured-report-decision-disabled">
              {{ translateLabel('option_not_selectable', 'This option is not currently selectable.') }}
            </span>
          </div>
        </div>
        <div class="structured-report-decision-footer">
          <button
            type="button"
            class="structured-report-confirm-button"
            :disabled="selectedDecisionOptions.length === 0 || props.selectionLoading"
            @click="submitDecisionOptions"
          >
            <svg viewBox="0 0 24 24" aria-hidden="true">
              <path d="M12 5v14M5 12h14" />
            </svg>
            {{ translateLabel('create_selected_records', 'Create selected PB/SB records') }}
            <span class="structured-report-create-count">({{ selectedDecisionOptions.length }})</span>
          </button>
          <div
            v-if="selectedDecisionOptionItems.length"
            class="structured-report-selection-review"
            aria-live="polite"
          >
            <strong>{{ translateLabel('selected_options', 'Selected options') }} ({{ selectedDecisionOptionItems.length }})</strong>
            <ol>
              <li v-for="item in selectedDecisionOptionItems" :key="item.action_code">
                {{ item.label || item.work_product || item.action_code }}
              </li>
            </ol>
          </div>
        </div>
      </div>

      <div v-else-if="section.type === 'record'" class="structured-report-record">
        <dl class="structured-report-fields">
          <template
            v-for="field in section.fields || []"
            :key="field.path"
          >
            <dt>{{ translateLabel(`field.${field.path}`, field.label || field.path) }}</dt>
            <dd>
              <span
                v-if="field.display === 'status'"
                class="structured-report-badge"
                :class="badgeClass(resolvePath(resolvePath(data, section.path), field.path))"
              >
                {{ formatValue(resolvePath(resolvePath(data, section.path), field.path)) }}
              </span>
              <div
                v-else-if="field.display === 'markdown'"
                class="structured-report-markdown"
                :dir="markdownDirectionFor(resolvePath(resolvePath(data, section.path), field.path))"
                v-html="renderMarkdown(resolvePath(resolvePath(data, section.path), field.path))"
              ></div>
              <span v-else>{{ formatValue(resolvePath(resolvePath(data, section.path), field.path)) }}</span>
            </dd>
          </template>
        </dl>
      </div>

      <div v-else-if="section.type === 'bilingual_text'" class="structured-report-bilingual">
        <div v-if="resolvePath(data, (section.path_en || (section.path + '.en')))" class="structured-report-language-block" dir="ltr">
          <div class="structured-report-language-heading"><strong>English</strong><button type="button" class="structured-report-copy" aria-label="Copy English text" title="Copy English text" @click="copyText(resolvePath(data, (section.path_en || (section.path + '.en'))))"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg></button></div>
          <p>{{ resolvePath(data, (section.path_en || (section.path + '.en'))) }}</p>
        </div>
        <div v-if="resolvePath(data, (section.path_fa || (section.path + '.fa')))" class="structured-report-language-block" dir="rtl">
          <div class="structured-report-language-heading"><strong>فارسی</strong><button type="button" class="structured-report-copy" aria-label="کپی متن فارسی" title="کپی متن فارسی" @click="copyText(resolvePath(data, (section.path_fa || (section.path + '.fa'))))"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg></button></div>
          <p>{{ resolvePath(data, (section.path_fa || (section.path + '.fa'))) }}</p>
        </div>
      </div>

      <div v-else-if="section.type === 'bilingual_markdown'" class="structured-report-bilingual">
        <div v-if="resolvePath(data, (section.path_en || (section.path + '.guidance_md')))" class="structured-report-language-block" dir="ltr">
          <div class="structured-report-language-heading"><strong>English</strong><button type="button" class="structured-report-copy" aria-label="Copy English guidance" title="Copy English guidance" @click="copyText(resolvePath(data, (section.path_en || (section.path + '.guidance_md'))))"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg></button></div>
          <div class="structured-report-markdown" dir="ltr" v-html="renderMarkdown(resolvePath(data, (section.path_en || (section.path + '.guidance_md'))))"></div>
        </div>
        <div v-if="resolvePath(data, (section.path_fa || (section.path + '.guidance_md_fa')))" class="structured-report-language-block" dir="rtl">
          <div class="structured-report-language-heading"><strong>فارسی</strong><button type="button" class="structured-report-copy" aria-label="کپی راهنمای فارسی" title="کپی راهنمای فارسی" @click="copyText(resolvePath(data, (section.path_fa || (section.path + '.guidance_md_fa'))))"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg></button></div>
          <div class="structured-report-markdown" dir="rtl" v-html="renderMarkdown(resolvePath(data, (section.path_fa || (section.path + '.guidance_md_fa'))))"></div>
        </div>
      </div>

      <div v-else-if="section.type === 'story_tree'" class="structured-report-story-tree">
        <article
          v-for="story in asArray(resolvePath(data, section.path))"
          :key="story.story_code"
          class="structured-report-story"
        >
          <header class="structured-report-story-heading">
            <span class="structured-report-story-order">{{ story.story_order }}</span>
            <div>
              <h4 dir="ltr">{{ story.title_en }}</h4>
              <p dir="rtl">{{ story.title_fa }}</p>
            </div>
            <span class="structured-report-story-count">{{ asArray(story.rules).length }} rules</span>
          </header>
          <div class="structured-report-story-summary">
            <div v-if="story.summary_en" class="structured-report-language-block" dir="ltr">
              <strong>Summary</strong>
              <div class="structured-report-markdown" dir="ltr" v-html="renderMarkdown(cleanNarrativeText(story.summary_en))"></div>
            </div>
            <div v-if="story.summary_fa" class="structured-report-language-block" dir="rtl">
              <strong>خلاصه</strong>
              <div class="structured-report-markdown" dir="rtl" v-html="renderMarkdown(cleanNarrativeText(story.summary_fa))"></div>
            </div>
          </div>
          <details class="structured-report-story-details">
            <summary>Detailed story · جزئیات داستان</summary>
            <div class="structured-report-story-narrative">
              <div v-if="story.details_en" class="structured-report-language-block" dir="ltr">
                <strong>Detailed narrative</strong>
                <div class="structured-report-markdown" dir="ltr" v-html="renderMarkdown(cleanNarrativeText(story.details_en))"></div>
              </div>
              <div v-if="story.details_fa" class="structured-report-language-block" dir="rtl">
                <strong>شرح تفصیلی</strong>
                <div class="structured-report-markdown" dir="rtl" v-html="renderMarkdown(cleanNarrativeText(story.details_fa))"></div>
              </div>
            </div>
            <div
              v-for="rule in asArray(story.rules)"
              :key="rule.row_no"
              class="structured-report-story-rule"
            >
              <h5>
                Table 1 · Row {{ rule.row_no }} — {{ rule.pbi_sbi || rule.inquiry }}
                <span class="structured-report-story-action">{{ rule.action }}</span>
              </h5>
              <dl class="structured-report-story-rule-meta">
                <div><dt>Event</dt><dd>{{ rule.event }}</dd></div>
                <div><dt>Reaction</dt><dd>{{ rule.reaction }}</dd></div>
                <div><dt>Inquiry</dt><dd>{{ rule.inquiry }}</dd></div>
                <div><dt>Backlog</dt><dd>{{ rule.backlog }}</dd></div>
                <div><dt>Start → Final</dt><dd>{{ rule.start_state }} → {{ rule.final_state }}</dd></div>
                <div><dt>RP</dt><dd>{{ rule.rp || '—' }}</dd></div>
              </dl>
            </div>
          </details>
        </article>
      </div>

      <div v-else-if="section.type === 'bilingual_field_table'" class="structured-report-bilingual-tables">
        <div class="structured-report-table-wrap" dir="ltr">
          <h4>Fields to complete or update · English</h4>
          <table class="structured-report-table"><thead><tr><th>Field</th><th>Required</th><th>Instructions</th></tr></thead>
            <tbody><tr v-for="item in editableGuidanceRows(section.path)" :key="item.field">
              <td dir="ltr">{{ item.label_en || item.field }}</td><td dir="ltr">{{ item.required ? 'Required' : 'Optional' }}</td>
              <td dir="ltr"><div class="structured-report-copy-cell"><span>{{ item.instructions_en }}</span><button type="button" class="structured-report-copy" :aria-label="'Copy ' + (item.label_en || item.field)" title="Copy instructions" @click="copyText(item.instructions_en)"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg></button></div></td>
            </tr></tbody>
          </table>
        </div>
        <div class="structured-report-table-wrap" dir="rtl">
          <h4>فیلدهای قابل تکمیل یا بروزرسانی · فارسی</h4>
          <table class="structured-report-table"><thead><tr><th>فیلد</th><th>ضروری بودن</th><th>راهنمای تکمیل</th></tr></thead>
            <tbody><tr v-for="item in editableGuidanceRows(section.path)" :key="item.field">
              <td dir="rtl">{{ item.label_fa || item.field }}</td><td dir="rtl">{{ item.required ? 'ضروری' : 'اختیاری' }}</td>
              <td dir="rtl"><div class="structured-report-copy-cell"><span>{{ item.instructions_fa }}</span><button type="button" class="structured-report-copy" :aria-label="'کپی راهنمای ' + (item.label_fa || item.field)" title="کپی راهنما" @click="copyText(item.instructions_fa)"><svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="12" height="13" rx="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/></svg></button></div></td>
            </tr></tbody>
          </table>
        </div>
        <p class="structured-report-system-note">System-managed fields are not editable and are excluded from these tables. / فیلدهای تحت مدیریت سیستم قابل ویرایش نیستند و از این جدول‌ها حذف شده‌اند.</p>
      </div>

      <p v-else-if="section.type === 'text'" class="structured-report-text">
        {{ formatValue(resolvePath(data, section.path)) }}
      </p>

      <pre v-else class="structured-report-json">{{ formatValue(resolvePath(data, section.path)) }}</pre>
      </div>
    </section>

    <section v-if="unmappedKeys.length" class="structured-report-section">
      <h3>{{ translateLabel('additional_data', definition.unmapped_title || 'Additional Data') }}</h3>
      <dl class="structured-report-fields">
        <template v-for="key in unmappedKeys" :key="key">
          <dt>{{ key }}</dt>
          <dd><pre>{{ formatValue(data[key]) }}</pre></dd>
        </template>
      </dl>
    </section>
  </article>
</template>

<script setup>
import { computed, ref, watch } from 'vue'
import { marked } from 'marked'
import DOMPurify from 'dompurify'
import { useTranslation } from '@/composables/useTranslation'

const { translate, currentLanguage } = useTranslation()
const translations = ref({})

const emit = defineEmits(['select-options'])

const props = defineProps({
  data: {
    type: [Object, Array, String, Number, Boolean],
    default: null
  },
  definition: {
    type: Object,
    default: () => ({})
  },
  direction: {
    type: String,
    default: 'ltr'
  },
  selectionLoading: {
    type: Boolean,
    default: false
  }
})

const selectedDecisionOptions = ref([])
const expandedSections = ref(new Set())
const expandedOptions = ref(new Set())
const decisionOptions = computed(() => asArray(
  resolvePath(props.data, 'decision_engine.development_decision.options')
))
const selectedDecisionOptionItems = computed(() => (
  decisionOptions.value.filter(item => selectedDecisionOptions.value.includes(item.action_code))
))
const markdownDirection = computed(() => (
  String(currentLanguage.value || '').toLowerCase().startsWith('fa') ? 'rtl' : 'ltr'
))

const headerTitle = computed(() => props.definition.hide_header_title ? '' : (props.definition.header?.title || props.definition.title || ''))

watch(
  () => props.data,
  () => {
    selectedDecisionOptions.value = []
  },
  { deep: true }
)

function sectionIdentity(section) {
  return String(section.id || section.key || section.path || section.title || '')
}

function optionIdentity(option) {
  return String(option.option_id || option.action_code || '')
}

function isSectionExpanded(section) {
  return expandedSections.value.has(sectionIdentity(section))
}

function toggleSection(section) {
  const key = sectionIdentity(section)
  const next = new Set(expandedSections.value)
  if (next.has(key)) next.delete(key)
  else next.add(key)
  expandedSections.value = next
}

function isOptionExpanded(option) {
  return expandedOptions.value.has(optionIdentity(option))
}

function toggleOption(option) {
  const key = optionIdentity(option)
  const next = new Set(expandedOptions.value)
  if (next.has(key)) next.delete(key)
  else next.add(key)
  expandedOptions.value = next
}

function canSelectDecisionOption(option) {
  if (!option?.selectable) return false
  if (selectedDecisionOptions.value.includes(option.action_code)) return true
  if (selectedDecisionOptions.value.length === 0) return true
  const decision = props.data?.decision_engine?.development_decision || {}
  const options = asArray(decision.options)
  const compatibility = asArray(decision.compatibility_matrix)

  return option.selection_compatible === true &&
    selectedDecisionOptions.value.every(code => {
      const current = options.find(item => item.action_code === code)
      if (!current?.selection_compatible || !current.option_id || !option.option_id) {
        return false
      }
      return compatibility.some(pair => (
        pair.compatible === true &&
        (
          (pair.left_option_id === current.option_id && pair.right_option_id === option.option_id) ||
          (pair.left_option_id === option.option_id && pair.right_option_id === current.option_id)
        )
      ))
    })
}

function toggleDecisionOption(option, checked) {
  if (!option?.action_code || !canSelectDecisionOption(option)) return
  if (checked) {
    if (!selectedDecisionOptions.value.includes(option.action_code)) {
      selectedDecisionOptions.value = [...selectedDecisionOptions.value, option.action_code]
    }
  } else {
    selectedDecisionOptions.value = selectedDecisionOptions.value.filter(
      code => code !== option.action_code
    )
  }
}

function submitDecisionOptions() {
  if (selectedDecisionOptions.value.length > 0) {
    emit('select-options', [...selectedDecisionOptions.value])
  }
}

const translationKeys = computed(() => {
  const prefix = props.definition.translation_prefix
  if (!prefix) return ['pulsar.common.yes', 'pulsar.common.no', 'pulsar.function_result.null_value']

  const keys = [
    'pulsar.common.yes',
    'pulsar.common.no',
    'pulsar.function_result.null_value',
    `${prefix}.header`,
    `${prefix}.additional_data`
  ]

  for (const badge of props.definition.header?.badges || []) {
    keys.push(`${prefix}.badge.${badge.path}`)
  }

  for (const section of props.definition.sections || []) {
    if (section.key) keys.push(`${prefix}.section.${section.key}`)
    if (section.type === 'decision_options' || section.type === 'story_tree') {
      keys.push(
        `${prefix}.selection_notice`,
        `${prefix}.selected_options`,
        `${prefix}.create_selected_records`,
        `${prefix}.option_not_selectable`
      )
    }
    for (const field of section.fields || []) {
      if (field.path) keys.push(`${prefix}.field.${field.path}`)
    }
    for (const column of section.columns || []) {
      if (column.path) keys.push(`${prefix}.field.${column.path}`)
    }
  }

  return [...new Set(keys)]
})

async function loadTranslations() {
  const languageCode = currentLanguage.value
  const keys = translationKeys.value
  const loaded = {}

  await Promise.all(keys.map(async key => {
    loaded[key] = await translate(key, languageCode)
  }))

  if (languageCode === currentLanguage.value) {
    translations.value = loaded
  }
}

watch([translationKeys, currentLanguage], loadTranslations, {
  deep: true,
  immediate: true
})

function translateLabel(suffix, fallback) {
  const prefix = props.definition.translation_prefix
  if (!prefix) return fallback
  const key = `${prefix}.${suffix}`
  const value = translations.value[key]
  return value && value !== key ? value : fallback
}
const headerBadges = computed(() => {
  const configured = props.definition.header?.badges
  if (!Array.isArray(configured)) return []
  return configured.map(item => ({
    ...item,
    value: resolvePath(props.data, item.path)
  })).filter(item => item.value !== null && item.value !== undefined && item.value !== '')
})

const visibleSections = computed(() => (
  Array.isArray(props.definition.sections)
    ? props.definition.sections.filter(section => (
        section && typeof section === 'object' &&
        (section.visible !== false) &&
        hasValue(resolvePath(props.data, section.path), section)
      ))
    : []
))

const unmappedKeys = computed(() => {
  if (!props.definition.show_unmapped || !props.data || typeof props.data !== 'object' || Array.isArray(props.data)) {
    return []
  }
  const mapped = new Set((props.definition.sections || []).map(section => section.path).filter(Boolean))
  return Object.keys(props.data).filter(key => !mapped.has(key))
})

function resolvePath(source, path) {
  if (!path) return source
  return String(path).split('.').reduce((value, key) => {
    if (value === null || value === undefined) return undefined
    return value[key]
  }, source)
}

function hasValue(value, section) {
  if (section.type === 'fields' || section.type === 'record') {
    return Array.isArray(section.fields) && section.fields.length > 0
  }
  if (section.type === 'decision_options') {
    // Keep the decision section visible even when the evaluator returns no
    // currently selectable options, so the empty result is explicit to users.
    return true
  }
  if (section.type === 'table' || section.type === 'list' || section.type === 'alerts' || section.type === 'actions' || section.type === 'story_tree') {
    return Array.isArray(value) && value.length > 0
  }
  return value !== null && value !== undefined && value !== ''
}

function asArray(value) {
  return Array.isArray(value) ? value : []
}

function editableGuidanceRows(path) {
  return asArray(resolvePath(props.data, path)).filter(item => (
    item && item.system_managed !== true &&
    (item.instructions_en || item.instructions_fa)
  ))
}

async function copyText(value) {
  if (value === null || value === undefined || value === '') return
  try {
    await navigator.clipboard.writeText(String(value))
  } catch (error) {
    const element = document.createElement('textarea')
    element.value = String(value)
    element.setAttribute('readonly', '')
    element.style.position = 'fixed'
    element.style.opacity = '0'
    document.body.appendChild(element)
    element.select()
    document.execCommand('copy')
    element.remove()
  }
}

function isComplex(value) {
  return value !== null && typeof value === 'object'
}

function resolveMarkdownContent(value) {
  const isPersian = markdownDirection.value === 'rtl'
  if (typeof value === 'string') return value
  if (!value || typeof value !== 'object') return ''
  if (value.content_en !== undefined || value.content_fa !== undefined) {
    return isPersian ? (value.content_fa || value.content_en || '') : (value.content_en || value.content_fa || '')
  }
  return isPersian ? (value.guidance_md_fa || value.guidance_md || '') : (value.guidance_md || value.guidance_md_fa || '')
}

function markdownDirectionFor(value) {
  const prefersPersian = String(currentLanguage.value || '').toLowerCase().startsWith('fa')
  if (value && typeof value === 'object') {
    const hasEnglish = Boolean(value.content_en || value.guidance_md)
    const hasPersian = Boolean(value.content_fa || value.guidance_md_fa)
    if (prefersPersian && hasPersian) return 'rtl'
    if (prefersPersian && hasEnglish) return 'ltr'
    if (!prefersPersian && hasEnglish) return 'ltr'
    if (!prefersPersian && hasPersian) return 'rtl'
  }
  return markdownDirection.value
}

function cleanNarrativeText(value) {
  if (typeof value !== 'string') return value ?? ''
  return value
    .replace(/Narrative grouping only; not an execution order\. Rules may be activated across Stories, revisited, and instantiated repeatedly according to current project evidence and Events\.?/gi, '')
    .replace(/این گروه‌بندی صرفاً روایی است و ترتیب اجرا نیست\. قواعد می‌توانند بر اساس شواهد و رخدادهای جاری، در Storyهای مختلف فعال شوند، به Storyهای قبلی بازگردند و برای نمونه‌های کاری مستقل تکرار شوند\.?/g, '')
    .replace(/\n{3,}/g, '\n\n')
    .trim()
}

function renderMarkdown(value) {
  const source = cleanNarrativeText(resolveMarkdownContent(value))
  if (!source) return ''
  const html = marked.parse(source, { async: false, gfm: true, breaks: true })
  return DOMPurify.sanitize(html)
}

function formatValue(value) {
  if (value === null || value === undefined || value === '') {
    const key = 'pulsar.function_result.null_value'
    return translations.value[key] && translations.value[key] !== key
      ? translations.value[key]
      : '—'
  }
  if (typeof value === 'boolean') {
    const key = value ? 'pulsar.common.yes' : 'pulsar.common.no'
    return translations.value[key] && translations.value[key] !== key
      ? translations.value[key]
      : (value ? 'Yes' : 'No')
  }
  if (isComplex(value)) return JSON.stringify(value, null, 2)
  return String(value)
}

function badgeClass(value) {
  const normalized = String(value ?? '').trim().toUpperCase()
  if (['SUCCESS', 'READY', 'MATCHED', 'COMPLETED', 'APPROVED', 'ELIGIBLE', 'SATISFIED', 'OWNER_RECORD_PRESENT', 'ROOT_RULE'].includes(normalized)) return 'badge-success'
  if (['WARNING', 'PENDING', 'DRAFT', 'CONTINUE', 'PARTIAL_SEMANTICS', 'CONDITIONAL', 'UNRESOLVED', 'OWNER_NOT_ASSIGNED', 'OWNER_COLUMN_MISSING'].includes(normalized)) return 'badge-warning'
  if (['ERROR', 'FAILED', 'CONFLICT', 'STOPPED', 'BLOCKED', 'INVALID_OWNER_REFERENCE', 'SELF_REFERENCE', 'OWNER_CYCLE_DETECTED', 'OWNER_RECORD_MISSING'].includes(normalized)) return 'badge-danger'
  return 'badge-neutral'
}
</script>

<style scoped>
.structured-report {
  display: grid;
  gap: 1rem;
  min-width: 0;
  color: var(--text-primary, #1f2937);
}
.structured-report-header,
.structured-report-section {
  min-width: 0;
  padding: 1rem 1.125rem;
  border: 1px solid var(--border-color, #dbe1ea);
  border-radius: 0.75rem;
  background: var(--surface-primary, #fff);
}
.structured-report-header {
  display: grid;
  gap: 0.75rem;
}
.structured-report-header h2,
.structured-report-section h3 {
  margin: 0;
  font-size: 1rem;
  font-weight: 700;
}
.structured-report-section h3 {
  margin-bottom: 0.875rem;
}
.structured-report-section-toggle,
.structured-report-option-toggle {
  display: flex;
  align-items: center;
  gap: 0.65rem;
  width: 100%;
  min-width: 0;
  padding: 0;
  border: 0;
  background: transparent;
  color: var(--text-primary, #1f2937);
  text-align: start;
  cursor: pointer;
}
.structured-report-section-toggle {
  min-height: 2.25rem;
  padding: 0.35rem 0.55rem;
  border-radius: 0.45rem;
  font-size: 0.94rem;
  font-weight: 700;
}
.section-key-guidance_overview .structured-report-section-toggle {
  color: #0f766e;
  background: #f0fdfa;
}
.section-key-guidance_semantics .structured-report-section-toggle {
  color: #1d4ed8;
  background: #eff6ff;
}
.section-key-project_information .structured-report-section-toggle,
.section-key-selected_product_backlog_item .structured-report-section-toggle {
  color: #475569;
  background: #f8fafc;
}
.section-key-development_decision .structured-report-section-toggle {
  min-height: 2.65rem;
  padding: 0.5rem 0.7rem;
  border: 1px solid #f59e0b;
  border-radius: 0.55rem;
  color: #92400e;
  background: linear-gradient(90deg, #fef3c7 0%, #fffbeb 100%);
  font-size: 1rem;
  font-weight: 800;
}
.structured-report-decision-empty {
  margin: 0.25rem 0;
  padding: 0.85rem 1rem;
  border: 1px dashed #d6a64a;
  border-radius: 0.5rem;
  color: #854d0e;
  background: #fffbeb;
}
.section-key-colony_item_guidance {
  border-color: #c4b5fd;
  background: linear-gradient(180deg, #faf5ff 0%, var(--surface-primary, #fff) 8rem);
  box-shadow: 0 2px 10px rgb(109 40 217 / 8%);
}
.section-key-colony_item_guidance > .structured-report-section-toggle {
  min-height: 2.7rem;
  padding: 0.55rem 0.7rem;
  border: 1px solid #c4b5fd;
  border-radius: 0.55rem;
  color: #6d28d9;
  background: #f3e8ff;
  font-size: 1.02rem;
  font-weight: 800;
}
.section-key-developer_guidance .structured-report-section-toggle {
  color: #166534;
  background: #f0fdf4;
}
.section-key-warnings .structured-report-section-toggle {
  color: #b45309;
  background: #fffbeb;
}
.structured-report-section-content {
  min-width: 0;
  padding-top: 0.9rem;
}
.structured-report-expand-icon {
  display: inline-flex;
  flex: 0 0 1.35rem;
  width: 1.35rem;
  height: 1.35rem;
  align-items: center;
  justify-content: center;
  border: 1px solid var(--border-color, #cbd5e1);
  border-radius: 0.35rem;
  color: var(--primary-color, #2563eb);
  font-size: 1rem;
  font-weight: 700;
  line-height: 1;
}
.structured-report-section-toggle:hover,
.structured-report-option-toggle:hover {
  color: var(--primary-color, #2563eb);
}
.structured-report-badges {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
}
.structured-report-badge {
  display: inline-flex;
  align-items: center;
  gap: 0.25rem;
  width: fit-content;
  padding: 0.25rem 0.625rem;
  border: 1px solid var(--border-color, #d1d5db);
  border-radius: 999px;
  background: var(--surface-secondary, #f9fafb);
  font-size: 0.75rem;
  font-weight: 600;
}
.badge-success {
  border-color: #86efac;
  background: #f0fdf4;
  color: #166534;
}
.badge-warning {
  border-color: #fcd34d;
  background: #fffbeb;
  color: #92400e;
}
.badge-danger {
  border-color: #fca5a5;
  background: #fef2f2;
  color: #991b1b;
}
.badge-neutral {
  color: var(--text-secondary, #6b7280);
}
.structured-report-fields {
  display: grid;
  grid-template-columns: minmax(8rem, 0.35fr) minmax(0, 1fr);
  gap: 0.625rem 1rem;
  margin: 0;
}
.structured-report-fields dt {
  color: var(--text-secondary, #6b7280);
  font-size: 0.8125rem;
  font-weight: 600;
}
.structured-report-fields dd {
  min-width: 0;
  margin: 0;
  font-size: 0.875rem;
  overflow-wrap: anywhere;
}
.structured-report-fields pre,
.structured-report-json {
  max-width: 100%;
  margin: 0;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  font-size: 0.8125rem;
}
.structured-report-list {
  display: grid;
  gap: 0.625rem;
  margin: 0;
  padding-inline-start: 1.25rem;
}
.structured-report-list li {
  padding-inline-start: 0.25rem;
  line-height: 1.6;
  overflow-wrap: anywhere;
}
.structured-report-alert {
  color: var(--error-text, #b91c1c);
}
.structured-report-list p {
  margin-top: 0.25rem;
  color: var(--text-secondary, #6b7280);
}
 .structured-report-table-wrap {
  width: 100%;
  max-width: 100%;
  min-width: 0;
  overflow-x: auto;
  overflow-y: hidden;
  overscroll-behavior-x: contain;
  -webkit-overflow-scrolling: touch;
  scrollbar-width: thin;
}
.structured-report-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.8125rem;
}
.structured-report-table th,
.structured-report-table td {
  padding: 0.625rem 0.75rem;
  border-bottom: 1px solid var(--border-color, #e5e7eb);
  text-align: start;
  vertical-align: top;
  overflow-wrap: anywhere;
}
 .structured-report-table th {
  background: var(--surface-secondary, #f3f4f6);
  font-weight: 700;
}
.structured-report-table-compact {
  width: max-content;
  min-width: 100%;
  table-layout: auto;
  font-size: 0.68rem;
}
.structured-report-table-compact th,
.structured-report-table-compact td {
  padding: 0.35rem 0.45rem;
  white-space: nowrap;
  overflow-wrap: normal;
}
.structured-report-table-compact td:last-child {
  min-width: 15rem;
  max-width: 24rem;
  white-space: normal;
  overflow-wrap: anywhere;
}
 .structured-report-text {
  margin: 0;
  line-height: 1.7;
  white-space: pre-wrap;
}
.structured-report-bilingual,
.structured-report-bilingual-tables { display: grid; gap: 1rem; min-width: 0; }
.structured-report-language-block { min-width: 0; padding: 0.8rem 0.9rem; border: 1px solid var(--border-color, #dbe1ea); border-radius: 0.6rem; text-align: start; }
.structured-report-language-heading,
.structured-report-copy-cell { display: flex; align-items: flex-start; justify-content: space-between; gap: 0.5rem; }
.structured-report-language-block p { margin: 0.5rem 0 0; line-height: 1.8; white-space: pre-wrap; }
.structured-report-language-block .structured-report-markdown { margin-top: 0.5rem; }
.structured-report-copy { display: inline-flex; flex: 0 0 auto; align-items: center; justify-content: center; width: 1.35rem; height: 1.35rem; padding: 0.15rem; border: 0; border-radius: 0.25rem; background: transparent; color: var(--text-secondary, #6b7280); cursor: pointer; }
.structured-report-copy:hover { background: var(--surface-secondary, #f3f4f6); color: var(--primary-color, #2563eb); }
.structured-report-copy svg { width: 0.95rem; height: 0.95rem; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
.structured-report-bilingual-tables h4 { margin: 0 0 0.5rem; font-size: 0.875rem; font-weight: 700; }
.structured-report-copy-cell span { flex: 1; min-width: 0; line-height: 1.7; }
.structured-report-system-note { margin: 0; color: var(--text-secondary, #6b7280); font-size: 0.75rem; line-height: 1.7; }
.structured-report-markdown {
  min-width: 0;
  line-height: 1.7;
  overflow-wrap: anywhere;
  text-align: start;
}
.structured-report-markdown :deep(h1),
.structured-report-markdown :deep(h2),
.structured-report-markdown :deep(h3) {
  margin: 0.8em 0 0.45em;
  font-weight: 700;
}
.structured-report-markdown :deep(p),
.structured-report-markdown :deep(ul),
.structured-report-markdown :deep(ol),
.structured-report-markdown :deep(blockquote) {
  margin: 0.45em 0;
}
.structured-report-markdown :deep(ul),
.structured-report-markdown :deep(ol) {
  padding-inline-start: 1.4em;
}
.structured-report-markdown :deep(pre),
.structured-report-markdown :deep(code) {
  max-width: 100%;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
}
.structured-report-markdown :deep(table) {
  display: block;
  max-width: 100%;
  overflow-x: auto;
  border-collapse: collapse;
}
.structured-report-markdown :deep(th),
.structured-report-markdown :deep(td) {
  padding: 0.35rem 0.5rem;
  border: 1px solid var(--border-color, #dbe1ea);
}
.structured-report-story-tree {
  display: grid;
  gap: 0.85rem;
}
.structured-report-story {
  min-width: 0;
  padding: 0.85rem;
  border: 1px solid var(--border-color, #dbe1ea);
  border-radius: 0.65rem;
}
.structured-report-story-heading {
  display: flex;
  align-items: flex-start;
  gap: 0.65rem;
}
.structured-report-story-order {
  display: inline-flex;
  flex: 0 0 1.65rem;
  width: 1.65rem;
  height: 1.65rem;
  align-items: center;
  justify-content: center;
  border: 1px solid var(--border-color, #cbd5e1);
  border-radius: 50%;
  font-size: 0.78rem;
  font-weight: 700;
}
.structured-report-story-heading h4,
.structured-report-story-heading p {
  margin: 0;
  line-height: 1.6;
}
.structured-report-story-heading h4 { font-size: 0.9rem; }
.structured-report-story-heading p {
  color: var(--text-secondary, #6b7280);
  font-size: 0.82rem;
}
.structured-report-story-count {
  margin-inline-start: auto;
  color: var(--text-secondary, #6b7280);
  font-size: 0.72rem;
  white-space: nowrap;
}
.structured-report-story-summary {
  display: grid;
  gap: 0.55rem;
  margin-top: 0.7rem;
}
.structured-report-story-narrative {
  display: grid;
  gap: 0.65rem;
  margin-top: 0.7rem;
}
.structured-report-story-details {
  margin-top: 0.7rem;
  border-top: 1px solid var(--border-color, #e5e7eb);
  padding-top: 0.6rem;
}
.structured-report-story-details > summary {
  color: var(--primary-color, #2563eb);
  font-size: 0.82rem;
  font-weight: 650;
  cursor: pointer;
}
.structured-report-story-rule {
  min-width: 0;
  margin-top: 0.7rem;
  padding: 0.7rem;
  border-inline-start: 3px solid var(--border-color, #cbd5e1);
  background: var(--surface-secondary, #f9fafb);
}
.structured-report-story-rule h5 {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
  align-items: center;
  margin: 0 0 0.5rem;
  font-size: 0.82rem;
}
.structured-report-story-action {
  color: var(--text-secondary, #6b7280);
  font-size: 0.72rem;
  font-weight: 600;
}
.structured-report-story-rule-meta {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(10rem, 1fr));
  gap: 0.35rem 0.8rem;
  margin: 0 0 0.5rem;
}
.structured-report-story-rule-meta div { min-width: 0; }
.structured-report-story-rule-meta dt {
  color: var(--text-secondary, #6b7280);
  font-size: 0.68rem;
  font-weight: 650;
}
.structured-report-story-rule-meta dd {
  margin: 0;
  font-size: 0.76rem;
  overflow-wrap: anywhere;
}
.structured-report-story-guidance {
  margin-top: 0.55rem;
  padding-top: 0.45rem;
  border-top: 1px dashed var(--border-color, #d1d5db);
}
.structured-report-story-guidance > strong {
  display: block;
  margin-bottom: 0.25rem;
  font-size: 0.72rem;
}
.structured-report-decision-options {
  display: grid;
  gap: 0.75rem;
}
.structured-report-decision-option {
  padding: 0.7rem 0.8rem;
  border: 1px solid var(--border-color, #dbe1ea);
  border-radius: 0.625rem;
}
.structured-report-decision-option.is-selected {
  border-color: var(--primary-color, #2563eb);
  background: var(--surface-secondary, #f8fafc);
}
.structured-report-decision-option-heading {
  display: flex;
  align-items: flex-start;
  gap: 0.7rem;
}
.structured-report-decision-option-heading input {
  flex: 0 0 auto;
  margin-top: 0.32rem;
  accent-color: var(--primary-color, #2563eb);
}
.structured-report-option-toggle {
  flex: 1;
  color: var(--primary-color, #2563eb);
  font-size: 0.9rem;
  font-weight: 750;
}
.structured-report-option-toggle strong {
  font-weight: 750;
}
.structured-report-decision-option-content {
  display: grid;
  gap: 0.4rem;
  min-width: 0;
  padding: 0.65rem 0 0.1rem 2rem;
  font-size: 0.84rem;
  line-height: 1.6;
}
.structured-report-decision-option-meta {
  color: var(--text-secondary, #6b7280);
  font-size: 0.75rem;
}
.structured-report-decision-guidance {
  white-space: pre-wrap;
  color: var(--text-secondary, #6b7280);
}
.structured-report-decision-disabled {
  color: var(--text-secondary, #6b7280);
  font-size: 0.75rem;
}
.structured-report-decision-footer {
  display: grid;
  justify-items: start;
  gap: 0.75rem;
  padding-top: 0.65rem;
}
.structured-report-create-count {
  padding-inline-start: 0.15rem;
  font-weight: 800;
}
.structured-report-selection-review {
  width: 100%;
  padding: 0.75rem 0.9rem;
  border: 1px solid var(--primary-color, #2563eb);
  border-inline-start-width: 4px;
  border-radius: 0.55rem;
  background: var(--surface-secondary, #eff6ff);
  color: var(--primary-color, #1d4ed8);
  font-size: 0.85rem;
  font-weight: 650;
}
.structured-report-selection-review ol {
  display: grid;
  gap: 0.3rem;
  margin: 0.45rem 0 0;
  padding-inline-start: 1.35rem;
  font-weight: 700;
}
.structured-report-selection-review li {
  padding-inline-start: 0.2rem;
  overflow-wrap: anywhere;
}
.structured-report-confirm-button {
  display: inline-flex;
  align-items: center;
  gap: 0.45rem;
  border: 1px solid var(--border-color, #dbe1ea);
  border-radius: 0.5rem;
  padding: 0.55rem 0.9rem;
  background: var(--primary-color, #2563eb);
  color: white;
  font-size: 0.8125rem;
  font-weight: 600;
}
 .structured-report-confirm-button:disabled {
  cursor: not-allowed;
  opacity: 0.45;
}
.structured-report-confirm-button svg {
  width: 0.95rem;
  height: 0.95rem;
  fill: none;
  stroke: currentColor;
  stroke-width: 2;
  stroke-linecap: round;
}
@media (max-width: 640px) {
  .structured-report-fields {
    grid-template-columns: minmax(0, 1fr);
    gap: 0.25rem;
  }
  .structured-report-fields dd {
    margin-bottom: 0.5rem;
  }
}
</style>
