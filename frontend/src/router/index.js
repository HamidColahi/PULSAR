// ========================================
// File:
// Pulsar/frontend/src/router/index.js
//
// Description:
// Define routes and protect authenticated pages
//
// Author: MHKolahi@gmail.com
// In collaboration with GPT4 Chat Assistant: Bahram
// ========================================
import {
  createRouter,
  createWebHistory
} from 'vue-router'
import login_page from '../pages/login_page.vue'
import register_page from '../pages/register_page.vue'
import Profile from '../views/profile.vue'
import {
  getAuthToken
} from '@/utils/authToken'
import axios from '@/utils/axiosInstance'

const routes = [
  {
    path: '/',
    redirect: '/login'
  },
  {
    path: '/login',
    name: 'Login',
    component: login_page
  },
  {
    path: '/register',
    name: 'Register',
    component: register_page
  },
  {
    path: '/profile',
    name: 'Profile',
    component: Profile,
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/profile/governance',
    name: 'profile-governance',
    component: () => import('@/pages/profile_governance_page.vue'),
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/profile/system-search',
    name: 'profile-identity-search',
    component: () => import('@/pages/profile_identity_search_page.vue'),
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/profile/create',
    name: 'ProfileCreate',
    component: () =>
      import('@/pages/profile_create_page.vue'),
    meta: {
      requiresAuth: false
    }
  },
  {
    path: '/dashboard',
    name: 'dashboard_page',
    component: () =>
      import('@/pages/dashboard_page.vue'),
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/documentation',
    name: 'documentation-manager',
    component: () =>
      import('@/pages/documentation_manager_page.vue'),
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/administration/dictionary',
    name: 'translation-dictionary-manager',
    component: () => import('@/pages/translation_dictionary_manager_page.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/developer/field-guidance',
    name: 'field-guidance-designer',
    component: () => import('@/pages/field_guidance_designer_page.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/external-components',
    name: 'external-component-manager',
    component: () =>
      import('@/pages/external_component_manager_page.vue'),
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/navigation/manage',
    name: 'navigation-management',
    component: () => import('@/pages/navigation_management_page.vue'),
    meta: {
      requiresAuth: true
    }
  },
  {
    path: '/panel-forms/:component_name',
    name: 'panel-form-runtime',
    component: () => import('@/components/forms/panel_form_page.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/template/workbench',
    name: 'template-workbench',
    component: () => import('@/template/TemplateWorkbenchPage.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/template/component-demo',
    name: 'template-component-demo',
    component: () => import('@/template/TemplateComponentDemoPage.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/administration',
    redirect: '/dashboard'
  },
  // ----------------------------------------
  // Dynamic Page Runtime
  // ----------------------------------------
  {
    path: '/pages/:page_key',
    name: 'dynamic-page',
    component: () =>
      import(
        '@/components/pages/dynamic_page.vue'
      ),
    props: route => ({
      pageKey:
        route.params.page_key
    }),
    meta: {
      requiresAuth: true
    }
  }
]

const router = createRouter({
  history: createWebHistory(
    import.meta.env.BASE_URL
  ),
  routes
})

// ----------------------------------------
// Navigation Guard
// ----------------------------------------
router.beforeEach(
  (to, from, next) => {
    const requiresAuth =
      to.matched.some(
        record =>
          record.meta.requiresAuth
      )

    const token =
      getAuthToken()

    if (
      requiresAuth &&
      !token
    ) {
      next('/login')
      return
    }

    if (
      to.path === '/login' &&
      token
    ) {
      next('/dashboard')
      return
    }

    next()
  }
)

// Record authenticated dynamic-page visits for the Recent Pages workspace.
router.afterEach((to, from, failure) => {
  if (failure) return

  const pageKey = to.name === 'dynamic-page'
    ? String(to.params?.page_key || '').trim()
    : ''

  if (pageKey) {
    axios.post(`/navigation/recent/${encodeURIComponent(pageKey)}`)
      .catch(() => {})
  }
})

// ----------------------------------------
// Important Learning Points
// ----------------------------------------
// 1. Dedicated coded pages have explicit authenticated routes.
// 2. Dynamic pages require authentication.
// 3. Route query data remains available to page components.
// 4. selected_record and context are transported without router interpretation.
// 5. primary_key, where_clause, and parm[n] semantics do not belong to the router.
// 6. Authentication is validated through the centralized in-memory JWT.
// 7. The router does not read or write the JWT directly from localStorage.
// 8. authToken.js is the shared authentication boundary for the frontend.

export default router
