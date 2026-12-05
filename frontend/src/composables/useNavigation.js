// ===============================================
// File: frontend/src/composables/useNavigation.js
// Description: Load metadata-driven navigation and persist user preferences
// Author: MHKolahi@gmail.com
// In collaboration with GPT4 Chat Assistant: Bahram
// ===============================================

import { ref } from 'vue'
import axios from '@/utils/axiosInstance'

const navigation = ref({
  groups: [],
  favorites: [],
  recent: [],
  page_count: 0
})
const loading = ref(false)
const loadError = ref('')

async function loadNavigation() {
  loading.value = true
  loadError.value = ''

  try {
    const response = await axios.get('/navigation')
    navigation.value = {
      groups: Array.isArray(response.data?.groups) ? response.data.groups : [],
      favorites: Array.isArray(response.data?.favorites) ? response.data.favorites : [],
      recent: Array.isArray(response.data?.recent) ? response.data.recent : [],
      page_count: Number(response.data?.page_count || 0)
    }
    return navigation.value
  } catch (error) {
    loadError.value = error?.response?.data?.detail || 'Unable to load navigation.'
    navigation.value = {
      groups: [],
      favorites: [],
      recent: [],
      page_count: 0
    }
    throw error
  } finally {
    loading.value = false
  }
}

async function setFavorite(pageKey, isFavorite) {
  await axios.put(
    `/navigation/favorites/${encodeURIComponent(pageKey)}`,
    { is_favorite: Boolean(isFavorite) }
  )
  await loadNavigation()
}

function flattenGroups(groups = []) {
  return groups.flatMap(group => [
    ...(Array.isArray(group.items) ? group.items : []),
    ...flattenGroups(group.children || [])
  ])
}

export function useNavigation() {
  return {
    navigation,
    loading,
    loadError,
    loadNavigation,
    setFavorite,
    flattenGroups
  }
}
