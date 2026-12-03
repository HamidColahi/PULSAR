# PULSAR Frontend

The PULSAR frontend is a Vue 3 single-page application built with Vite.

## Development

```bash
npm install
npm run dev
```

## Production build

```bash
npm run build
npm run preview
```

## Architecture and setup

The frontend is metadata-driven and communicates with the FastAPI backend. It uses Vue Router, Pinia, Axios, shared composables, and Tailwind CSS.

Use the central PULSAR documentation as the authoritative source:

- [Platform Overview](../docs/01-FOUNDATION/PULSAR-PLATFORM-OVERVIEW.md)
- [Platform Architecture](../docs/02-ARCHITECTURE/PULSAR-PLATFORM-ARCHITECTURE.md)
- [Local Installation and Setup](../docs/06-OPERATIONS/LOCAL-INSTALLATION-AND-SETUP.md)
- [Configuration and Dependencies](../docs/06-OPERATIONS/CONFIGURATION-AND-DEPENDENCIES.md)
