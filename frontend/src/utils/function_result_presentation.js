/*
File: frontend/src/utils/function_result_presentation.js
Description: Shared semantic presentation rules for Function result renderers.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
*/

const ALLOWED_TONES = new Set(['success', 'warning', 'danger', 'info', 'neutral'])

export function resolveSemanticTone(value, field, presentation = {}) {
  const token = String(value ?? '').trim().toUpperCase()
  const configured = presentation?.semantic_fields?.[field]
  const configuredTone = configured && typeof configured === 'object'
    ? configured[token] ?? configured.default
    : null

  if (configuredTone && ALLOWED_TONES.has(String(configuredTone).toLowerCase())) {
    return `tone-${String(configuredTone).toLowerCase()}`
  }

  const fieldName = String(field || '').toLowerCase()
  if (/risk|severity/.test(fieldName)) {
    if (['LOW', 'INFO', 'INFORMATIONAL'].includes(token)) return 'tone-success'
    if (['MEDIUM', 'MODERATE', 'WARNING'].includes(token)) return 'tone-warning'
    if (['HIGH', 'CRITICAL', 'SEVERE'].includes(token)) return 'tone-danger'
  }

  if (/status|state|result/.test(fieldName)) {
    if (['SUCCESS', 'PASS', 'PASSED', 'ACTIVE', 'APPLIED', 'COMPLETED', 'UNCHANGED'].includes(token)) return 'tone-success'
    if (['WARNING', 'WARN', 'PENDING', 'PROPOSED', 'PARTIAL', 'APPROVAL_REQUIRED'].includes(token)) return 'tone-warning'
    if (['ERROR', 'FAIL', 'FAILED', 'BLOCKED', 'REJECTED'].includes(token)) return 'tone-danger'
  }

  if (/approval_required/.test(fieldName)) {
    if (['TRUE', 'YES', '1'].includes(token)) return 'tone-warning'
    if (['FALSE', 'NO', '0'].includes(token)) return 'tone-success'
  }

  return ''
}
