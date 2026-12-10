/**
 * PULSAR External Web Component Smoke Test
 * Independent custom element with no PULSAR or framework dependencies.
 */

class PulsarHelloCard extends HTMLElement {
  static get observedAttributes() {
    return ['title', 'message'];
  }

  constructor() {
    super();
    this.attachShadow({ mode: 'open' });
    this._properties = {};
    this._runtimeContext = {};
    this._pageContext = {};
    this._hasConnected = false;
  }

  set title(value) {
    this._properties.title = value;
    this.render();
  }

  get title() {
    return this._properties.title || this.getAttribute('title') || '';
  }

  set message(value) {
    this._properties.message = value;
    this.render();
  }

  get message() {
    return this._properties.message || this.getAttribute('message') || '';
  }

  set runtimeContext(value) {
    this._runtimeContext = value && typeof value === 'object' ? value : {};
    this.render();
  }

  get runtimeContext() {
    return this._runtimeContext;
  }

  set pageContext(value) {
    this._pageContext = value && typeof value === 'object' ? value : {};
    this.render();
  }

  get pageContext() {
    return this._pageContext;
  }

  connectedCallback() {
    this._hasConnected = true;
    this.render();
  }

  attributeChangedCallback() {
    if (this._hasConnected) this.render();
  }

  render() {
    if (!this.shadowRoot) return;

    const title = this.title || 'PULSAR External Component';
    const message = this.message || 'This component is running independently of the PULSAR frontend framework.';
    const pageKey = this._pageContext.page_key || this._pageContext.pageKey || 'Not provided';
    const userId = this._runtimeContext.user_id || this._runtimeContext.userId || 'Not provided';

    const style = document.createElement('style');
    style.textContent = `
      :host { display: block; font-family: Inter, ui-sans-serif, system-ui, sans-serif; color: #172033; }
      .card { box-sizing: border-box; padding: 20px; border: 1px solid #cbd5e1; border-radius: 14px; background: linear-gradient(145deg, #ffffff, #f1f5f9); box-shadow: 0 8px 24px rgba(15, 23, 42, .08); }
      .eyebrow { margin: 0 0 8px; color: #2563eb; font-size: 11px; font-weight: 700; letter-spacing: .12em; text-transform: uppercase; }
      h2 { margin: 0 0 8px; font-size: 19px; line-height: 1.3; }
      p { margin: 0 0 16px; color: #475569; font-size: 13px; line-height: 1.6; }
      dl { display: grid; grid-template-columns: auto 1fr; gap: 6px 12px; margin: 0 0 16px; font-size: 12px; }
      dt { color: #64748b; } dd { margin: 0; color: #0f172a; font-weight: 600; overflow-wrap: anywhere; }
      button { border: 0; border-radius: 8px; padding: 9px 13px; background: #1d4ed8; color: white; font: inherit; font-size: 12px; font-weight: 700; cursor: pointer; }
      button:hover { background: #1e40af; }
      button:focus-visible { outline: 3px solid #93c5fd; outline-offset: 2px; }
      .status { margin: 12px 0 0; color: #64748b; font-size: 11px; }
    `;

    const card = document.createElement('section');
    card.className = 'card';

    const eyebrow = document.createElement('div');
    eyebrow.className = 'eyebrow';
    eyebrow.textContent = 'Independent Web Component';

    const heading = document.createElement('h2');
    heading.textContent = String(title);

    const description = document.createElement('p');
    description.textContent = String(message);

    const details = document.createElement('dl');
    const pageLabel = document.createElement('dt');
    pageLabel.textContent = 'Page key';
    const pageValue = document.createElement('dd');
    pageValue.textContent = String(pageKey);
    const userLabel = document.createElement('dt');
    userLabel.textContent = 'Runtime user';
    const userValue = document.createElement('dd');
    userValue.textContent = String(userId);
    details.append(pageLabel, pageValue, userLabel, userValue);

    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = 'Send test event';
    button.addEventListener('click', () => {
      this.dispatchEvent(new CustomEvent('pulsar-action', {
        bubbles: true,
        composed: true,
        detail: {
          component: 'pulsar-hello-card',
          action: 'hello-clicked',
          page_key: pageKey,
          timestamp: new Date().toISOString()
        }
      }));
      status.textContent = 'Event pulsar-action dispatched.';
    });

    const status = document.createElement('div');
    status.className = 'status';
    status.setAttribute('role', 'status');
    status.textContent = 'Waiting for interaction.';

    card.append(eyebrow, heading, description, details, button, status);
    this.shadowRoot.replaceChildren(style, card);
  }
}

if (!customElements.get('pulsar-hello-card')) {
  customElements.define('pulsar-hello-card', PulsarHelloCard);
}
