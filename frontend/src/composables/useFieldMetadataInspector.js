// ===============================================
// File: frontend/src/composables/useFieldMetadataInspector.js
// Description: Permission-gated database field metadata inspection for dynamic Grids and Forms
// Author: MHKolahi@gmail.com
// In collaboration with GPT4 Chat Assistant: Bahram
// ===============================================

import { ref, watch } from 'vue'
import axios from '@/utils/axiosInstance'
import { userIdentity } from '@/stores/uiStore'

const PERMISSION_CODE = 'DEVELOPER.FIELD_METADATA.INSPECT'

const canInspectFieldMetadata = ref(false)
const isFieldMetadataInspectorEnabled = ref(false)

let loadedUserId = null
let permissionRequest = null

async function loadInspectorPermission(userId) {
  if (!userId) {
    canInspectFieldMetadata.value = false
    isFieldMetadataInspectorEnabled.value = false
    loadedUserId = null
    permissionRequest = null
    return false
  }

  if (loadedUserId === userId) {
    return canInspectFieldMetadata.value
  }

  if (permissionRequest?.userId === userId) {
    return permissionRequest.promise
  }

  loadedUserId = userId
  canInspectFieldMetadata.value = false
  isFieldMetadataInspectorEnabled.value = false

  const promise = axios.get('/permissions/me')
    .then(response => {
      const grants = Array.isArray(response.data) ? response.data : []
      const allowed = grants.some(grant =>
        grant?.permission_code === PERMISSION_CODE &&
        grant?.is_effective === true &&
        grant?.page_key == null &&
        grant?.global_confirmed === true
      )

      if (userIdentity.value?.id === userId) {
        canInspectFieldMetadata.value = allowed
        if (!allowed) {
          isFieldMetadataInspectorEnabled.value = false
        }
      }

      return allowed
    })
    .catch(error => {
      console.warn('Field metadata inspector permission could not be loaded.', error)
      if (userIdentity.value?.id === userId) {
        canInspectFieldMetadata.value = false
        isFieldMetadataInspectorEnabled.value = false
      }
      loadedUserId = null
      return false
    })
    .finally(() => {
      if (permissionRequest?.userId === userId) {
        permissionRequest = null
      }
    })

  permissionRequest = { userId, promise }
  return promise
}

watch(
  () => userIdentity.value?.id || null,
  userId => {
    loadedUserId = null
    permissionRequest = null
    canInspectFieldMetadata.value = false
    isFieldMetadataInspectorEnabled.value = false
    if (userId) {
      loadInspectorPermission(userId)
    }
  },
  { immediate: true }
)

function toggleFieldMetadataInspector() {
  if (!canInspectFieldMetadata.value) {
    return
  }

  isFieldMetadataInspectorEnabled.value =
    !isFieldMetadataInspectorEnabled.value
}

function getDatabaseFieldName(field, metadata = {}) {
  const fieldName = metadata?.field_name || field || ''
  const schemaName = metadata?.schema_name || ''
  const tableName = metadata?.table_name || ''

  return [schemaName, tableName, fieldName]
    .filter(value => value !== null && value !== undefined && String(value).trim() !== '')
    .join('.')
}

export function useFieldMetadataInspector() {
  const userId = userIdentity.value?.id || null
  if (userId) {
    loadInspectorPermission(userId)
  }

  return {
    canInspectFieldMetadata,
    isFieldMetadataInspectorEnabled,
    toggleFieldMetadataInspector,
    getDatabaseFieldName
  }
}
