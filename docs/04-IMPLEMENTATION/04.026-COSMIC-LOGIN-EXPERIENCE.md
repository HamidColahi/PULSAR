# Cosmic Login Experience

## Status

Implemented in the PULSAR frontend. Local production build and browser-level visual verification remain pending.

## Scope

The login route uses a dedicated animated deep-space visual layer while preserving the existing authentication, CAPTCHA, translation, RTL, and redirect flows.

## Visual behavior

- A full-viewport deep-space scene combines a dark navy base, cyan/violet nebula gradients, distant stars, twinkling foreground stars, and layered spiral-galaxy orbital paths.
- A bright pulsar is positioned in the visual area beside the login panel on desktop layouts. Its luminous core, orbital rings, and directional beams create the primary focal point.
- The galaxy orbital group advances by a small randomized angle each time the login scene mounts. The latest angle is retained for the browser session so successive visits visibly continue the rotation.
- The rotation uses a smooth transition. Ambient pulsar radiance, beam breathing, and star twinkle are decorative and non-interactive.
- On narrow screens the form remains centered and usable; the cosmic background remains visible without introducing a second content column.
- The login content grid is explicitly kept LTR so its column placement and panel position do not mirror when the application language changes. Only the form panel and text inputs receive the active locale direction; field labels switch text alignment independently.
- The scene respects the prefers-reduced-motion media query by disabling decorative animations and the orbital transition.

## Architecture trace

- Route: /login in frontend/src/router/index.js.
- Page: frontend/src/pages/login_page.vue.
- Visual layer: frontend/src/components/auth/LoginCosmosBackground.vue.
- Authentication submission, CAPTCHA validation, translation loading, RTL handling, and post-login navigation remain in the login page component.
- The visual layer is isolated from authentication state and does not add network requests or backend dependencies.

## Security and usability

- The background is decorative SVG/CSS and is marked aria-hidden.
- Login controls remain semantic form elements with existing browser autocomplete behavior.
- The password field uses autocomplete=current-password.
- The login form remains the primary interactive content and has a high-contrast glass surface.
- No external image host, remote font, or third-party animation library is required.

## Verification boundary

The source changes are committed to the active PULSAR development branch. Run the frontend production build and verify desktop/mobile layouts, repeated navigation to /login, RTL mode, CAPTCHA, failed login, successful login, and reduced-motion behavior before marking this feature locally verified.
